CREATE DATABASE  IF NOT EXISTS `edubot_db` /*!40100 DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci */ /*!80016 DEFAULT ENCRYPTION='N' */;
USE `edubot_db`;
-- MySQL dump 10.13  Distrib 8.0.45, for macos15 (x86_64)
--
-- Host: localhost    Database: edubot_db
-- ------------------------------------------------------
-- Server version	9.6.0

/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!50503 SET NAMES utf8 */;
/*!40103 SET @OLD_TIME_ZONE=@@TIME_ZONE */;
/*!40103 SET TIME_ZONE='+00:00' */;
/*!40014 SET @OLD_UNIQUE_CHECKS=@@UNIQUE_CHECKS, UNIQUE_CHECKS=0 */;
/*!40014 SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0 */;
/*!40101 SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO' */;
/*!40111 SET @OLD_SQL_NOTES=@@SQL_NOTES, SQL_NOTES=0 */;
SET @MYSQLDUMP_TEMP_LOG_BIN = @@SESSION.SQL_LOG_BIN;
SET @@SESSION.SQL_LOG_BIN= 0;

--
-- GTID state at the beginning of the backup 
--

SET @@GLOBAL.GTID_PURGED=/*!80000 '+'*/ '87cb5918-e892-11f0-bf30-3a634324ee3b:1-124';

--
-- Table structure for table `announcements`
--

DROP TABLE IF EXISTS `announcements`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `announcements` (
  `id` int unsigned NOT NULL AUTO_INCREMENT,
  `title` varchar(200) COLLATE utf8mb4_unicode_ci NOT NULL,
  `body` text COLLATE utf8mb4_unicode_ci NOT NULL,
  `type` enum('info','warning','success','danger') COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'info',
  `target_dept` varchar(20) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `target_program` enum('UG','PG','PhD') COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT '1',
  `posted_by` varchar(60) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'admin',
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  `expires_at` date DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `idx_active` (`is_active`),
  KEY `idx_created` (`created_at`)
) ENGINE=InnoDB AUTO_INCREMENT=5 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `announcements`
--

LOCK TABLES `announcements` WRITE;
/*!40000 ALTER TABLE `announcements` DISABLE KEYS */;
INSERT INTO `announcements` VALUES (1,'Fee Due Reminder','Semester examination fees are due by November 15, 2024. Pay online at college.edu.in/fees or at the cash counter.','warning',NULL,NULL,1,'admin','2026-03-29 10:42:18',NULL),(2,'Hall Tickets Released','Hall tickets for the Semester End Exams (December 2024) are now available. Download from examportal.college.edu.in.','success',NULL,NULL,1,'admin','2026-03-29 10:42:18',NULL),(3,'Campus Placement Drive','Infosys campus recruitment drive on November 15, 2024. Register at placements.college.edu.in before November 10.','info',NULL,NULL,1,'admin','2026-03-29 10:42:18',NULL),(4,'Fees payment','please pay the fees before Internal exam','info',NULL,NULL,1,'admin','2026-04-01 05:51:26',NULL);
/*!40000 ALTER TABLE `announcements` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `attendance`
--

DROP TABLE IF EXISTS `attendance`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `attendance` (
  `id` int unsigned NOT NULL AUTO_INCREMENT,
  `student_id` int unsigned NOT NULL,
  `subject_code` varchar(20) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `subject_name` varchar(120) COLLATE utf8mb4_unicode_ci NOT NULL,
  `department` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `semester` tinyint unsigned NOT NULL,
  `academic_year` varchar(10) COLLATE utf8mb4_unicode_ci NOT NULL,
  `total_classes` smallint unsigned NOT NULL DEFAULT '0',
  `attended` smallint unsigned NOT NULL DEFAULT '0',
  `last_updated` date DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_att` (`student_id`,`subject_code`,`academic_year`),
  KEY `idx_student` (`student_id`),
  CONSTRAINT `attendance_ibfk_1` FOREIGN KEY (`student_id`) REFERENCES `students` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB AUTO_INCREMENT=6 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `attendance`
--

LOCK TABLES `attendance` WRITE;
/*!40000 ALTER TABLE `attendance` DISABLE KEYS */;
INSERT INTO `attendance` VALUES (1,1,'CS501','Operating Systems','CSE',5,'2024-25',48,42,'2026-03-29'),(2,1,'CS502','Computer Networks','CSE',5,'2024-25',45,38,'2026-03-29'),(3,1,'CS503','Data Structures','CSE',5,'2024-25',50,47,'2026-03-29'),(4,1,'CS504','Machine Learning','CSE',5,'2024-25',44,36,'2026-03-29'),(5,1,'CS505','Web Development','CSE',5,'2024-25',42,40,'2026-03-29');
/*!40000 ALTER TABLE `attendance` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `chat_logs`
--

DROP TABLE IF EXISTS `chat_logs`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `chat_logs` (
  `id` int unsigned NOT NULL AUTO_INCREMENT,
  `student_id` int unsigned DEFAULT NULL,
  `role` enum('admin','student') COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'student',
  `user_message` text COLLATE utf8mb4_unicode_ci NOT NULL,
  `bot_response` text COLLATE utf8mb4_unicode_ci,
  `tokens_used` smallint unsigned DEFAULT NULL,
  `response_ms` smallint unsigned DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_student` (`student_id`),
  KEY `idx_created` (`created_at`),
  CONSTRAINT `chat_logs_ibfk_1` FOREIGN KEY (`student_id`) REFERENCES `students` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `chat_logs`
--

LOCK TABLES `chat_logs` WRITE;
/*!40000 ALTER TABLE `chat_logs` DISABLE KEYS */;
/*!40000 ALTER TABLE `chat_logs` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `departments`
--

DROP TABLE IF EXISTS `departments`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `departments` (
  `id` tinyint unsigned NOT NULL AUTO_INCREMENT,
  `code` varchar(10) COLLATE utf8mb4_unicode_ci NOT NULL,
  `name` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `hod_name` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `hod_email` varchar(120) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `code` (`code`)
) ENGINE=InnoDB AUTO_INCREMENT=10 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `departments`
--

LOCK TABLES `departments` WRITE;
/*!40000 ALTER TABLE `departments` DISABLE KEYS */;
INSERT INTO `departments` VALUES (1,'CSE','Computer Science and Engineering',NULL,NULL,'2026-03-29 10:42:18'),(2,'ECE','Electronics and Communication Engineering',NULL,NULL,'2026-03-29 10:42:18'),(3,'EEE','Electrical and Electronics Engineering',NULL,NULL,'2026-03-29 10:42:18'),(4,'MECH','Mechanical Engineering',NULL,NULL,'2026-03-29 10:42:18'),(5,'CIVIL','Civil Engineering',NULL,NULL,'2026-03-29 10:42:18'),(6,'IT','Information Technology',NULL,NULL,'2026-03-29 10:42:18'),(7,'AIDS','Artificial Intelligence and Data Science',NULL,NULL,'2026-03-29 10:42:18'),(8,'MBA','Master of Business Administration',NULL,NULL,'2026-03-29 10:42:18'),(9,'MCA','Master of Computer Applications',NULL,NULL,'2026-03-29 10:42:18');
/*!40000 ALTER TABLE `departments` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `exam_schedule`
--

DROP TABLE IF EXISTS `exam_schedule`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `exam_schedule` (
  `id` int unsigned NOT NULL AUTO_INCREMENT,
  `exam_type` enum('Internal-1','Internal-2','Model','Semester-End','Supplementary') COLLATE utf8mb4_unicode_ci NOT NULL,
  `department` varchar(20) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `semester` tinyint unsigned DEFAULT NULL,
  `academic_year` varchar(10) COLLATE utf8mb4_unicode_ci NOT NULL,
  `subject_code` varchar(20) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `subject_name` varchar(120) COLLATE utf8mb4_unicode_ci NOT NULL,
  `exam_date` date NOT NULL,
  `start_time` time NOT NULL DEFAULT '09:00:00',
  `end_time` time NOT NULL DEFAULT '12:00:00',
  `hall_no` varchar(30) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `remarks` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_dept_type` (`department`,`exam_type`),
  KEY `idx_date` (`exam_date`)
) ENGINE=InnoDB AUTO_INCREMENT=9 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `exam_schedule`
--

LOCK TABLES `exam_schedule` WRITE;
/*!40000 ALTER TABLE `exam_schedule` DISABLE KEYS */;
INSERT INTO `exam_schedule` VALUES (1,'Semester-End','CSE',5,'2024-25','CS501','Operating Systems','2024-12-02','09:00:00','12:00:00','Exam Hall A',NULL,'2026-03-29 10:42:19'),(2,'Semester-End','CSE',5,'2024-25','CS502','Computer Networks','2024-12-04','09:00:00','12:00:00','Exam Hall A',NULL,'2026-03-29 10:42:19'),(3,'Semester-End','CSE',5,'2024-25','CS503','Data Structures','2024-12-06','09:00:00','12:00:00','Exam Hall B',NULL,'2026-03-29 10:42:19'),(4,'Semester-End','CSE',5,'2024-25','CS504','Machine Learning','2024-12-09','09:00:00','12:00:00','Exam Hall B',NULL,'2026-03-29 10:42:19'),(5,'Semester-End','CSE',5,'2024-25','CS505','Web Development','2024-12-11','09:00:00','12:00:00','Exam Hall A',NULL,'2026-03-29 10:42:19'),(6,'Internal-1',NULL,NULL,'2024-25',NULL,'All Subjects (IA-1)','2024-08-12','09:00:00','11:00:00','Respective Classrooms',NULL,'2026-03-29 10:42:19'),(7,'Internal-2',NULL,NULL,'2024-25',NULL,'All Subjects (IA-2)','2024-10-07','09:00:00','11:00:00','Respective Classrooms',NULL,'2026-03-29 10:42:19'),(8,'Model',NULL,NULL,'2024-25',NULL,'All Subjects (Model)','2024-11-18','09:00:00','12:00:00','Exam Halls',NULL,'2026-03-29 10:42:19');
/*!40000 ALTER TABLE `exam_schedule` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `faq_entries`
--

DROP TABLE IF EXISTS `faq_entries`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `faq_entries` (
  `id` int unsigned NOT NULL AUTO_INCREMENT,
  `category` enum('Admissions','Fees','Timetable','Exams','Hostel','Library','Placements','General') COLLATE utf8mb4_unicode_ci NOT NULL,
  `question` varchar(500) COLLATE utf8mb4_unicode_ci NOT NULL,
  `answer` text COLLATE utf8mb4_unicode_ci NOT NULL,
  `keywords` varchar(500) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `views` int unsigned NOT NULL DEFAULT '0',
  `is_active` tinyint(1) NOT NULL DEFAULT '1',
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_category` (`category`),
  KEY `idx_active` (`is_active`)
) ENGINE=InnoDB AUTO_INCREMENT=8 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `faq_entries`
--

LOCK TABLES `faq_entries` WRITE;
/*!40000 ALTER TABLE `faq_entries` DISABLE KEYS */;
INSERT INTO `faq_entries` VALUES (1,'General','What are the college working hours?','Monday–Friday: 8:00 AM – 5:00 PM. Saturday: 8:00 AM – 1:00 PM. Closed on Sundays and public holidays.','working hours,office hours,timings,open',0,1,'2026-03-29 10:42:18'),(2,'Admissions','What documents are required for UG admission?','10th & 12th mark sheets, Transfer Certificate, Conduct Certificate, 4 passport photos, Aadhar card, Community Certificate (if applicable), Income Certificate.','documents,admission,apply,ug',0,1,'2026-03-29 10:42:18'),(3,'Fees','What is the last date to pay semester fees?','Fee payment must be completed within 30 days of admission. After that a late fine of ₹50 per day is charged.','fee due date,last date,deadline,pay',0,1,'2026-03-29 10:42:18'),(4,'Exams','What is the minimum attendance required to appear in exams?','A minimum of 75% attendance is mandatory. Students with attendance below 65% will be barred from semester end examinations.','attendance,minimum,exam eligible',0,1,'2026-03-29 10:42:18'),(5,'Hostel','What are the hostel facilities?','Wi-Fi, 24/7 security, laundry, reading room, gym, CCTV. Boys: Block H1 & H2. Girls: Block H3 & H4. Mess provides 3 meals/day.','hostel,accommodation,facility,room',0,1,'2026-03-29 10:42:18'),(6,'Library','What are the library timings?','Mon–Fri: 8 AM–8 PM. Saturday: 9 AM–5 PM. Sunday: 10 AM–2 PM. UG: 3 books/14 days. PG: 5 books/21 days.','library,books,timing,borrow',0,1,'2026-03-29 10:42:18'),(7,'Placements','What companies visit the campus for recruitment?','Top recruiters include TCS, Infosys, Wipro, HCL, Zoho, Cognizant, Accenture, Amazon, and Google. 892 out of 1050 students were placed in 2023–24.','placement,company,job,recruit,campus',0,1,'2026-03-29 10:42:18');
/*!40000 ALTER TABLE `faq_entries` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `fee_demands`
--

DROP TABLE IF EXISTS `fee_demands`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `fee_demands` (
  `id` int unsigned NOT NULL AUTO_INCREMENT,
  `student_id` int unsigned NOT NULL,
  `fee_type_id` smallint unsigned NOT NULL,
  `academic_year` varchar(10) COLLATE utf8mb4_unicode_ci NOT NULL,
  `semester` tinyint unsigned DEFAULT NULL,
  `amount` decimal(10,2) NOT NULL,
  `due_date` date NOT NULL,
  `waiver_amount` decimal(10,2) NOT NULL DEFAULT '0.00',
  `remarks` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_demand` (`student_id`,`fee_type_id`,`academic_year`),
  KEY `fee_type_id` (`fee_type_id`),
  KEY `idx_student` (`student_id`),
  KEY `idx_due_date` (`due_date`),
  CONSTRAINT `fee_demands_ibfk_1` FOREIGN KEY (`student_id`) REFERENCES `students` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fee_demands_ibfk_2` FOREIGN KEY (`fee_type_id`) REFERENCES `fee_types` (`id`) ON DELETE RESTRICT
) ENGINE=InnoDB AUTO_INCREMENT=7 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `fee_demands`
--

LOCK TABLES `fee_demands` WRITE;
/*!40000 ALTER TABLE `fee_demands` DISABLE KEYS */;
INSERT INTO `fee_demands` VALUES (1,1,2,'2024-25',5,2500.00,'2024-11-30',0.00,NULL,'2026-03-29 10:42:18'),(2,1,4,'2024-25',5,3000.00,'2024-11-30',0.00,NULL,'2026-03-29 10:42:18'),(3,1,3,'2024-25',5,1200.00,'2024-11-30',0.00,NULL,'2026-03-29 10:42:18'),(4,1,7,'2024-25',5,1000.00,'2024-11-30',0.00,NULL,'2026-03-29 10:42:18'),(5,1,6,'2024-25',5,12000.00,'2024-11-30',0.00,NULL,'2026-03-29 10:42:18'),(6,1,1,'2024-25',5,45000.00,'2024-11-30',0.00,NULL,'2026-03-29 10:42:18');
/*!40000 ALTER TABLE `fee_demands` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `fee_payments`
--

DROP TABLE IF EXISTS `fee_payments`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `fee_payments` (
  `id` int unsigned NOT NULL AUTO_INCREMENT,
  `student_id` int unsigned NOT NULL,
  `fee_type_id` smallint unsigned NOT NULL,
  `demand_id` int unsigned DEFAULT NULL,
  `academic_year` varchar(10) COLLATE utf8mb4_unicode_ci NOT NULL,
  `semester` tinyint unsigned DEFAULT NULL,
  `amount_paid` decimal(10,2) NOT NULL,
  `payment_date` date NOT NULL,
  `payment_mode` enum('Cash','Online','DD','Cheque','UPI','Card') COLLATE utf8mb4_unicode_ci NOT NULL,
  `transaction_ref` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `receipt_no` varchar(40) COLLATE utf8mb4_unicode_ci NOT NULL,
  `status` enum('Completed','Pending','Failed','Refunded') COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'Completed',
  `collected_by` varchar(60) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `remarks` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `receipt_no` (`receipt_no`),
  KEY `fee_type_id` (`fee_type_id`),
  KEY `demand_id` (`demand_id`),
  KEY `idx_student` (`student_id`),
  KEY `idx_payment_date` (`payment_date`),
  KEY `idx_receipt` (`receipt_no`),
  CONSTRAINT `fee_payments_ibfk_1` FOREIGN KEY (`student_id`) REFERENCES `students` (`id`) ON DELETE CASCADE,
  CONSTRAINT `fee_payments_ibfk_2` FOREIGN KEY (`fee_type_id`) REFERENCES `fee_types` (`id`) ON DELETE RESTRICT,
  CONSTRAINT `fee_payments_ibfk_3` FOREIGN KEY (`demand_id`) REFERENCES `fee_demands` (`id`) ON DELETE SET NULL
) ENGINE=InnoDB AUTO_INCREMENT=2 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `fee_payments`
--

LOCK TABLES `fee_payments` WRITE;
/*!40000 ALTER TABLE `fee_payments` DISABLE KEYS */;
INSERT INTO `fee_payments` VALUES (1,1,1,6,'2024-25',5,45000.00,'2024-08-15','Online',NULL,'REC1774780939001','Completed','admin',NULL,'2026-03-29 10:42:19');
/*!40000 ALTER TABLE `fee_payments` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `fee_types`
--

DROP TABLE IF EXISTS `fee_types`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `fee_types` (
  `id` smallint unsigned NOT NULL AUTO_INCREMENT,
  `code` varchar(30) COLLATE utf8mb4_unicode_ci NOT NULL,
  `name` varchar(120) COLLATE utf8mb4_unicode_ci NOT NULL,
  `description` text COLLATE utf8mb4_unicode_ci,
  `is_active` tinyint(1) NOT NULL DEFAULT '1',
  PRIMARY KEY (`id`),
  UNIQUE KEY `code` (`code`)
) ENGINE=InnoDB AUTO_INCREMENT=11 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `fee_types`
--

LOCK TABLES `fee_types` WRITE;
/*!40000 ALTER TABLE `fee_types` DISABLE KEYS */;
INSERT INTO `fee_types` VALUES (1,'TUITION','Tuition Fee','Annual tuition fee charged per academic year',1),(2,'EXAM','Examination Fee','Semester end examination fee',1),(3,'LIBRARY','Library Fee','Annual library usage and maintenance fee',1),(4,'LAB','Laboratory Fee','Practical lab usage fee per semester',1),(5,'HOSTEL','Hostel Fee','Annual hostel accommodation fee',1),(6,'TRANSPORT','Transport / Bus Fee','Annual bus pass / transportation fee',1),(7,'SPORTS','Sports & Cultural Fee','Annual sports and cultural activities fee',1),(8,'CAUTION','Caution Deposit','Refundable caution deposit (first year only)',1),(9,'MGMT','Management Fee','Management quota fee',1),(10,'MISC','Miscellaneous Fee','Other college-related fees',1);
/*!40000 ALTER TABLE `fee_types` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `hall_tickets`
--

DROP TABLE IF EXISTS `hall_tickets`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `hall_tickets` (
  `id` int unsigned NOT NULL AUTO_INCREMENT,
  `student_id` int unsigned NOT NULL,
  `exam_type` enum('Internal-1','Internal-2','Model','Semester-End','Supplementary') COLLATE utf8mb4_unicode_ci NOT NULL,
  `academic_year` varchar(10) COLLATE utf8mb4_unicode_ci NOT NULL,
  `semester` tinyint unsigned NOT NULL,
  `issued_date` date DEFAULT NULL,
  `is_issued` tinyint(1) NOT NULL DEFAULT '0',
  `attendance_pct` decimal(5,2) DEFAULT NULL,
  `is_eligible` tinyint(1) NOT NULL DEFAULT '1',
  `remarks` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_ticket` (`student_id`,`exam_type`,`academic_year`),
  KEY `idx_student` (`student_id`),
  CONSTRAINT `hall_tickets_ibfk_1` FOREIGN KEY (`student_id`) REFERENCES `students` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `hall_tickets`
--

LOCK TABLES `hall_tickets` WRITE;
/*!40000 ALTER TABLE `hall_tickets` DISABLE KEYS */;
/*!40000 ALTER TABLE `hall_tickets` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `scholarships`
--

DROP TABLE IF EXISTS `scholarships`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `scholarships` (
  `id` int unsigned NOT NULL AUTO_INCREMENT,
  `student_id` int unsigned NOT NULL,
  `scheme_name` varchar(150) COLLATE utf8mb4_unicode_ci NOT NULL,
  `academic_year` varchar(10) COLLATE utf8mb4_unicode_ci NOT NULL,
  `amount` decimal(10,2) NOT NULL,
  `disbursed_date` date DEFAULT NULL,
  `status` enum('Pending','Approved','Disbursed','Rejected') COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'Pending',
  `remarks` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  KEY `idx_student` (`student_id`),
  CONSTRAINT `scholarships_ibfk_1` FOREIGN KEY (`student_id`) REFERENCES `students` (`id`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `scholarships`
--

LOCK TABLES `scholarships` WRITE;
/*!40000 ALTER TABLE `scholarships` DISABLE KEYS */;
/*!40000 ALTER TABLE `scholarships` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `students`
--

DROP TABLE IF EXISTS `students`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `students` (
  `id` int unsigned NOT NULL AUTO_INCREMENT,
  `roll_no` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `full_name` varchar(150) COLLATE utf8mb4_unicode_ci NOT NULL,
  `email` varchar(150) COLLATE utf8mb4_unicode_ci NOT NULL,
  `phone` varchar(15) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `department` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `program` enum('UG','PG','PhD') COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'UG',
  `semester` tinyint unsigned NOT NULL DEFAULT '1',
  `academic_year` varchar(10) COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '2024-25',
  `dob` date DEFAULT NULL,
  `gender` enum('Male','Female','Other') COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `address` text COLLATE utf8mb4_unicode_ci,
  `guardian_name` varchar(150) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `guardian_phone` varchar(15) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `password_hash` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT '1',
  `created_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP,
  `updated_at` timestamp NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  PRIMARY KEY (`id`),
  UNIQUE KEY `roll_no` (`roll_no`),
  UNIQUE KEY `email` (`email`),
  KEY `idx_dept` (`department`),
  KEY `idx_active` (`is_active`),
  KEY `idx_roll` (`roll_no`),
  CONSTRAINT `students_chk_1` CHECK ((`semester` between 1 and 10))
) ENGINE=InnoDB AUTO_INCREMENT=11 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `students`
--

LOCK TABLES `students` WRITE;
/*!40000 ALTER TABLE `students` DISABLE KEYS */;
INSERT INTO `students` VALUES (1,'CS2201001','Arjun Ramesh','arjun.r@abc.edu.in','9876543210','CSE','UG',5,'2024-25',NULL,NULL,NULL,NULL,NULL,'$2b$10$ZR8Oj85QsqKcavzFKk2Gl.jUGZFNPPAAmaNaVL/x54g4GxA39CAFq',1,'2026-03-29 10:42:18','2026-04-01 05:33:16'),(2,'CS2201002','Priya Nair','priya.n@abc.edu.in','9876543211','CSE','UG',5,'2024-25',NULL,NULL,NULL,NULL,NULL,'$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lh3y',1,'2026-03-29 10:42:18','2026-03-29 10:42:18'),(3,'EC2201003','Karthik Selvam','karthik.s@abc.edu.in','9876543212','ECE','UG',3,'2024-25',NULL,NULL,NULL,NULL,NULL,'$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lh3y',1,'2026-03-29 10:42:18','2026-03-29 10:42:18'),(4,'ME2201004','Deepa Subramaniam','deepa.sub@abc.edu.in','9876543213','MECH','UG',3,'2024-25',NULL,NULL,NULL,NULL,NULL,'$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lh3y',1,'2026-03-29 10:42:18','2026-03-29 10:42:18'),(5,'CS2201005','Rahul Krishnan','rahul.k@abc.edu.in','9876543214','CSE','UG',5,'2024-25',NULL,NULL,NULL,NULL,NULL,'$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lh3y',1,'2026-03-29 10:42:18','2026-03-29 10:42:18'),(6,'AI2201006','Sowmiya Devi','sowmiya.d@abc.edu.in','9876543215','AIDS','UG',3,'2024-25',NULL,NULL,NULL,NULL,NULL,'$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lh3y',1,'2026-03-29 10:42:18','2026-03-29 10:42:18'),(7,'IT2201007','Mohamed Irfan','irfan.m@abc.edu.in','9876543216','IT','UG',5,'2024-25',NULL,NULL,NULL,NULL,NULL,'$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lh3y',1,'2026-03-29 10:42:18','2026-03-29 10:42:18'),(8,'CS2201008','Lakshmi Priya','lakshmi.p@abc.edu.in','9876543217','CSE','UG',7,'2024-25',NULL,NULL,NULL,NULL,NULL,'$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lh3y',1,'2026-03-29 10:42:18','2026-03-29 10:42:18'),(9,'EE2201009','Venkatesh Kumar','venkat.k@abc.edu.in','9876543218','EEE','UG',3,'2024-25',NULL,NULL,NULL,NULL,NULL,'$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lh3y',1,'2026-03-29 10:42:18','2026-03-29 10:42:18'),(10,'CS2301010','Ananya Srinivasan','ananya.s@abc.edu.in','9876543219','CSE','PG',1,'2024-25',NULL,NULL,NULL,NULL,NULL,'$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lh3y',1,'2026-03-29 10:42:18','2026-03-29 10:42:18');
/*!40000 ALTER TABLE `students` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Table structure for table `timetable`
--

DROP TABLE IF EXISTS `timetable`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!50503 SET character_set_client = utf8mb4 */;
CREATE TABLE `timetable` (
  `id` int unsigned NOT NULL AUTO_INCREMENT,
  `department` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `semester` tinyint unsigned NOT NULL,
  `academic_year` varchar(10) COLLATE utf8mb4_unicode_ci NOT NULL,
  `day_of_week` enum('Monday','Tuesday','Wednesday','Thursday','Friday','Saturday') COLLATE utf8mb4_unicode_ci NOT NULL,
  `period_no` tinyint unsigned NOT NULL,
  `start_time` time NOT NULL,
  `end_time` time NOT NULL,
  `subject_code` varchar(20) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `subject_name` varchar(120) COLLATE utf8mb4_unicode_ci NOT NULL,
  `faculty_name` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `room_no` varchar(20) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `type` enum('Theory','Lab','Seminar','Library','Free') COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'Theory',
  PRIMARY KEY (`id`),
  UNIQUE KEY `uq_slot` (`department`,`semester`,`academic_year`,`day_of_week`,`period_no`),
  KEY `idx_dept_sem` (`department`,`semester`)
) ENGINE=InnoDB AUTO_INCREMENT=21 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Dumping data for table `timetable`
--

LOCK TABLES `timetable` WRITE;
/*!40000 ALTER TABLE `timetable` DISABLE KEYS */;
INSERT INTO `timetable` VALUES (1,'CSE',5,'2024-25','Monday',1,'09:00:00','10:00:00','CS501','Operating Systems','Dr. R. Anand','CS-201','Theory'),(2,'CSE',5,'2024-25','Monday',2,'10:00:00','11:00:00','CS502','Computer Networks','Prof. K. Meena','CS-201','Theory'),(3,'CSE',5,'2024-25','Monday',3,'11:00:00','12:00:00','CS503','Data Structures','Dr. S. Kavitha','CS-201','Theory'),(4,'CSE',5,'2024-25','Monday',4,'14:00:00','16:00:00','CS502L','CN Lab','Prof. K. Meena','NET-LAB','Lab'),(5,'CSE',5,'2024-25','Tuesday',1,'09:00:00','10:00:00','CS504','Machine Learning','Dr. P. Vijay','CS-202','Theory'),(6,'CSE',5,'2024-25','Tuesday',2,'10:00:00','11:00:00','CS501','Operating Systems','Dr. R. Anand','CS-202','Theory'),(7,'CSE',5,'2024-25','Tuesday',3,'11:00:00','12:00:00','CS505','Web Development','Prof. L. Priya','CS-202','Theory'),(8,'CSE',5,'2024-25','Tuesday',4,'14:00:00','16:00:00','CS503L','DS Lab','Dr. S. Kavitha','CS-LAB1','Lab'),(9,'CSE',5,'2024-25','Wednesday',1,'09:00:00','10:00:00','CS502','Computer Networks','Prof. K. Meena','CS-201','Theory'),(10,'CSE',5,'2024-25','Wednesday',2,'10:00:00','11:00:00','CS504','Machine Learning','Dr. P. Vijay','CS-201','Theory'),(11,'CSE',5,'2024-25','Wednesday',3,'11:00:00','12:00:00','CS501','Operating Systems','Dr. R. Anand','CS-201','Theory'),(12,'CSE',5,'2024-25','Wednesday',4,'14:00:00','15:00:00',NULL,'Library Hour',NULL,'LIBRARY','Library'),(13,'CSE',5,'2024-25','Thursday',1,'09:00:00','10:00:00','CS505','Web Development','Prof. L. Priya','CS-203','Theory'),(14,'CSE',5,'2024-25','Thursday',2,'10:00:00','11:00:00','CS503','Data Structures','Dr. S. Kavitha','CS-203','Theory'),(15,'CSE',5,'2024-25','Thursday',3,'11:00:00','12:00:00','CS504','Machine Learning','Dr. P. Vijay','CS-203','Theory'),(16,'CSE',5,'2024-25','Thursday',4,'14:00:00','16:00:00','CS504L','ML Lab','Dr. P. Vijay','AI-LAB','Lab'),(17,'CSE',5,'2024-25','Friday',1,'09:00:00','10:00:00','CS503','Data Structures','Dr. S. Kavitha','CS-201','Theory'),(18,'CSE',5,'2024-25','Friday',2,'10:00:00','11:00:00','CS505','Web Development','Prof. L. Priya','CS-201','Theory'),(19,'CSE',5,'2024-25','Friday',3,'11:00:00','12:00:00','CS502','Computer Networks','Prof. K. Meena','CS-201','Theory'),(20,'CSE',5,'2024-25','Friday',4,'14:00:00','15:00:00',NULL,'Seminar / Guest Lecture',NULL,'SEMINAR HALL','Seminar');
/*!40000 ALTER TABLE `timetable` ENABLE KEYS */;
UNLOCK TABLES;

--
-- Temporary view structure for view `v_student_fee_summary`
--

DROP TABLE IF EXISTS `v_student_fee_summary`;
/*!50001 DROP VIEW IF EXISTS `v_student_fee_summary`*/;
SET @saved_cs_client     = @@character_set_client;
/*!50503 SET character_set_client = utf8mb4 */;
/*!50001 CREATE VIEW `v_student_fee_summary` AS SELECT 
 1 AS `student_id`,
 1 AS `roll_no`,
 1 AS `full_name`,
 1 AS `department`,
 1 AS `semester`,
 1 AS `academic_year`,
 1 AS `total_demanded`,
 1 AS `total_waiver`,
 1 AS `total_paid`,
 1 AS `balance_due`,
 1 AS `payment_status`*/;
SET character_set_client = @saved_cs_client;

--
-- Dumping events for database 'edubot_db'
--

--
-- Dumping routines for database 'edubot_db'
--

--
-- Final view structure for view `v_student_fee_summary`
--

/*!50001 DROP VIEW IF EXISTS `v_student_fee_summary`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = utf8mb4 */;
/*!50001 SET character_set_results     = utf8mb4 */;
/*!50001 SET collation_connection      = utf8mb4_0900_ai_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 DEFINER=`root`@`localhost` SQL SECURITY DEFINER */
/*!50001 VIEW `v_student_fee_summary` AS select `s`.`id` AS `student_id`,`s`.`roll_no` AS `roll_no`,`s`.`full_name` AS `full_name`,`s`.`department` AS `department`,`s`.`semester` AS `semester`,`s`.`academic_year` AS `academic_year`,coalesce(`d`.`total_demanded`,0) AS `total_demanded`,coalesce(`d`.`total_waiver`,0) AS `total_waiver`,coalesce(`p`.`total_paid`,0) AS `total_paid`,((coalesce(`d`.`total_demanded`,0) - coalesce(`d`.`total_waiver`,0)) - coalesce(`p`.`total_paid`,0)) AS `balance_due`,(case when (coalesce(`d`.`total_demanded`,0) = 0) then 'No Demand' when (coalesce(`p`.`total_paid`,0) >= (coalesce(`d`.`total_demanded`,0) - coalesce(`d`.`total_waiver`,0))) then 'Paid' when (coalesce(`p`.`total_paid`,0) > 0) then 'Partial' when exists(select 1 from `fee_demands` `fd2` where ((`fd2`.`student_id` = `s`.`id`) and (`fd2`.`due_date` < curdate()) and (`fd2`.`amount` > coalesce(`p`.`total_paid`,0)))) then 'Overdue' else 'Pending' end) AS `payment_status` from ((`students` `s` left join (select `fee_demands`.`student_id` AS `student_id`,sum(`fee_demands`.`amount`) AS `total_demanded`,sum(`fee_demands`.`waiver_amount`) AS `total_waiver` from `fee_demands` group by `fee_demands`.`student_id`) `d` on((`d`.`student_id` = `s`.`id`))) left join (select `fee_payments`.`student_id` AS `student_id`,sum(`fee_payments`.`amount_paid`) AS `total_paid` from `fee_payments` where (`fee_payments`.`status` = 'Completed') group by `fee_payments`.`student_id`) `p` on((`p`.`student_id` = `s`.`id`))) */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;
SET @@SESSION.SQL_LOG_BIN = @MYSQLDUMP_TEMP_LOG_BIN;
/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;

-- Dump completed on 2026-04-01 11:34:26
