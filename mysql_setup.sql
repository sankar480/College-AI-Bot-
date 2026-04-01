-- ═══════════════════════════════════════════════════════════════
--  EduBot MySQL Setup — Run as root
--  mysql -u root -p < mysql_setup.sql
-- ═══════════════════════════════════════════════════════════════

-- 1. Create the database
CREATE DATABASE IF NOT EXISTS edubot_db
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

-- 2. Drop and recreate the user cleanly (fixes Access Denied)
DROP USER IF EXISTS 'edubot_user'@'localhost';
CREATE USER 'edubot_user'@'localhost' IDENTIFIED BY 'EduBot@SecurePass123';

-- 3. Grant full access on the database
GRANT ALL PRIVILEGES ON edubot_db.* TO 'edubot_user'@'localhost';
FLUSH PRIVILEGES;

-- 4. Verify
SELECT User, Host FROM mysql.user WHERE User = 'edubot_user';
SHOW GRANTS FOR 'edubot_user'@'localhost';

SELECT '✅ edubot_user created and granted access to edubot_db' AS status;
