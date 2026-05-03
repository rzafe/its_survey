-- phpMyAdmin SQL Dump
-- version 5.1.1deb5ubuntu1
-- https://www.phpmyadmin.net/
--
-- Host: dev-rds.c18y82cw62ll.ap-southeast-1.rds.amazonaws.com:3306
-- Generation Time: Apr 28, 2026 at 03:34 PM
-- Server version: 8.4.7
-- PHP Version: 8.1.2-1ubuntu2.23

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- Database: `survey_profiling_db`
--

-- --------------------------------------------------------

--
-- Table structure for table `analytics_app_deletedsurvey`
--

CREATE TABLE `analytics_app_deletedsurvey` (
  `id` bigint NOT NULL,
  `survey_id` int NOT NULL,
  `household_code` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `household_head_name` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `respondent_name` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `barangay` varchar(120) COLLATE utf8mb4_unicode_ci NOT NULL,
  `address` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `enumerator_name` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `device_name` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `survey_date` datetime(6) DEFAULT NULL,
  `backup_data` json NOT NULL,
  `deleted_by` varchar(150) COLLATE utf8mb4_unicode_ci NOT NULL,
  `deleted_at` datetime(6) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `analytics_app_household`
--

CREATE TABLE `analytics_app_household` (
  `id` bigint NOT NULL,
  `external_id` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `household_code` varchar(120) COLLATE utf8mb4_unicode_ci NOT NULL,
  `barangay` varchar(120) COLLATE utf8mb4_unicode_ci NOT NULL,
  `address` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `head_name` varchar(150) COLLATE utf8mb4_unicode_ci NOT NULL,
  `latitude` double DEFAULT NULL,
  `longitude` double DEFAULT NULL,
  `raw` json NOT NULL,
  `city_municipality` varchar(120) COLLATE utf8mb4_unicode_ci NOT NULL,
  `province` varchar(120) COLLATE utf8mb4_unicode_ci NOT NULL,
  `region` varchar(120) COLLATE utf8mb4_unicode_ci NOT NULL,
  `purok` varchar(120) COLLATE utf8mb4_unicode_ci NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `analytics_app_member`
--

CREATE TABLE `analytics_app_member` (
  `id` bigint NOT NULL,
  `external_id` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `full_name` varchar(150) COLLATE utf8mb4_unicode_ci NOT NULL,
  `sex` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `age` int UNSIGNED DEFAULT NULL,
  `relationship_to_head` varchar(60) COLLATE utf8mb4_unicode_ci NOT NULL,
  `father_external_id` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `mother_external_id` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `spouse_external_id` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `raw` json NOT NULL,
  `household_id` bigint NOT NULL,
  `family_head_external_id` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `family_head_name` varchar(150) COLLATE utf8mb4_unicode_ci NOT NULL,
  `is_family_head` tinyint(1) DEFAULT NULL,
  `is_household_head` tinyint(1) DEFAULT NULL
) ;

-- --------------------------------------------------------

--
-- Table structure for table `analytics_app_submitpayloadarchive`
--

CREATE TABLE `analytics_app_submitpayloadarchive` (
  `id` bigint NOT NULL,
  `survey_id` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `household_id` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `source_table` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `source_row_id` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `payload` json NOT NULL,
  `archived_by` varchar(150) COLLATE utf8mb4_unicode_ci NOT NULL,
  `deleted_via` varchar(40) COLLATE utf8mb4_unicode_ci NOT NULL,
  `archived_at` datetime(6) NOT NULL,
  `restored_at` datetime(6) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `analytics_app_surveycredential`
--

CREATE TABLE `analytics_app_surveycredential` (
  `id` bigint NOT NULL,
  `username` varchar(80) COLLATE utf8mb4_unicode_ci NOT NULL,
  `pin_code` varchar(4) COLLATE utf8mb4_unicode_ci NOT NULL,
  `pin_hash` varchar(128) COLLATE utf8mb4_unicode_ci NOT NULL,
  `is_assigned` tinyint(1) NOT NULL,
  `assigned_at` datetime(6) DEFAULT NULL,
  `created_at` datetime(6) NOT NULL,
  `updated_at` datetime(6) NOT NULL,
  `assigned_signup_id` bigint DEFAULT NULL,
  `is_used` tinyint(1) NOT NULL,
  `name` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `reference_number` varchar(20) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `email` varchar(254) COLLATE utf8mb4_unicode_ci NOT NULL,
  `tablet_assigned` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `credential_email_sent` tinyint(1) NOT NULL,
  `credential_email_sent_at` datetime(6) DEFAULT NULL,
  `credential_email_confirmed` tinyint(1) NOT NULL,
  `credential_email_confirmed_at` datetime(6) DEFAULT NULL,
  `previous_username` varchar(80) COLLATE utf8mb4_unicode_ci NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `analytics_app_systemusersignup`
--

CREATE TABLE `analytics_app_systemusersignup` (
  `id` bigint NOT NULL,
  `full_name` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `employee_id` varchar(80) COLLATE utf8mb4_unicode_ci NOT NULL,
  `job_title` varchar(120) COLLATE utf8mb4_unicode_ci NOT NULL,
  `department` varchar(120) COLLATE utf8mb4_unicode_ci NOT NULL,
  `work_email` varchar(254) COLLATE utf8mb4_unicode_ci NOT NULL,
  `phone_number` varchar(50) COLLATE utf8mb4_unicode_ci NOT NULL,
  `facebook_account` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `id_type` varchar(30) COLLATE utf8mb4_unicode_ci NOT NULL,
  `id_type_other` varchar(120) COLLATE utf8mb4_unicode_ci NOT NULL,
  `government_id_number` varchar(120) COLLATE utf8mb4_unicode_ci NOT NULL,
  `issuing_authority_country` varchar(120) COLLATE utf8mb4_unicode_ci NOT NULL,
  `id_expiration_date` date DEFAULT NULL,
  `id_verified_date` date DEFAULT NULL,
  `verified_by` varchar(150) COLLATE utf8mb4_unicode_ci NOT NULL,
  `system_names` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `assigned_username` varchar(80) COLLATE utf8mb4_unicode_ci NOT NULL,
  `access_level` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `account_issue_date` date DEFAULT NULL,
  `user_acknowledgement` tinyint(1) NOT NULL,
  `privacy_consent` tinyint(1) NOT NULL,
  `declaration_confirmed` tinyint(1) NOT NULL,
  `user_signature` longtext COLLATE utf8mb4_unicode_ci NOT NULL,
  `user_signature_date` date DEFAULT NULL,
  `authorized_by` varchar(180) COLLATE utf8mb4_unicode_ci NOT NULL,
  `admin_signature` longtext COLLATE utf8mb4_unicode_ci NOT NULL,
  `authorization_date` date DEFAULT NULL,
  `pin_hash` varchar(128) COLLATE utf8mb4_unicode_ci NOT NULL,
  `created_at` datetime(6) NOT NULL,
  `updated_at` datetime(6) NOT NULL,
  `pin_code` varchar(4) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `email_verification_sent_at` datetime(6) DEFAULT NULL,
  `email_verified` tinyint(1) NOT NULL,
  `email_verified_at` datetime(6) DEFAULT NULL,
  `first_name` varchar(80) COLLATE utf8mb4_unicode_ci NOT NULL,
  `home_address` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `id_back_image` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `id_front_image` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `last_name` varchar(80) COLLATE utf8mb4_unicode_ci NOT NULL,
  `middle_name` varchar(80) COLLATE utf8mb4_unicode_ci NOT NULL,
  `suffix` varchar(20) COLLATE utf8mb4_unicode_ci NOT NULL,
  `approved_at` datetime(6) DEFAULT NULL,
  `approved_by` varchar(150) COLLATE utf8mb4_unicode_ci NOT NULL,
  `is_approved` tinyint(1) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `app_locations`
--

CREATE TABLE `app_locations` (
  `id` int NOT NULL,
  `region` varchar(80) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `province` varchar(80) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `city_municipality` varchar(80) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL,
  `barangay` varchar(80) CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

-- --------------------------------------------------------

--
-- Table structure for table `app_maintenance`
--

CREATE TABLE `app_maintenance` (
  `id` int NOT NULL,
  `title` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `description` text COLLATE utf8mb4_unicode_ci,
  `image` longtext COLLATE utf8mb4_unicode_ci,
  `is_active` tinyint(1) NOT NULL DEFAULT '0',
  `date_created` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `date_modified` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `app_refuse_device_user`
--

CREATE TABLE `app_refuse_device_user` (
  `id` bigint UNSIGNED NOT NULL,
  `refuse_id` bigint UNSIGNED NOT NULL,
  `credential_id` bigint DEFAULT NULL,
  `user_name` varchar(150) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `device_id` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `device_name` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `date_created` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `date_modified` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `app_user_operations_tbl`
--

CREATE TABLE `app_user_operations_tbl` (
  `id` int NOT NULL,
  `title` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `value` varchar(250) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `value_type` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `app_version`
--

CREATE TABLE `app_version` (
  `id` int NOT NULL,
  `os_type` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `version` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `url` longtext COLLATE utf8mb4_unicode_ci,
  `is_active` tinyint(1) NOT NULL DEFAULT '1',
  `date_created` datetime DEFAULT NULL,
  `date_modified` datetime DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `auth_group`
--

CREATE TABLE `auth_group` (
  `id` int NOT NULL,
  `name` varchar(150) COLLATE utf8mb4_unicode_ci NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `auth_group_permissions`
--

CREATE TABLE `auth_group_permissions` (
  `id` bigint NOT NULL,
  `group_id` int NOT NULL,
  `permission_id` int NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `auth_permission`
--

CREATE TABLE `auth_permission` (
  `id` int NOT NULL,
  `name` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `content_type_id` int NOT NULL,
  `codename` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `auth_user`
--

CREATE TABLE `auth_user` (
  `id` int NOT NULL,
  `password` varchar(128) COLLATE utf8mb4_unicode_ci NOT NULL,
  `last_login` datetime(6) DEFAULT NULL,
  `is_superuser` tinyint(1) NOT NULL,
  `username` varchar(150) COLLATE utf8mb4_unicode_ci NOT NULL,
  `first_name` varchar(150) COLLATE utf8mb4_unicode_ci NOT NULL,
  `last_name` varchar(150) COLLATE utf8mb4_unicode_ci NOT NULL,
  `email` varchar(254) COLLATE utf8mb4_unicode_ci NOT NULL,
  `is_staff` tinyint(1) NOT NULL,
  `is_active` tinyint(1) NOT NULL,
  `date_joined` datetime(6) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `auth_user_groups`
--

CREATE TABLE `auth_user_groups` (
  `id` bigint NOT NULL,
  `user_id` int NOT NULL,
  `group_id` int NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `auth_user_user_permissions`
--

CREATE TABLE `auth_user_user_permissions` (
  `id` bigint NOT NULL,
  `user_id` int NOT NULL,
  `permission_id` int NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `cvl_bulacan`
--

CREATE TABLE `cvl_bulacan` (
  `id` int NOT NULL,
  `fullname` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `address` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `province` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `district` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `municipality` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `barangay` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `precinct` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `django_admin_log`
--

CREATE TABLE `django_admin_log` (
  `id` int NOT NULL,
  `action_time` datetime(6) NOT NULL,
  `object_id` longtext COLLATE utf8mb4_unicode_ci,
  `object_repr` varchar(200) COLLATE utf8mb4_unicode_ci NOT NULL,
  `action_flag` smallint UNSIGNED NOT NULL,
  `change_message` longtext COLLATE utf8mb4_unicode_ci NOT NULL,
  `content_type_id` int DEFAULT NULL,
  `user_id` int NOT NULL
) ;

-- --------------------------------------------------------

--
-- Table structure for table `django_content_type`
--

CREATE TABLE `django_content_type` (
  `id` int NOT NULL,
  `app_label` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `model` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `django_migrations`
--

CREATE TABLE `django_migrations` (
  `id` bigint NOT NULL,
  `app` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `name` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `applied` datetime(6) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `django_session`
--

CREATE TABLE `django_session` (
  `session_key` varchar(40) COLLATE utf8mb4_unicode_ci NOT NULL,
  `session_data` longtext COLLATE utf8mb4_unicode_ci NOT NULL,
  `expire_date` datetime(6) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `refuse_survey`
--

CREATE TABLE `refuse_survey` (
  `id` bigint UNSIGNED NOT NULL,
  `survey_status` enum('REFUSE','VACANT HOUSE','NON-USUAL OF RESIDENCE','OTHERS') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `survey_status_others` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `latitude` decimal(11,8) DEFAULT NULL,
  `longitude` decimal(11,8) DEFAULT NULL,
  `capture_house` text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci,
  `remarks` text CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci,
  `region` varchar(120) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `province` varchar(120) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `municipality` varchar(120) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `barangay` varchar(120) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `house_unit_block_lot_no` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `street_name` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `subdivision_village` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `purok_sitio` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `date_created` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `date_modified` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `survey_boolean_map`
--

CREATE TABLE `survey_boolean_map` (
  `id` bigint UNSIGNED NOT NULL,
  `ui_value` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `db_value` tinyint(1) NOT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT '1',
  `date_created` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `date_modified` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `survey_device_user`
--

CREATE TABLE `survey_device_user` (
  `id` int NOT NULL,
  `survey_id` int NOT NULL,
  `credential_id` int DEFAULT NULL,
  `user_name` varchar(150) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `device_id` varchar(150) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `device_name` varchar(150) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `date_created` datetime DEFAULT CURRENT_TIMESTAMP,
  `date_modified` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `survey_household`
--

CREATE TABLE `survey_household` (
  `id` int NOT NULL,
  `household_code` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `respondent_name` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `first_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `middle_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `last_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `suffix` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `household_head_name` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `gender` enum('MALE','FEMALE','LGBTQIA+') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `birthdate` date DEFAULT NULL,
  `age` int DEFAULT NULL,
  `email_address` varchar(150) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `mobile_number` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `barangay` varchar(150) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `purok_sitio` varchar(150) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `address` text COLLATE utf8mb4_unicode_ci,
  `latitude` decimal(10,7) DEFAULT NULL,
  `longitude` decimal(10,7) DEFAULT NULL,
  `ethnicity` varchar(150) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `ethnicity_other` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `civil_status` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `religion` enum('ROMAN CATHOLIC','IGLESIA NI CRISTO','ISLAM','PROTESTANT','EVANGELICAL / BORN AGAIN','SEVENTH-DAY ADVENTIST','JEHOVAH''S WITNESSES','AGLIPAYAN','NONE','OTHERS') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `religion_other` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `valid_gov_id` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `valid_gov_id_other` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `valid_gov_id_number` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `highest_educ_attain` enum('ELEMENTARY LEVEL','ELEMENTARY GRADUATE','HIGH SCHOOL LEVEL','HIGH SCHOOL GRADUATE','VOCATIONAL GRADUATE','COLLEGE LEVEL','COLLEGE GRADUATE','MASTERS LEVEL','MASTERS GRADUATE','DOCTORATE LEVEL','DOCTORATE GRADUATE','ALS ELEMENTARY LEVEL','ALS ELEMENTARY PASSER','ALS SECONDARY LEVEL','ALS SECONDARY PASSER','NO FORMAL EDUCATION') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `schooling_status` enum('IN_SCHOOL','OUT_OF_SCHOOL') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `elementary_school_name` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `als_elementary_school_name` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `highschool_school_name` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `als_secondary_school_name` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `college_course` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `college_school_name` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `is_registered_voter` enum('OO','HINDI') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `where_registered_voter` enum('MARILAO','OUTSIDE MARILAO') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `where_outside_marilao_voter` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `remarks` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `date_created` datetime DEFAULT CURRENT_TIMESTAMP,
  `date_modified` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `survey_household_aid`
--

CREATE TABLE `survey_household_aid` (
  `id` int NOT NULL,
  `survey_id` int NOT NULL,
  `aid_name` varchar(150) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `aid_other` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `date_created` datetime DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `survey_household_family`
--

CREATE TABLE `survey_household_family` (
  `id` int NOT NULL,
  `survey_id` int NOT NULL,
  `is_household_head` enum('OO','HINDI') COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `is_family_head` enum('OO','HINDI') COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `has_spouse` enum('MERON','WALA') COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `spouse_name` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `spouse_status` enum('KASAL','HINDI KASAL','KINAKASAMA') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `children_age_0_3` int DEFAULT '0',
  `children_age_4_12` int DEFAULT '0',
  `children_age_13_17` int DEFAULT '0',
  `children_age_18_above` int DEFAULT '0',
  `has_pregnancy` enum('MERON','WALA') COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `has_ofw` enum('MERON','WALA') COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `has_serious_illness` enum('MERON','WALA') COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `serious_illness_list` json DEFAULT NULL,
  `serious_illness_other` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `household_needs` json DEFAULT NULL,
  `household_needs_other` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `date_created` datetime DEFAULT CURRENT_TIMESTAMP,
  `date_modified` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ;

-- --------------------------------------------------------

--
-- Table structure for table `survey_household_files`
--

CREATE TABLE `survey_household_files` (
  `id` int NOT NULL,
  `survey_id` int NOT NULL,
  `selfie_url` text COLLATE utf8mb4_unicode_ci,
  `capture_id_url` text COLLATE utf8mb4_unicode_ci,
  `house_picture_url` text COLLATE utf8mb4_unicode_ci,
  `signature_url` text COLLATE utf8mb4_unicode_ci,
  `selfie_key` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `house_picture_key` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `signature_key` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `date_created` datetime DEFAULT CURRENT_TIMESTAMP,
  `date_modified` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `survey_household_livelihood`
--

CREATE TABLE `survey_household_livelihood` (
  `id` int NOT NULL,
  `survey_id` int NOT NULL,
  `employment_status` enum('EMPLOYEE','NO_JOB','SEARCHING_JOB','OWN_LIVELIHOOD','FARMING','FISHING','BARANGAY_VOLUNTEER','FREELANCER','WORK_FROM_HOME') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `work_status` enum('PERMANENT','CONTRACTUAL') COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `work_sector` enum('PRIVATE','GOVERNMENT') COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `work_position` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `employer_name` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `employer_address` text COLLATE utf8mb4_unicode_ci,
  `organizations` json DEFAULT NULL,
  `organization_other` varchar(150) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `monthly_income_range` enum('BELOW_5000','5000_9999','10000_19999','20000_UP') COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `date_created` datetime DEFAULT CURRENT_TIMESTAMP,
  `date_modified` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `survey_household_members`
--

CREATE TABLE `survey_household_members` (
  `id` int NOT NULL,
  `survey_id` int NOT NULL,
  `first_name` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `middle_name` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `last_name` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `suffix` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `birthdate` date DEFAULT NULL,
  `age` int DEFAULT NULL,
  `gender` enum('MALE','FEMALE','LGBTQIA+') COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `is_household_head` tinyint(1) DEFAULT NULL,
  `is_family_head` tinyint(1) DEFAULT NULL,
  `relationship_to_household_head` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `relationship_to_household_head_other` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `email_address` varchar(150) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `mobile_number` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `civil_status` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `birth_place` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `citizenship` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `ethnicity` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `ethnicity_other` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `religion` enum('ROMAN CATHOLIC','IGLESIA NI CRISTO','ISLAM','PROTESTANT','EVANGELICAL / BORN AGAIN','SEVENTH-DAY ADVENTIST','JEHOVAH''S WITNESSES','AGLIPAYAN','NONE','OTHERS') COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `religion_other` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `valid_gov_id` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `valid_gov_id_other` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `valid_gov_id_number` varchar(50) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `occupation` varchar(150) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `highest_educ_attain` enum('ELEMENTARY LEVEL','ELEMENTARY GRADUATE','HIGH SCHOOL LEVEL','HIGH SCHOOL GRADUATE','VOCATIONAL GRADUATE','COLLEGE LEVEL','COLLEGE GRADUATE','MASTERS LEVEL','MASTERS GRADUATE','DOCTORATE LEVEL','DOCTORATE GRADUATE','ALS ELEMENTARY LEVEL','ALS ELEMENTARY PASSER','ALS SECONDARY LEVEL','ALS SECONDARY PASSER','NO FORMAL EDUCATION') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `schooling_status` enum('IN_SCHOOL','OUT_OF_SCHOOL') COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `elementary_school_name` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `als_elementary_school_name` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `highschool_school_name` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `als_secondary_school_name` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `college_course` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `college_school_name` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `is_registered_voter` enum('OO','HINDI') COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `where_registered_voter` enum('MARILAO','OUTSIDE MARILAO') COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `where_outside_marilao_voter` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `date_created` datetime DEFAULT CURRENT_TIMESTAMP,
  `date_modified` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `survey_household_residence`
--

CREATE TABLE `survey_household_residence` (
  `id` int NOT NULL,
  `survey_id` int NOT NULL,
  `years_of_stay` enum('1_MONTH','2_MONTH','3_MONTH','4_MONTH','5_MONTH','6_MONTH','7_MONTH','8_MONTH','9_MONTH','10_MONTH','11_MONTH','1_5_YEARS','6_10_YEARS','10_YEARS_UP') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `house_ownership` enum('OWNED','RENTED','SHARED','INFORMAL','INFORMAL_UNOWNED_LAND','OTHERS') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `house_ownership_other` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `house_type` enum('BUNGALOW','2_STOREY_MORE','ROW_HOUSE','CONDOMINIUM','MULTI_GENERATIONAL') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `no_of_rooms` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `no_of_fire_extinguishers` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `risk_area` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `toilet_type` enum('MERON','WALA','PINAGHAHATIAN') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `house_material` enum('KUBO','LIGHT_MATERIALS','CEMENT','HALO_HALO') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `has_electricity` enum('MERON','WALA') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `electricity_type` enum('METRO','SUBMETER') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `has_water_supply` enum('MERON','WALA') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `water_source` enum('GRIPO','POSO_DEEPWELL','RASYON','RIVER','OTHERS') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `water_source_other` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `has_internet` enum('MERON','WALA') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `date_created` datetime DEFAULT CURRENT_TIMESTAMP,
  `date_modified` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `survey_household_sectors`
--

CREATE TABLE `survey_household_sectors` (
  `id` int NOT NULL,
  `survey_id` int NOT NULL,
  `sector_name` varchar(150) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `sector_name_other` varchar(150) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `is_registered` tinyint(1) DEFAULT NULL,
  `id_number` varchar(150) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `date_created` datetime DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `survey_household_skilled_worker`
--

CREATE TABLE `survey_household_skilled_worker` (
  `id` int NOT NULL,
  `survey_id` int NOT NULL,
  `skill_name` varchar(150) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `other_skill` varchar(255) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `date_created` datetime DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `survey_member_livelihood`
--

CREATE TABLE `survey_member_livelihood` (
  `id` int NOT NULL,
  `member_id` int NOT NULL,
  `employment_status` enum('EMPLOYEE','NO_JOB','SEARCHING_JOB','OWN_LIVELIHOOD','FARMING','FISHING','BARANGAY_VOLUNTEER','FREELANCER','WORK_FROM_HOME') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `organizations` json DEFAULT NULL,
  `organization_other` varchar(150) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `monthly_income_range` enum('BELOW_5000','5000_9999','10000_19999','20000_UP') COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `date_created` datetime DEFAULT CURRENT_TIMESTAMP,
  `date_modified` datetime DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `survey_member_sectors`
--

CREATE TABLE `survey_member_sectors` (
  `id` int NOT NULL,
  `member_id` int NOT NULL,
  `sector_name` varchar(150) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `sector_name_other` varchar(150) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `is_registered` tinyint(1) DEFAULT NULL,
  `id_number` varchar(150) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `date_created` datetime DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `survey_privacy_consents`
--

CREATE TABLE `survey_privacy_consents` (
  `id` int NOT NULL,
  `survey_id` int NOT NULL,
  `consented` tinyint(1) NOT NULL DEFAULT '0',
  `consented_at` datetime DEFAULT NULL,
  `date_created` datetime DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `survey_submit_payloads`
--

CREATE TABLE `survey_submit_payloads` (
  `id` int NOT NULL,
  `survey_id` int NOT NULL,
  `payload_json` longtext COLLATE utf8mb4_unicode_ci,
  `date_created` datetime DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `survey_value_mappings`
--

CREATE TABLE `survey_value_mappings` (
  `id` bigint UNSIGNED NOT NULL,
  `payload_key` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `ui_value` varchar(255) COLLATE utf8mb4_unicode_ci NOT NULL,
  `db_value` varchar(100) COLLATE utf8mb4_unicode_ci NOT NULL,
  `mapping_kind` enum('ENUM','SET','DERIVED') COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'ENUM',
  `target_table` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `target_column` varchar(100) COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT '1',
  `date_created` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP,
  `date_modified` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Indexes for dumped tables
--

--
-- Indexes for table `analytics_app_deletedsurvey`
--
ALTER TABLE `analytics_app_deletedsurvey`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `analytics_app_household`
--
ALTER TABLE `analytics_app_household`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `external_id` (`external_id`),
  ADD KEY `analytics_app_household_barangay_7ef05987` (`barangay`),
  ADD KEY `analytics_app_household_city_municipality_d71c3db2` (`city_municipality`),
  ADD KEY `analytics_app_household_province_b0cfcfe8` (`province`),
  ADD KEY `analytics_app_household_region_b81ac439` (`region`),
  ADD KEY `analytics_app_household_purok_ffd7463e` (`purok`);

--
-- Indexes for table `analytics_app_member`
--
ALTER TABLE `analytics_app_member`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `external_id` (`external_id`),
  ADD KEY `analytics_app_member_household_id_eb463360_fk_analytics` (`household_id`),
  ADD KEY `analytics_app_member_family_head_external_id_fcdd9551` (`family_head_external_id`),
  ADD KEY `analytics_app_member_is_family_head_f9464335` (`is_family_head`),
  ADD KEY `analytics_app_member_is_household_head_92b77fcc` (`is_household_head`);

--
-- Indexes for table `analytics_app_submitpayloadarchive`
--
ALTER TABLE `analytics_app_submitpayloadarchive`
  ADD PRIMARY KEY (`id`),
  ADD KEY `analytics_app_submitpayloadarchive_survey_id_27db1176` (`survey_id`),
  ADD KEY `analytics_app_submitpayloadarchive_household_id_967cac48` (`household_id`),
  ADD KEY `analytics_app_submitpayloadarchive_source_row_id_bf8b0261` (`source_row_id`);

--
-- Indexes for table `analytics_app_surveycredential`
--
ALTER TABLE `analytics_app_surveycredential`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `username` (`username`),
  ADD UNIQUE KEY `pin_code` (`pin_code`),
  ADD UNIQUE KEY `assigned_signup_id` (`assigned_signup_id`),
  ADD UNIQUE KEY `reference_number` (`reference_number`);

--
-- Indexes for table `analytics_app_systemusersignup`
--
ALTER TABLE `analytics_app_systemusersignup`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `pin_code` (`pin_code`),
  ADD KEY `analytics_app_systemusersignup_employee_id_2c97a144` (`employee_id`);

--
-- Indexes for table `app_locations`
--
ALTER TABLE `app_locations`
  ADD PRIMARY KEY (`id`),
  ADD KEY `app_locatio_region_262f9b_idx` (`region`),
  ADD KEY `app_locatio_provinc_fe0190_idx` (`province`),
  ADD KEY `app_locatio_city_mu_7d2a71_idx` (`city_municipality`),
  ADD KEY `idx_app_locations_barangay` (`barangay`);

--
-- Indexes for table `app_maintenance`
--
ALTER TABLE `app_maintenance`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `app_refuse_device_user`
--
ALTER TABLE `app_refuse_device_user`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_app_refuse_device_user_refuse` (`refuse_id`);

--
-- Indexes for table `app_user_operations_tbl`
--
ALTER TABLE `app_user_operations_tbl`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `app_version`
--
ALTER TABLE `app_version`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `auth_group`
--
ALTER TABLE `auth_group`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `name` (`name`);

--
-- Indexes for table `auth_group_permissions`
--
ALTER TABLE `auth_group_permissions`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `auth_group_permissions_group_id_permission_id_0cd325b0_uniq` (`group_id`,`permission_id`),
  ADD KEY `auth_group_permissio_permission_id_84c5c92e_fk_auth_perm` (`permission_id`);

--
-- Indexes for table `auth_permission`
--
ALTER TABLE `auth_permission`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `auth_permission_content_type_id_codename_01ab375a_uniq` (`content_type_id`,`codename`);

--
-- Indexes for table `auth_user`
--
ALTER TABLE `auth_user`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `username` (`username`);

--
-- Indexes for table `auth_user_groups`
--
ALTER TABLE `auth_user_groups`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `auth_user_groups_user_id_group_id_94350c0c_uniq` (`user_id`,`group_id`),
  ADD KEY `auth_user_groups_group_id_97559544_fk_auth_group_id` (`group_id`);

--
-- Indexes for table `auth_user_user_permissions`
--
ALTER TABLE `auth_user_user_permissions`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `auth_user_user_permissions_user_id_permission_id_14a6b632_uniq` (`user_id`,`permission_id`),
  ADD KEY `auth_user_user_permi_permission_id_1fbb5f2c_fk_auth_perm` (`permission_id`);

--
-- Indexes for table `cvl_bulacan`
--
ALTER TABLE `cvl_bulacan`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `django_admin_log`
--
ALTER TABLE `django_admin_log`
  ADD PRIMARY KEY (`id`),
  ADD KEY `django_admin_log_content_type_id_c4bce8eb_fk_django_co` (`content_type_id`),
  ADD KEY `django_admin_log_user_id_c564eba6_fk_auth_user_id` (`user_id`);

--
-- Indexes for table `django_content_type`
--
ALTER TABLE `django_content_type`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `django_content_type_app_label_model_76bd3d3b_uniq` (`app_label`,`model`);

--
-- Indexes for table `django_migrations`
--
ALTER TABLE `django_migrations`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `django_session`
--
ALTER TABLE `django_session`
  ADD PRIMARY KEY (`session_key`),
  ADD KEY `django_session_expire_date_a5c62663` (`expire_date`);

--
-- Indexes for table `refuse_survey`
--
ALTER TABLE `refuse_survey`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_refuse_survey_barangay` (`barangay`);

--
-- Indexes for table `survey_boolean_map`
--
ALTER TABLE `survey_boolean_map`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uk_survey_boolean_map_ui` (`ui_value`);

--
-- Indexes for table `survey_device_user`
--
ALTER TABLE `survey_device_user`
  ADD PRIMARY KEY (`id`),
  ADD KEY `fk_survey_device_user_survey` (`survey_id`);

--
-- Indexes for table `survey_household`
--
ALTER TABLE `survey_household`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_survey_household_barangay` (`barangay`),
  ADD KEY `idx_survey_household_household_code` (`household_code`),
  ADD KEY `idx_survey_household_date_created` (`date_created`);

--
-- Indexes for table `survey_household_aid`
--
ALTER TABLE `survey_household_aid`
  ADD PRIMARY KEY (`id`),
  ADD KEY `fk_survey_household_aid` (`survey_id`);

--
-- Indexes for table `survey_household_family`
--
ALTER TABLE `survey_household_family`
  ADD PRIMARY KEY (`id`),
  ADD KEY `fk_survey_household_family` (`survey_id`);

--
-- Indexes for table `survey_household_files`
--
ALTER TABLE `survey_household_files`
  ADD PRIMARY KEY (`id`),
  ADD KEY `fk_survey_files_survey` (`survey_id`);

--
-- Indexes for table `survey_household_livelihood`
--
ALTER TABLE `survey_household_livelihood`
  ADD PRIMARY KEY (`id`),
  ADD KEY `fk_survey_household_livelihood` (`survey_id`);

--
-- Indexes for table `survey_household_members`
--
ALTER TABLE `survey_household_members`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_shm_survey_family` (`survey_id`,`is_family_head`),
  ADD KEY `idx_shm_survey_hhhead` (`survey_id`,`is_household_head`),
  ADD KEY `idx_shm_survey_relationship` (`survey_id`,`relationship_to_household_head`);

--
-- Indexes for table `survey_household_residence`
--
ALTER TABLE `survey_household_residence`
  ADD PRIMARY KEY (`id`),
  ADD KEY `fk_household_residence` (`survey_id`);

--
-- Indexes for table `survey_household_sectors`
--
ALTER TABLE `survey_household_sectors`
  ADD PRIMARY KEY (`id`),
  ADD KEY `fk_survey_household_sectors` (`survey_id`);

--
-- Indexes for table `survey_household_skilled_worker`
--
ALTER TABLE `survey_household_skilled_worker`
  ADD PRIMARY KEY (`id`),
  ADD KEY `fk_survey_household_skilled_worker` (`survey_id`);

--
-- Indexes for table `survey_member_livelihood`
--
ALTER TABLE `survey_member_livelihood`
  ADD PRIMARY KEY (`id`),
  ADD KEY `member_id` (`member_id`);

--
-- Indexes for table `survey_member_sectors`
--
ALTER TABLE `survey_member_sectors`
  ADD PRIMARY KEY (`id`),
  ADD KEY `member_id` (`member_id`);

--
-- Indexes for table `survey_privacy_consents`
--
ALTER TABLE `survey_privacy_consents`
  ADD PRIMARY KEY (`id`),
  ADD KEY `fk_survey_privacy_consents` (`survey_id`);

--
-- Indexes for table `survey_submit_payloads`
--
ALTER TABLE `survey_submit_payloads`
  ADD PRIMARY KEY (`id`),
  ADD KEY `fk_survey_submit_payloads` (`survey_id`);

--
-- Indexes for table `survey_value_mappings`
--
ALTER TABLE `survey_value_mappings`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uk_svm_payload_ui` (`payload_key`,`ui_value`),
  ADD KEY `idx_svm_payload_key` (`payload_key`);

--
-- AUTO_INCREMENT for dumped tables
--

--
-- AUTO_INCREMENT for table `analytics_app_deletedsurvey`
--
ALTER TABLE `analytics_app_deletedsurvey`
  MODIFY `id` bigint NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `analytics_app_household`
--
ALTER TABLE `analytics_app_household`
  MODIFY `id` bigint NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `analytics_app_member`
--
ALTER TABLE `analytics_app_member`
  MODIFY `id` bigint NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `analytics_app_submitpayloadarchive`
--
ALTER TABLE `analytics_app_submitpayloadarchive`
  MODIFY `id` bigint NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `analytics_app_surveycredential`
--
ALTER TABLE `analytics_app_surveycredential`
  MODIFY `id` bigint NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `analytics_app_systemusersignup`
--
ALTER TABLE `analytics_app_systemusersignup`
  MODIFY `id` bigint NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `app_locations`
--
ALTER TABLE `app_locations`
  MODIFY `id` int NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `app_maintenance`
--
ALTER TABLE `app_maintenance`
  MODIFY `id` int NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `app_refuse_device_user`
--
ALTER TABLE `app_refuse_device_user`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `app_user_operations_tbl`
--
ALTER TABLE `app_user_operations_tbl`
  MODIFY `id` int NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `app_version`
--
ALTER TABLE `app_version`
  MODIFY `id` int NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `auth_group`
--
ALTER TABLE `auth_group`
  MODIFY `id` int NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `auth_group_permissions`
--
ALTER TABLE `auth_group_permissions`
  MODIFY `id` bigint NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `auth_permission`
--
ALTER TABLE `auth_permission`
  MODIFY `id` int NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `auth_user`
--
ALTER TABLE `auth_user`
  MODIFY `id` int NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `auth_user_groups`
--
ALTER TABLE `auth_user_groups`
  MODIFY `id` bigint NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `auth_user_user_permissions`
--
ALTER TABLE `auth_user_user_permissions`
  MODIFY `id` bigint NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `cvl_bulacan`
--
ALTER TABLE `cvl_bulacan`
  MODIFY `id` int NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `django_admin_log`
--
ALTER TABLE `django_admin_log`
  MODIFY `id` int NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `django_content_type`
--
ALTER TABLE `django_content_type`
  MODIFY `id` int NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `django_migrations`
--
ALTER TABLE `django_migrations`
  MODIFY `id` bigint NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `refuse_survey`
--
ALTER TABLE `refuse_survey`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `survey_boolean_map`
--
ALTER TABLE `survey_boolean_map`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `survey_device_user`
--
ALTER TABLE `survey_device_user`
  MODIFY `id` int NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `survey_household`
--
ALTER TABLE `survey_household`
  MODIFY `id` int NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `survey_household_aid`
--
ALTER TABLE `survey_household_aid`
  MODIFY `id` int NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `survey_household_family`
--
ALTER TABLE `survey_household_family`
  MODIFY `id` int NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `survey_household_files`
--
ALTER TABLE `survey_household_files`
  MODIFY `id` int NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `survey_household_livelihood`
--
ALTER TABLE `survey_household_livelihood`
  MODIFY `id` int NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `survey_household_members`
--
ALTER TABLE `survey_household_members`
  MODIFY `id` int NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `survey_household_residence`
--
ALTER TABLE `survey_household_residence`
  MODIFY `id` int NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `survey_household_sectors`
--
ALTER TABLE `survey_household_sectors`
  MODIFY `id` int NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `survey_household_skilled_worker`
--
ALTER TABLE `survey_household_skilled_worker`
  MODIFY `id` int NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `survey_member_livelihood`
--
ALTER TABLE `survey_member_livelihood`
  MODIFY `id` int NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `survey_member_sectors`
--
ALTER TABLE `survey_member_sectors`
  MODIFY `id` int NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `survey_privacy_consents`
--
ALTER TABLE `survey_privacy_consents`
  MODIFY `id` int NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `survey_submit_payloads`
--
ALTER TABLE `survey_submit_payloads`
  MODIFY `id` int NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `survey_value_mappings`
--
ALTER TABLE `survey_value_mappings`
  MODIFY `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- Constraints for dumped tables
--

--
-- Constraints for table `analytics_app_member`
--
ALTER TABLE `analytics_app_member`
  ADD CONSTRAINT `analytics_app_member_household_id_eb463360_fk_analytics` FOREIGN KEY (`household_id`) REFERENCES `analytics_app_household` (`id`);

--
-- Constraints for table `analytics_app_surveycredential`
--
ALTER TABLE `analytics_app_surveycredential`
  ADD CONSTRAINT `analytics_app_survey_assigned_signup_id_34d5c234_fk_analytics` FOREIGN KEY (`assigned_signup_id`) REFERENCES `analytics_app_systemusersignup` (`id`);

--
-- Constraints for table `app_refuse_device_user`
--
ALTER TABLE `app_refuse_device_user`
  ADD CONSTRAINT `fk_app_refuse_device_user_refuse` FOREIGN KEY (`refuse_id`) REFERENCES `refuse_survey` (`id`) ON DELETE CASCADE ON UPDATE CASCADE;

--
-- Constraints for table `auth_group_permissions`
--
ALTER TABLE `auth_group_permissions`
  ADD CONSTRAINT `auth_group_permissio_permission_id_84c5c92e_fk_auth_perm` FOREIGN KEY (`permission_id`) REFERENCES `auth_permission` (`id`),
  ADD CONSTRAINT `auth_group_permissions_group_id_b120cbf9_fk_auth_group_id` FOREIGN KEY (`group_id`) REFERENCES `auth_group` (`id`);

--
-- Constraints for table `auth_permission`
--
ALTER TABLE `auth_permission`
  ADD CONSTRAINT `auth_permission_content_type_id_2f476e4b_fk_django_co` FOREIGN KEY (`content_type_id`) REFERENCES `django_content_type` (`id`);

--
-- Constraints for table `auth_user_groups`
--
ALTER TABLE `auth_user_groups`
  ADD CONSTRAINT `auth_user_groups_group_id_97559544_fk_auth_group_id` FOREIGN KEY (`group_id`) REFERENCES `auth_group` (`id`),
  ADD CONSTRAINT `auth_user_groups_user_id_6a12ed8b_fk_auth_user_id` FOREIGN KEY (`user_id`) REFERENCES `auth_user` (`id`);

--
-- Constraints for table `auth_user_user_permissions`
--
ALTER TABLE `auth_user_user_permissions`
  ADD CONSTRAINT `auth_user_user_permi_permission_id_1fbb5f2c_fk_auth_perm` FOREIGN KEY (`permission_id`) REFERENCES `auth_permission` (`id`),
  ADD CONSTRAINT `auth_user_user_permissions_user_id_a95ead1b_fk_auth_user_id` FOREIGN KEY (`user_id`) REFERENCES `auth_user` (`id`);

--
-- Constraints for table `django_admin_log`
--
ALTER TABLE `django_admin_log`
  ADD CONSTRAINT `django_admin_log_content_type_id_c4bce8eb_fk_django_co` FOREIGN KEY (`content_type_id`) REFERENCES `django_content_type` (`id`),
  ADD CONSTRAINT `django_admin_log_user_id_c564eba6_fk_auth_user_id` FOREIGN KEY (`user_id`) REFERENCES `auth_user` (`id`);

--
-- Constraints for table `survey_device_user`
--
ALTER TABLE `survey_device_user`
  ADD CONSTRAINT `fk_survey_device_user_survey` FOREIGN KEY (`survey_id`) REFERENCES `survey_household` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `survey_household_aid`
--
ALTER TABLE `survey_household_aid`
  ADD CONSTRAINT `fk_survey_household_aid` FOREIGN KEY (`survey_id`) REFERENCES `survey_household` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `survey_household_family`
--
ALTER TABLE `survey_household_family`
  ADD CONSTRAINT `fk_survey_household_family` FOREIGN KEY (`survey_id`) REFERENCES `survey_household` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `survey_household_files`
--
ALTER TABLE `survey_household_files`
  ADD CONSTRAINT `fk_survey_files_survey` FOREIGN KEY (`survey_id`) REFERENCES `survey_household` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `survey_household_livelihood`
--
ALTER TABLE `survey_household_livelihood`
  ADD CONSTRAINT `fk_survey_household_livelihood` FOREIGN KEY (`survey_id`) REFERENCES `survey_household` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `survey_household_members`
--
ALTER TABLE `survey_household_members`
  ADD CONSTRAINT `fk_survey_household_members` FOREIGN KEY (`survey_id`) REFERENCES `survey_household` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `survey_household_residence`
--
ALTER TABLE `survey_household_residence`
  ADD CONSTRAINT `fk_household_residence` FOREIGN KEY (`survey_id`) REFERENCES `survey_household` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `survey_household_sectors`
--
ALTER TABLE `survey_household_sectors`
  ADD CONSTRAINT `fk_survey_household_sectors` FOREIGN KEY (`survey_id`) REFERENCES `survey_household` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `survey_household_skilled_worker`
--
ALTER TABLE `survey_household_skilled_worker`
  ADD CONSTRAINT `fk_survey_household_skilled_worker` FOREIGN KEY (`survey_id`) REFERENCES `survey_household` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `survey_member_livelihood`
--
ALTER TABLE `survey_member_livelihood`
  ADD CONSTRAINT `survey_member_livelihood_ibfk_1` FOREIGN KEY (`member_id`) REFERENCES `survey_household_members` (`id`) ON DELETE RESTRICT ON UPDATE RESTRICT;

--
-- Constraints for table `survey_member_sectors`
--
ALTER TABLE `survey_member_sectors`
  ADD CONSTRAINT `survey_member_sectors_ibfk_1` FOREIGN KEY (`member_id`) REFERENCES `survey_household_members` (`id`) ON DELETE RESTRICT ON UPDATE RESTRICT;

--
-- Constraints for table `survey_privacy_consents`
--
ALTER TABLE `survey_privacy_consents`
  ADD CONSTRAINT `fk_survey_privacy_consents` FOREIGN KEY (`survey_id`) REFERENCES `survey_household` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `survey_submit_payloads`
--
ALTER TABLE `survey_submit_payloads`
  ADD CONSTRAINT `fk_survey_submit_payloads` FOREIGN KEY (`survey_id`) REFERENCES `survey_household` (`id`) ON DELETE CASCADE;
COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
