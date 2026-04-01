# ═══════════════════════════════════════════════════════════════
#  app.py  —  EduBot Flask Backend  (STANDALONE — no Node.js needed)
#
#  ROOT CAUSE FIX:
#    Previous version forwarded ALL requests to Node.js via HTTP.
#    If Node.js was down → every route returned 404/503.
#    This version talks DIRECTLY to MySQL + Anthropic API.
#    Node.js is now optional (only needed for serving static HTML).
#
#  Install:
#    pip install flask flask-cors python-dotenv \
#                mysql-connector-python anthropic bcrypt PyJWT
#  Run:
#    python app.py
# ═══════════════════════════════════════════════════════════════

import os
import json
import base64
import datetime
import time as _time
import random
import pathlib

import anthropic
import bcrypt
import jwt                       # PyJWT
import mysql.connector

from functools import wraps
from dotenv import load_dotenv
from flask import Flask, request, jsonify, g, send_from_directory
from flask_cors import CORS

load_dotenv()

# ── Config ───────────────────────────────────────────────────────
ANTHROPIC_KEY    = os.getenv("ANTHROPIC_API_KEY", "")
JWT_SECRET       = os.getenv("JWT_SECRET",        "change_this_secret")
ADMIN_JWT_SECRET = os.getenv("ADMIN_JWT_SECRET",  "change_this_admin_secret")
ADMIN_USERNAME   = os.getenv("ADMIN_USERNAME",    "admin")
ADMIN_PASSWORD   = os.getenv("ADMIN_PASSWORD",    "admin123")
CORS_ORIGIN      = os.getenv("CORS_ORIGIN",       "*")

DB_CONFIG = {
    "host":               os.getenv("DB_HOST",  "localhost"),
    "port":               int(os.getenv("DB_PORT", 3306)),
    "user":               os.getenv("DB_USER",  "edubot_user"),
    "password":           os.getenv("DB_PASS",  ""),
    "database":           os.getenv("DB_NAME",  "edubot_db"),
    "charset":            "utf8mb4",
    "autocommit":         True,
    "connection_timeout": 10,
}

# Serve HTML files from public/ subfolder, or from same directory as app.py
_BASE   = pathlib.Path(__file__).parent.resolve()
_PUBLIC = _BASE / "public" if (_BASE / "public").exists() else _BASE

app = Flask(__name__, static_folder=str(_PUBLIC), static_url_path="")
# Allow requests from any origin (localhost AND network IPs like 10.x.x.x)
CORS(
    app,
    origins="*",
    supports_credentials=False,
    allow_headers=["Content-Type", "Authorization"],
    methods=["GET", "POST", "PATCH", "DELETE", "PUT", "OPTIONS"],
)

# Handle OPTIONS preflight for ALL routes explicitly
@app.before_request
def handle_options():
    if request.method == "OPTIONS":
        from flask import make_response
        resp = make_response("", 204)
        resp.headers["Access-Control-Allow-Origin"]  = CORS_ORIGIN if CORS_ORIGIN != "*" else request.headers.get("Origin", "*")
        resp.headers["Access-Control-Allow-Methods"] = "GET, POST, PATCH, DELETE, PUT, OPTIONS"
        resp.headers["Access-Control-Allow-Headers"] = "Content-Type, Authorization"
        resp.headers["Access-Control-Max-Age"]       = "86400"
        return resp
ai_client = anthropic.Anthropic(api_key=ANTHROPIC_KEY) if ANTHROPIC_KEY.startswith("sk-") else None

# ═══════════════════════════════════════════════════════════════
#  DATABASE — per-request, auto-reconnect on stale connection
# ═══════════════════════════════════════════════════════════════

def get_db():
    if "db" not in g:
        g.db = mysql.connector.connect(**DB_CONFIG)
    else:
        try:
            g.db.ping(reconnect=True, attempts=3, delay=1)
        except Exception:
            g.db = mysql.connector.connect(**DB_CONFIG)
    return g.db

@app.teardown_appcontext
def close_db(exc=None):
    db = g.pop("db", None)
    if db and db.is_connected():
        db.close()

def query(sql, params=None, one=False, write=False):
    """Execute a query. Returns rows for SELECT, lastrowid for writes."""
    import decimal
    cur = get_db().cursor(dictionary=True)
    cur.execute(sql, params or ())
    if write:
        return cur.lastrowid
    rows = cur.fetchone() if one else cur.fetchall()
    if rows is None:
        return None
    # Convert Decimal → float automatically
    def fix(row):
        return {k: float(v) if isinstance(v, decimal.Decimal) else
                   v.isoformat() if hasattr(v, 'isoformat') else v
                for k, v in row.items()}
    if one:
        return fix(rows)
    return [fix(r) for r in rows]

# ═══════════════════════════════════════════════════════════════
#  AUTH HELPERS
# ═══════════════════════════════════════════════════════════════

def make_student_token(s):
    payload = {
        "id":      s["id"],
        "roll_no": s["roll_no"],
        "name":    s["full_name"],
        "dept":    s["department"],
        "exp":     datetime.datetime.utcnow() + datetime.timedelta(hours=8),
    }
    return jwt.encode(payload, JWT_SECRET, algorithm="HS256")

def make_admin_token(username):
    payload = {
        "username": username,
        "role":     "admin",
        "exp":      datetime.datetime.utcnow() + datetime.timedelta(hours=4),
    }
    return jwt.encode(payload, ADMIN_JWT_SECRET, algorithm="HS256")

def bearer_token():
    auth = request.headers.get("Authorization", "")
    return auth[7:] if auth.startswith("Bearer ") else None

def require_student(f):
    @wraps(f)
    def wrapper(*args, **kwargs):
        tok = bearer_token()
        if not tok:
            return jsonify({"error": "Authorization token required"}), 401
        try:
            request.student = jwt.decode(tok, JWT_SECRET, algorithms=["HS256"])
        except jwt.ExpiredSignatureError:
            return jsonify({"error": "Session expired. Please log in again."}), 401
        except Exception:
            return jsonify({"error": "Invalid token"}), 401
        return f(*args, **kwargs)
    return wrapper

def require_admin(f):
    @wraps(f)
    def wrapper(*args, **kwargs):
        tok = bearer_token()
        if not tok:
            return jsonify({"error": "Admin authorization required"}), 401
        try:
            data = jwt.decode(tok, ADMIN_JWT_SECRET, algorithms=["HS256"])
            if data.get("role") != "admin":
                return jsonify({"error": "Forbidden"}), 403
            request.admin = data
        except jwt.ExpiredSignatureError:
            return jsonify({"error": "Admin session expired."}), 401
        except Exception:
            return jsonify({"error": "Invalid admin token"}), 401
        return f(*args, **kwargs)
    return wrapper

def err(msg, code=400):
    return jsonify({"error": msg}), code

# ═══════════════════════════════════════════════════════════════
#  HEALTH CHECK
# ═══════════════════════════════════════════════════════════════

# ═══════════════════════════════════════════════════════════════
#  STATIC FILE SERVING — serves student.html and admin.html
#  Works whether files are in public/ folder or same directory
# ═══════════════════════════════════════════════════════════════

@app.route("/", methods=["GET"])
def index():
    """Serve student portal (index.html or student.html)."""
    for name in ("index.html", "student.html"):
        f = _PUBLIC / name
        if f.exists():
            return send_from_directory(str(_PUBLIC), name)
    return jsonify({"error": "student.html not found. Put it in public/ folder."}), 404

@app.route("/admin.html", methods=["GET"])
def admin_page():
    """Serve admin panel."""
    f = _PUBLIC / "admin.html"
    if f.exists():
        return send_from_directory(str(_PUBLIC), "admin.html")
    return jsonify({"error": "admin.html not found. Put it in public/ folder."}), 404

@app.route("/student.html", methods=["GET"])
def student_page():
    """Alias for student.html."""
    return index()


# ═══════════════════════════════════════════════════════════════
#  GLOBAL ERROR HANDLERS — always return JSON, never HTML pages
#  This prevents "Cannot connect" errors caused by Flask HTML errors
# ═══════════════════════════════════════════════════════════════

@app.errorhandler(400)
def bad_request(e):
    return jsonify({"error": "Bad request", "detail": str(e)}), 400

@app.errorhandler(401)
def unauthorized(e):
    return jsonify({"error": "Unauthorized"}), 401

@app.errorhandler(403)
def forbidden(e):
    return jsonify({"error": "Forbidden"}), 403

@app.errorhandler(404)
def not_found(e):
    return jsonify({"error": f"Route not found: {request.method} {request.path}",
                    "hint": "Check that Flask is running on the correct port and the route exists"}), 404

@app.errorhandler(405)
def method_not_allowed(e):
    return jsonify({"error": f"Method {request.method} not allowed for {request.path}",
                    "allowed": e.valid_methods if hasattr(e, 'valid_methods') else []}), 405

@app.errorhandler(500)
def internal_error(e):
    return jsonify({"error": "Internal server error", "detail": str(e)}), 500

@app.errorhandler(Exception)
def handle_exception(e):
    import traceback
    print(f"UNHANDLED EXCEPTION: {e}")
    traceback.print_exc()
    return jsonify({"error": str(e), "type": type(e).__name__}), 500

@app.get("/health")
def health():
    db_ok = False
    try:
        query("SELECT 1")
        db_ok = True
    except Exception:
        pass
    ai_ok = ANTHROPIC_KEY.startswith("sk-")
    return jsonify({
        "flask":        "ok",
        "mysql":        "ok" if db_ok else "error — check DB credentials in .env",
        "ai_key":       "ok" if ai_ok else "missing — set ANTHROPIC_API_KEY in .env",
        "node_backend": "not required (standalone mode)",
        "time":         datetime.datetime.utcnow().isoformat(),
    })

# ═══════════════════════════════════════════════════════════════
#  STUDENT AUTH
# ═══════════════════════════════════════════════════════════════

@app.post("/api/auth/login")
def student_login():
    """POST { roll_no, password } → { token, student }"""
    body     = request.get_json(silent=True) or {}
    roll_no  = (body.get("roll_no")  or "").strip().upper()
    password = (body.get("password") or "").strip()
    if not roll_no or not password:
        return err("roll_no and password are required")
    try:
        s = query(
            "SELECT id,roll_no,full_name,email,department,program,"
            "semester,password_hash,is_active FROM students WHERE roll_no=%s",
            (roll_no,), one=True
        )
        if not s or not s.get("is_active"):
            return err("Invalid credentials or account inactive", 401)
        ph = s["password_hash"]
        if isinstance(ph, str):
            ph = ph.encode("utf-8")
        if not bcrypt.checkpw(password.encode("utf-8"), ph):
            return err("Invalid credentials", 401)
        token = make_student_token(s)
        return jsonify({
            "token": token,
            "student": {k: s[k] for k in
                        ("id","roll_no","full_name","email","department","program","semester")}
        })
    except Exception as e:
        return err(f"Server error: {str(e)}", 500)


@app.post("/api/auth/change-password")
@require_student
def change_password():
    body   = request.get_json(silent=True) or {}
    old_pw = (body.get("old_password") or "").encode("utf-8")
    new_pw =  body.get("new_password") or ""
    if not new_pw or len(new_pw) < 8:
        return err("new_password must be at least 8 characters")
    try:
        row = query("SELECT password_hash FROM students WHERE id=%s",
                    (request.student["id"],), one=True)
        ph = row["password_hash"]
        if isinstance(ph, str):
            ph = ph.encode("utf-8")
        if not bcrypt.checkpw(old_pw, ph):
            return err("Old password is incorrect", 401)
        new_hash = bcrypt.hashpw(new_pw.encode("utf-8"), bcrypt.gensalt(10)).decode("utf-8")
        query("UPDATE students SET password_hash=%s WHERE id=%s",
              (new_hash, request.student["id"]), write=True)
        return jsonify({"message": "Password updated"})
    except Exception as e:
        return err(str(e), 500)

# ═══════════════════════════════════════════════════════════════
#  ADMIN AUTH
# ═══════════════════════════════════════════════════════════════

@app.post("/api/admin/login")
def admin_login():
    """POST { username, password } → { token, admin }"""
    body = request.get_json(silent=True) or {}
    u = (body.get("username") or "").strip()
    p = (body.get("password") or "").strip()
    if not u or not p:
        return err("username and password required")
    if u != ADMIN_USERNAME or p != ADMIN_PASSWORD:
        return err("Invalid admin credentials", 401)
    return jsonify({"token": make_admin_token(u), "admin": {"username": u, "role": "admin"}})


@app.get("/api/admin/verify")
@require_admin
def admin_verify():
    return jsonify({"valid": True, "admin": request.admin})

# ═══════════════════════════════════════════════════════════════
#  STUDENT PROFILE
# ═══════════════════════════════════════════════════════════════

@app.get("/api/student/profile")
@require_student
def student_profile():
    try:
        s = query(
            "SELECT id,roll_no,full_name,email,phone,department,program,"
            "semester,academic_year,dob,gender,address,guardian_name,guardian_phone "
            "FROM students WHERE id=%s AND is_active=1",
            (request.student["id"],), one=True
        )
        if not s:
            return err("Student not found", 404)
        return jsonify(s)
    except Exception as e:
        return err(str(e), 500)

# ═══════════════════════════════════════════════════════════════
#  FEES — STUDENT
# ═══════════════════════════════════════════════════════════════

@app.get("/api/fees/summary")
@require_student
def fee_summary():
    try:
        row = query("SELECT * FROM v_student_fee_summary WHERE student_id=%s",
                    (request.student["id"],), one=True)
        if not row:
            return jsonify({"total_demanded":0,"total_paid":0,
                            "balance_due":0,"payment_status":"No Demand"})
        return jsonify(row)
    except Exception as e:
        return err(str(e), 500)


@app.get("/api/fees/demands")
@require_student
def fee_demands():
    yr = request.args.get("academic_year", "")
    try:
        sql = """
            SELECT fd.id, ft.code, ft.name AS fee_name,
                   fd.academic_year, fd.semester, fd.amount, fd.due_date,
                   COALESCE(SUM(fp.amount_paid),0) AS amount_paid,
                   fd.amount - COALESCE(SUM(fp.amount_paid),0) AS balance,
                   CASE
                     WHEN COALESCE(SUM(fp.amount_paid),0) >= fd.amount THEN 'Paid'
                     WHEN COALESCE(SUM(fp.amount_paid),0) > 0           THEN 'Partial'
                     WHEN fd.due_date < CURDATE()                        THEN 'Overdue'
                     ELSE 'Pending'
                   END AS status
            FROM fee_demands fd
            JOIN fee_types ft ON ft.id=fd.fee_type_id
            LEFT JOIN fee_payments fp ON fp.demand_id=fd.id AND fp.status='Completed'
            WHERE fd.student_id=%s
        """
        params = [request.student["id"]]
        if yr:
            sql += " AND fd.academic_year=%s"
            params.append(yr)
        sql += " GROUP BY fd.id ORDER BY fd.due_date DESC"
        return jsonify(query(sql, params))
    except Exception as e:
        return err(str(e), 500)


@app.get("/api/fees/payments")
@require_student
def fee_payments():
    yr = request.args.get("academic_year", "")
    try:
        sql = """
            SELECT fp.id, fp.receipt_no, ft.name AS fee_name, ft.code,
                   fp.academic_year, fp.semester, fp.amount_paid,
                   fp.payment_date, fp.payment_mode, fp.transaction_ref, fp.status
            FROM fee_payments fp
            JOIN fee_types ft ON ft.id=fp.fee_type_id
            WHERE fp.student_id=%s AND fp.status='Completed'
        """
        params = [request.student["id"]]
        if yr:
            sql += " AND fp.academic_year=%s"
            params.append(yr)
        sql += " ORDER BY fp.payment_date DESC"
        return jsonify(query(sql, params))
    except Exception as e:
        return err(str(e), 500)


@app.get("/api/fees/scholarships")
@require_student
def fee_scholarships():
    try:
        return jsonify(query(
            "SELECT * FROM scholarships WHERE student_id=%s ORDER BY academic_year DESC",
            (request.student["id"],)
        ))
    except Exception as e:
        return err(str(e), 500)

# ═══════════════════════════════════════════════════════════════
#  ANNOUNCEMENTS
# ═══════════════════════════════════════════════════════════════

@app.get("/api/announcements")
def get_announcements():
    try:
        return jsonify(query("""
            SELECT id, title, body, type, posted_by,
                   DATE_FORMAT(created_at,'%Y-%m-%d') AS date
            FROM announcements
            WHERE is_active=1 AND (expires_at IS NULL OR expires_at>=CURDATE())
            ORDER BY created_at DESC LIMIT 20
        """))
    except Exception as e:
        return err(str(e), 500)


@app.get("/api/admin/announcements")
@require_admin
def admin_get_announcements():
    try:
        return jsonify(query("""
            SELECT id, title, body, type, posted_by, is_active,
                   DATE_FORMAT(created_at,'%Y-%m-%d') AS date
            FROM announcements ORDER BY created_at DESC
        """))
    except Exception as e:
        return err(str(e), 500)


@app.post("/api/admin/announcements")
@require_admin
def admin_post_announcement():
    body  = request.get_json(silent=True) or {}
    title = (body.get("title") or "").strip()
    text  = (body.get("body")  or "").strip()
    atype = body.get("type", "info")
    if not title or not text:
        return err("title and body are required")
    try:
        lid = query(
            "INSERT INTO announcements (title,body,type,posted_by) VALUES (%s,%s,%s,%s)",
            (title, text, atype, request.admin["username"]), write=True
        )
        row = query(
            "SELECT id,title,body,type,posted_by,DATE_FORMAT(created_at,'%Y-%m-%d') AS date "
            "FROM announcements WHERE id=%s", (lid,), one=True
        )
        return jsonify(row), 201
    except Exception as e:
        return err(str(e), 500)


@app.delete("/api/admin/announcements/<int:ann_id>")
@require_admin
def admin_delete_announcement(ann_id):
    try:
        query("UPDATE announcements SET is_active=0 WHERE id=%s", (ann_id,), write=True)
        return jsonify({"message": "Deleted"})
    except Exception as e:
        return err(str(e), 500)

# ═══════════════════════════════════════════════════════════════
#  ADMIN — DASHBOARD STATS
# ═══════════════════════════════════════════════════════════════

@app.get("/api/admin/stats")
@require_admin
def admin_stats():
    try:
        ts  = query("SELECT COUNT(*) AS n FROM students WHERE is_active=1", one=True)["n"]
        tp  = query("SELECT COALESCE(SUM(amount_paid),0) AS n FROM fee_payments WHERE status='Completed'", one=True)["n"]
        td  = query("SELECT COALESCE(SUM(balance_due),0) AS n FROM v_student_fee_summary", one=True)["n"]
        pc  = query("SELECT COUNT(*) AS n FROM v_student_fee_summary WHERE payment_status='Paid'", one=True)["n"]
        return jsonify({"totalStudents": ts, "totalPaid": float(tp),
                        "totalDue": float(td), "paidCount": pc})
    except Exception as e:
        return err(str(e), 500)

# ═══════════════════════════════════════════════════════════════
#  ADMIN — STUDENTS MANAGEMENT
# ═══════════════════════════════════════════════════════════════

@app.get("/api/admin/students")
@require_admin
def admin_list_students():
    dept   = request.args.get("dept",   "")
    search = request.args.get("search", "")
    try:
        sql    = ("SELECT id,roll_no,full_name,email,phone,department,program,"
                  "semester,academic_year,is_active FROM students WHERE 1=1")
        params = []
        if dept:
            sql += " AND department=%s"; params.append(dept)
        if search:
            sql += " AND (roll_no LIKE %s OR full_name LIKE %s OR email LIKE %s)"
            params += [f"%{search}%"] * 3
        sql += " ORDER BY roll_no"
        return jsonify(query(sql, params) if params else query(sql))
    except Exception as e:
        return err(str(e), 500)


@app.post("/api/admin/students")
@require_admin
def admin_add_student():
    body = request.get_json(silent=True) or {}
    roll = (body.get("roll_no")   or "").strip().upper()
    name = (body.get("full_name") or "").strip()
    email= (body.get("email")     or "").strip()
    dept = body.get("department", "")
    pw   = body.get("password",   "")
    if not all([roll, name, email, dept, pw]):
        return err("roll_no, full_name, email, department, password are required")
    if len(pw) < 8:
        return err("Password must be at least 8 characters")
    try:
        ph = bcrypt.hashpw(pw.encode("utf-8"), bcrypt.gensalt(10)).decode("utf-8")
        query(
            "INSERT INTO students (roll_no,full_name,email,phone,department,program,"
            "semester,academic_year,password_hash) VALUES (%s,%s,%s,%s,%s,%s,%s,%s,%s)",
            (roll, name, email, body.get("phone") or None,
             dept, body.get("program","UG"), body.get("semester",1),
             body.get("academic_year","2024-25"), ph), write=True
        )
        return jsonify({"message": "Student added"}), 201
    except mysql.connector.IntegrityError:
        return err("Roll number or email already exists", 409)
    except Exception as e:
        return err(str(e), 500)


@app.patch("/api/admin/students/<int:sid>/toggle")
@require_admin
def admin_toggle_student(sid):
    try:
        query("UPDATE students SET is_active=NOT is_active WHERE id=%s", (sid,), write=True)
        return jsonify({"message": "Updated"})
    except Exception as e:
        return err(str(e), 500)


@app.delete("/api/admin/students/<int:sid>")
@require_admin
def admin_delete_student(sid):
    try:
        query("UPDATE students SET is_active=0 WHERE id=%s", (sid,), write=True)
        return jsonify({"message": "Student deactivated"})
    except Exception as e:
        return err(str(e), 500)


@app.patch("/api/admin/students/<int:sid>/reset-password")
@require_admin
def admin_reset_password(sid):
    body = request.get_json(silent=True) or {}
    new_pw = body.get("new_password", "")
    if not new_pw or len(new_pw) < 8:
        return err("Password must be at least 8 characters")
    try:
        ph = bcrypt.hashpw(new_pw.encode("utf-8"), bcrypt.gensalt(10)).decode("utf-8")
        query("UPDATE students SET password_hash=%s WHERE id=%s", (ph, sid), write=True)
        return jsonify({"message": "Password reset"})
    except Exception as e:
        return err(str(e), 500)

# ═══════════════════════════════════════════════════════════════
#  ADMIN — FEES MANAGEMENT
# ═══════════════════════════════════════════════════════════════

@app.get("/api/admin/fees/all")
@require_admin
def admin_fees_all():
    try:
        return jsonify(query("SELECT * FROM v_student_fee_summary ORDER BY roll_no"))
    except Exception as e:
        return err(str(e), 500)


@app.post("/api/admin/fees/record-payment")
@require_admin
def admin_record_payment():
    body = request.get_json(silent=True) or {}
    sid       = body.get("student_id")
    ftc       = body.get("fee_type_code")
    amt       = body.get("amount_paid")
    mode      = body.get("payment_mode")
    if not all([sid, ftc, amt, mode]):
        return err("student_id, fee_type_code, amount_paid, payment_mode are required")
    try:
        ft = query("SELECT id FROM fee_types WHERE code=%s", (ftc,), one=True)
        if not ft:
            return err(f"Unknown fee type: {ftc}")
        receipt = f"REC{int(_time.time()*1000)}{random.randint(100,999)}"
        query(
            "INSERT INTO fee_payments "
            "(student_id,fee_type_id,demand_id,academic_year,semester,amount_paid,"
            "payment_date,payment_mode,transaction_ref,receipt_no,status,collected_by) "
            "VALUES (%s,%s,%s,%s,%s,%s,CURDATE(),%s,%s,%s,'Completed',%s)",
            (sid, ft["id"], body.get("demand_id"), body.get("academic_year"),
             body.get("semester"), amt, mode,
             body.get("transaction_ref"), receipt, request.admin["username"]),
            write=True
        )
        return jsonify({"message": "Payment recorded", "receipt_no": receipt}), 201
    except Exception as e:
        return err(str(e), 500)


@app.post("/api/admin/fees/demand")
@require_admin
def admin_fee_demand():
    body = request.get_json(silent=True) or {}
    sid  = body.get("student_id")
    ftc  = body.get("fee_type_code")
    amt  = body.get("amount")
    due  = body.get("due_date")
    if not all([sid, ftc, amt, due]):
        return err("student_id, fee_type_code, amount, due_date are required")
    try:
        ft = query("SELECT id FROM fee_types WHERE code=%s", (ftc,), one=True)
        if not ft:
            return err(f"Unknown fee type: {ftc}")
        query(
            "INSERT IGNORE INTO fee_demands "
            "(student_id,fee_type_id,academic_year,semester,amount,due_date) "
            "VALUES (%s,%s,%s,%s,%s,%s)",
            (sid, ft["id"], body.get("academic_year"), body.get("semester"), amt, due),
            write=True
        )
        return jsonify({"message": "Demand created"}), 201
    except Exception as e:
        return err(str(e), 500)

# ═══════════════════════════════════════════════════════════════
#  AI CHAT — Student
# ═══════════════════════════════════════════════════════════════

STUDENT_SYSTEM = """You are EduBot, an AI assistant for ABC Engineering College, Trichy, Tamil Nadu, India.
Help students with admissions, fees, timetables, exams, hostel, library, placements, and college FAQs.
You can also help with study questions, explain engineering concepts, and have normal conversations.
Be concise, warm, and helpful. Use emojis where appropriate. Current academic year: 2024-25."""

@app.post("/api/chat")
@require_student
def student_chat():
    """POST { messages: [{role,content}...], system? }"""
    body     = request.get_json(silent=True) or {}
    messages = body.get("messages", [])
    system   = body.get("system", STUDENT_SYSTEM)

    if not isinstance(messages, list) or not messages:
        return err("messages array is required and must not be empty")
    for m in messages:
        if m.get("role") not in ("user","assistant"):
            return err("Each message must have role 'user' or 'assistant'")
    if len(messages) > 40:
        messages = messages[-40:]

    try:
        resp  = ai_client.messages.create(
            model="claude-sonnet-4-20250514", max_tokens=1200,
            system=system, messages=messages)
        reply = resp.content[0].text
        _log_chat(request.student.get("id"), messages[-1].get("content",""),
                  reply, "student", resp.usage)
        return jsonify({
            "content": [{"type":"text","text":reply}],
            "usage":   {"input_tokens":  resp.usage.input_tokens,
                        "output_tokens": resp.usage.output_tokens},
        })
    except anthropic.AuthenticationError:
        return err("Invalid Anthropic API key — check ANTHROPIC_API_KEY in .env", 401)
    except anthropic.RateLimitError:
        return err("Rate limit exceeded. Please wait a moment.", 429)
    except anthropic.APIError as e:
        return err(f"AI error: {str(e)}", 500)

# ── Admin AI Chat ──────────────────────────────────────────────

ADMIN_SYSTEM = """You are an intelligent admin assistant for ABC Engineering College, Trichy, Tamil Nadu.
Help administrators with: drafting announcements, fee analysis, student management, college policy, data summaries.
Be professional, concise, and accurate. Format responses clearly."""

@app.post("/api/admin/chat")
@require_admin
def admin_chat():
    """POST { messages: [{role,content}...], system? }"""
    body     = request.get_json(silent=True) or {}
    messages = body.get("messages", [])
    system   = body.get("system", ADMIN_SYSTEM)
    if not isinstance(messages, list) or not messages:
        return err("messages array is required")
    if len(messages) > 40:
        messages = messages[-40:]
    try:
        resp  = ai_client.messages.create(
            model="claude-sonnet-4-20250514", max_tokens=1200,
            system=system, messages=messages)
        reply = resp.content[0].text
        _log_chat(None, messages[-1].get("content",""), reply, "admin", resp.usage)
        return jsonify({"content": [{"type":"text","text":reply}]})
    except anthropic.AuthenticationError:
        return err("Invalid Anthropic API key", 401)
    except anthropic.RateLimitError:
        return err("Rate limit exceeded.", 429)
    except anthropic.APIError as e:
        return err(f"AI error: {str(e)}", 500)

# ═══════════════════════════════════════════════════════════════
#  DIRECT DB ROUTES  (no auth — public info)
# ═══════════════════════════════════════════════════════════════

@app.get("/api/py/timetable")
def py_timetable():
    dept = request.args.get("dept", "CSE")
    sem  = request.args.get("semester", "5")
    yr   = request.args.get("academic_year", "2024-25")
    try:
        return jsonify(query("""
            SELECT day_of_week, period_no,
                   TIME_FORMAT(start_time,'%H:%i') AS start_time,
                   TIME_FORMAT(end_time,'%H:%i')   AS end_time,
                   subject_code, subject_name, faculty_name, room_no, type
            FROM timetable
            WHERE department=%s AND semester=%s AND academic_year=%s
            ORDER BY FIELD(day_of_week,'Monday','Tuesday','Wednesday','Thursday','Friday','Saturday'),
                     period_no
        """, (dept, sem, yr)))
    except Exception as e:
        return err(str(e), 500)


@app.get("/api/py/exams")
def py_exams():
    dept = request.args.get("dept", "")
    yr   = request.args.get("academic_year", "2024-25")
    try:
        sql    = """
            SELECT exam_type, department, semester, subject_code, subject_name,
                   DATE_FORMAT(exam_date,'%Y-%m-%d') AS exam_date,
                   TIME_FORMAT(start_time,'%H:%i') AS start_time,
                   TIME_FORMAT(end_time,'%H:%i')   AS end_time, hall_no
            FROM exam_schedule WHERE academic_year=%s
        """
        params = [yr]
        if dept:
            sql += " AND (department=%s OR department IS NULL)"
            params.append(dept)
        sql += " ORDER BY exam_date"
        return jsonify(query(sql, params))
    except Exception as e:
        return err(str(e), 500)


@app.get("/api/py/attendance/<int:student_id>")
@require_student
def py_attendance(student_id):
    try:
        return jsonify(query("""
            SELECT subject_code, subject_name, total_classes, attended,
                   ROUND(attended*100.0/NULLIF(total_classes,0),1) AS percentage,
                   last_updated
            FROM attendance WHERE student_id=%s ORDER BY subject_name
        """, (student_id,)))
    except Exception as e:
        return err(str(e), 500)


@app.get("/api/py/faq")
def py_faq():
    cat = request.args.get("category", "")
    try:
        sql    = "SELECT id,category,question,answer,keywords FROM faq_entries WHERE is_active=1"
        params = []
        if cat:
            sql += " AND category=%s"
            params.append(cat)
        sql += " ORDER BY category, id"
        return jsonify(query(sql, params) if params else query(sql))
    except Exception as e:
        return err(str(e), 500)

# ═══════════════════════════════════════════════════════════════
#  CHAT LOGGER (silent — never crashes the response)
# ═══════════════════════════════════════════════════════════════

def _log_chat(student_id, user_msg, bot_reply, role="student", usage=None):
    try:
        tokens = (usage.input_tokens + usage.output_tokens) if usage else None
        query(
            "INSERT INTO chat_logs "
            "(student_id,role,user_message,bot_response,tokens_used) VALUES (%s,%s,%s,%s,%s)",
            (student_id, role, str(user_msg)[:2000], str(bot_reply)[:4000], tokens),
            write=True
        )
    except Exception:
        pass

# ═══════════════════════════════════════════════════════════════
#  STARTUP
# ═══════════════════════════════════════════════════════════════

if __name__ == "__main__":
    port  = int(os.getenv("FLASK_PORT", 5000))
    debug = os.getenv("FLASK_DEBUG", "false").lower() == "true"  # Set FLASK_DEBUG=true in .env to enable

    # ── Pre-flight checks ──────────────────────────────────────
    print("\n" + "═"*58)
    print("  🐍  EduBot Flask — Pre-flight Checks")
    print("═"*58)

    # Test DB connection
    try:
        conn = mysql.connector.connect(**DB_CONFIG)
        conn.close()
        print(f"  ✅  MySQL  → {DB_CONFIG['user']}@{DB_CONFIG['host']}:{DB_CONFIG['port']}/{DB_CONFIG['database']}")
    except Exception as db_err:
        print(f"  ❌  MySQL  → FAILED: {db_err}")
        print("      Fix: Check DB_HOST, DB_USER, DB_PASS, DB_NAME in .env")
        print("      Make sure MySQL is running and the database exists:")
        print("        mysql -u root -p < edubot_schema.sql")
        import sys; sys.exit(1)

    # Check AI key
    if ANTHROPIC_KEY.startswith("sk-"):
        print(f"  ✅  AI Key → Set (ends with ...{ANTHROPIC_KEY[-6:]})")
    else:
        print(f"  ⚠️   AI Key → MISSING — chat will not work")
        print("      Fix: Set ANTHROPIC_API_KEY=sk-ant-... in .env")

    # Check admin creds
    print(f"  ✅  Admin  → username={ADMIN_USERNAME}")
    print(f"  ✅  Port   → http://localhost:{port}")
    print("═"*58 + "\n")
    print("\n" + "═"*58)
    print("  🐍 EduBot Flask  —  STANDALONE MODE")
    print("═"*58)
    print(f"  URL    → http://localhost:{port}")
    print(f"  DB     → {DB_CONFIG['user']}@{DB_CONFIG['host']}:{DB_CONFIG['port']}/{DB_CONFIG['database']}")
    print(f"  AI key → {'✅ Set' if ANTHROPIC_KEY.startswith('sk-') else '❌ MISSING — set ANTHROPIC_API_KEY in .env'}")
    print(f"  Health → http://localhost:{port}/health")
    print("═"*58 + "\n")
    app.run(host="0.0.0.0", port=port, debug=debug)
