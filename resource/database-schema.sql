-- phpMyAdmin SQL Dump
-- version 5.2.3
-- https://www.phpmyadmin.net/
--
-- Host: mariadb:3306
-- Generation Time: Dec 01, 2026 at 04:57 AM
-- Server version: 11.8.6-MariaDB-ubu2404
-- PHP Version: 8.3.36

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- Database: `platform-central`
--

-- --------------------------------------------------------

--
-- Table structure for table `activity_logs`
--

CREATE TABLE `activity_logs` (
  `id` int(11) NOT NULL,
  `company_id` int(11) NOT NULL,
  `admin_user_id` int(11) NOT NULL,
  `action` varchar(50) NOT NULL,
  `target_table` varchar(50) NOT NULL,
  `target_id` int(11) NOT NULL,
  `old_values` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`old_values`)),
  `new_values` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`new_values`)),
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `admin_users`
--

CREATE TABLE `admin_users` (
  `id` int(11) NOT NULL,
  `name` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `email` varchar(255) NOT NULL,
  `password_hash` varchar(255) DEFAULT NULL,
  `auth_provider` varchar(20) NOT NULL DEFAULT 'local',
  `sso_subject` varchar(64) DEFAULT NULL,
  `role` enum('Super Admin','Admin','Member','') NOT NULL DEFAULT 'Admin',
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `last_login_at` datetime DEFAULT NULL,
  `set_password_token` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL,
  `must_change_password` tinyint(1) NOT NULL DEFAULT 0,
  `default_company_id` int(11) DEFAULT NULL,
  `preferred_language` varchar(10) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `companies`
--

CREATE TABLE `companies` (
  `id` int(11) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `name` varchar(255) NOT NULL,
  `slug` varchar(255) NOT NULL,
  `status` enum('active','suspended') DEFAULT 'active',
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `company_attribute_values`
--

CREATE TABLE `company_attribute_values` (
  `id` int(11) NOT NULL,
  `company_id` int(11) NOT NULL,
  `attribute_id` int(11) NOT NULL,
  `value` text DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `company_user_map`
--

CREATE TABLE `company_user_map` (
  `admin_user_id` int(11) NOT NULL,
  `company_id` int(11) NOT NULL,
  `role` varchar(50) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `custom_attributes`
--

CREATE TABLE `custom_attributes` (
  `id` int(11) NOT NULL,
  `company_id` int(11) NOT NULL,
  `name` varchar(100) NOT NULL,
  `attribute_entity` enum('companies','employees','positions','') NOT NULL,
  `field_type` enum('text','number','date','boolean','dropdown','email') NOT NULL DEFAULT 'text',
  `dropdown_choice` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL DEFAULT '[]' CHECK (json_valid(`dropdown_choice`)),
  `is_required` tinyint(1) NOT NULL DEFAULT 0,
  `show_in_list` tinyint(1) NOT NULL DEFAULT 0,
  `show_in_dashboard` tinyint(1) NOT NULL DEFAULT 0
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `email_outbox`
--

CREATE TABLE `email_outbox` (
  `id` bigint(20) NOT NULL,
  `recipient` varchar(255) NOT NULL,
  `subject` varchar(255) NOT NULL,
  `body` text NOT NULL,
  `status` enum('new','processing','success','error','failed') NOT NULL DEFAULT 'new',
  `retry_count` tinyint(4) NOT NULL DEFAULT 0,
  `next_retry_at` datetime DEFAULT NULL,
  `error_message` text DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `notification_replies`
--

CREATE TABLE `notification_replies` (
  `id` char(36) NOT NULL,
  `task_id` char(36) NOT NULL,
  `central_tenant_id` int(11) NOT NULL,
  `author_system` varchar(50) NOT NULL,
  `author_user_id` varchar(64) NOT NULL,
  `author_display_name` varchar(150) NOT NULL,
  `message` text NOT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `notification_tasks`
--

CREATE TABLE `notification_tasks` (
  `id` char(36) NOT NULL,
  `idempotency_key` varchar(128) NOT NULL,
  `central_tenant_id` int(11) NOT NULL,
  `source_system` varchar(50) NOT NULL,
  `target_system` varchar(50) NOT NULL,
  `target_tenant_id` varchar(64) NOT NULL,
  `external_ref_id` varchar(128) DEFAULT NULL,
  `category` varchar(50) NOT NULL,
  `task_type` enum('ORDINARY','APPROVAL') NOT NULL DEFAULT 'ORDINARY',
  `visibility_label` varchar(50) DEFAULT NULL,
  `subject` varchar(255) NOT NULL,
  `body` text NOT NULL,
  `allow_reply` tinyint(1) NOT NULL DEFAULT 0,
  `callback_url` varchar(500) DEFAULT NULL,
  `approval_status` enum('NONE','PENDING','PROCESSING','APPROVED','REJECTED','EXPIRED') NOT NULL DEFAULT 'NONE',
  `acted_by_user_id` varchar(64) DEFAULT NULL,
  `acted_at` datetime DEFAULT NULL,
  `expires_at` datetime DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `notification_templates`
--

CREATE TABLE `notification_templates` (
  `id` int(11) NOT NULL,
  `template_code` varchar(80) NOT NULL,
  `locale` varchar(10) NOT NULL DEFAULT 'en',
  `subject` varchar(255) NOT NULL,
  `body` text NOT NULL,
  `default_ttl_seconds` int(11) DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `tenants`
--

CREATE TABLE `tenants` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `name` varchar(255) NOT NULL,
  `slug` varchar(255) NOT NULL,
  `status` enum('active','suspended') NOT NULL DEFAULT 'active',
  `plan` varchar(50) DEFAULT NULL,
  `billing_email` varchar(255) DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `tenant_languages`
--

CREATE TABLE `tenant_languages` (
  `id` int(11) NOT NULL,
  `company_id` int(11) NOT NULL,
  `language_code` varchar(10) NOT NULL,
  `language_name` varchar(50) NOT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `tenant_system_links`
--

CREATE TABLE `tenant_system_links` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `system` varchar(50) NOT NULL,
  `remote_public_id` char(36) NOT NULL,
  `remote_name` varchar(255) DEFAULT NULL,
  `sync_status` enum('pending','synced','failed','unlinked') NOT NULL DEFAULT 'pending',
  `remote_updated_at` datetime DEFAULT NULL,
  `last_synced_at` datetime DEFAULT NULL,
  `last_error` varchar(500) DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `tenant_user_map`
--

CREATE TABLE `tenant_user_map` (
  `admin_user_id` int(11) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `role` varchar(50) NOT NULL DEFAULT 'tenant_member',
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `user_channel_endpoints`
--

CREATE TABLE `user_channel_endpoints` (
  `id` bigint(20) NOT NULL,
  `central_tenant_id` int(11) NOT NULL,
  `target_system` varchar(50) NOT NULL,
  `target_user_id` varchar(64) NOT NULL,
  `channel` enum('LINE','TELEGRAM') NOT NULL,
  `destination_id` varchar(128) NOT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `verified_at` datetime DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `user_notifications`
--

CREATE TABLE `user_notifications` (
  `id` char(36) NOT NULL,
  `task_id` char(36) NOT NULL,
  `central_tenant_id` int(11) NOT NULL,
  `target_system` varchar(50) NOT NULL,
  `target_user_id` varchar(64) NOT NULL,
  `is_read` tinyint(1) NOT NULL DEFAULT 0,
  `read_at` datetime DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `user_notification_preferences`
--

CREATE TABLE `user_notification_preferences` (
  `central_tenant_id` int(11) NOT NULL,
  `target_system` varchar(50) NOT NULL,
  `target_user_id` varchar(64) NOT NULL,
  `category` varchar(50) NOT NULL,
  `locale` varchar(10) NOT NULL DEFAULT 'en',
  `soketi_enabled` tinyint(1) NOT NULL DEFAULT 1,
  `line_enabled` tinyint(1) NOT NULL DEFAULT 0,
  `telegram_enabled` tinyint(1) NOT NULL DEFAULT 0
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Indexes for dumped tables
--

--
-- Indexes for table `activity_logs`
--
ALTER TABLE `activity_logs`
  ADD PRIMARY KEY (`id`),
  ADD KEY `company_id` (`company_id`),
  ADD KEY `admin_user_id` (`admin_user_id`);

--
-- Indexes for table `admin_users`
--
ALTER TABLE `admin_users`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uk_admin_users_sso_subject` (`sso_subject`),
  ADD UNIQUE KEY `email` (`email`);

--
-- Indexes for table `companies`
--
ALTER TABLE `companies`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uk_companies_tenant_slug` (`tenant_id`,`slug`),
  ADD KEY `idx_companies_tenant` (`tenant_id`);

--
-- Indexes for table `company_attribute_values`
--
ALTER TABLE `company_attribute_values`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_company_attribute` (`company_id`,`attribute_id`),
  ADD KEY `company_id` (`company_id`),
  ADD KEY `attribute_id` (`attribute_id`);

--
-- Indexes for table `company_user_map`
--
ALTER TABLE `company_user_map`
  ADD PRIMARY KEY (`admin_user_id`,`company_id`),
  ADD KEY `company_id` (`company_id`);

--
-- Indexes for table `custom_attributes`
--
ALTER TABLE `custom_attributes`
  ADD PRIMARY KEY (`id`),
  ADD KEY `company_id` (`company_id`);

--
-- Indexes for table `email_outbox`
--
ALTER TABLE `email_outbox`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_worker_queue` (`status`,`next_retry_at`),
  ADD KEY `idx_purge_cleanup` (`status`,`updated_at`);

--
-- Indexes for table `notification_replies`
--
ALTER TABLE `notification_replies`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_task_replies` (`task_id`,`created_at`);

--
-- Indexes for table `notification_tasks`
--
ALTER TABLE `notification_tasks`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_idempotency` (`idempotency_key`),
  ADD KEY `idx_tenant_status` (`central_tenant_id`,`target_system`,`approval_status`,`expires_at`);

--
-- Indexes for table `notification_templates`
--
ALTER TABLE `notification_templates`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_template_locale` (`template_code`,`locale`);

--
-- Indexes for table `tenants`
--
ALTER TABLE `tenants`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uk_tenants_slug` (`slug`),
  ADD UNIQUE KEY `uk_tenants_public_id` (`public_id`);

--
-- Indexes for table `tenant_languages`
--
ALTER TABLE `tenant_languages`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_tenant_language` (`company_id`,`language_code`);

--
-- Indexes for table `tenant_system_links`
--
ALTER TABLE `tenant_system_links`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_tenant_system` (`tenant_id`,`system`),
  ADD UNIQUE KEY `uq_system_remote` (`system`,`remote_public_id`),
  ADD UNIQUE KEY `uq_tsl_public_id` (`public_id`),
  ADD UNIQUE KEY `uq_tsl_tenant_system` (`tenant_id`,`system`),
  ADD UNIQUE KEY `uq_tsl_system_remote` (`system`,`remote_public_id`),
  ADD KEY `idx_tsl_sync` (`sync_status`,`system`);

--
-- Indexes for table `tenant_user_map`
--
ALTER TABLE `tenant_user_map`
  ADD PRIMARY KEY (`admin_user_id`,`tenant_id`),
  ADD KEY `idx_tum_tenant` (`tenant_id`);

--
-- Indexes for table `user_channel_endpoints`
--
ALTER TABLE `user_channel_endpoints`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_user_channel` (`central_tenant_id`,`target_system`,`target_user_id`,`channel`);

--
-- Indexes for table `user_notifications`
--
ALTER TABLE `user_notifications`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_task_recipient` (`task_id`,`target_system`,`target_user_id`),
  ADD KEY `idx_inbox_feed` (`central_tenant_id`,`target_system`,`target_user_id`,`is_read`,`created_at`);

--
-- Indexes for table `user_notification_preferences`
--
ALTER TABLE `user_notification_preferences`
  ADD PRIMARY KEY (`central_tenant_id`,`target_system`,`target_user_id`,`category`);

--
-- AUTO_INCREMENT for dumped tables
--

--
-- AUTO_INCREMENT for table `activity_logs`
--
ALTER TABLE `activity_logs`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `admin_users`
--
ALTER TABLE `admin_users`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `companies`
--
ALTER TABLE `companies`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `company_attribute_values`
--
ALTER TABLE `company_attribute_values`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `custom_attributes`
--
ALTER TABLE `custom_attributes`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `email_outbox`
--
ALTER TABLE `email_outbox`
  MODIFY `id` bigint(20) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `notification_templates`
--
ALTER TABLE `notification_templates`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `tenants`
--
ALTER TABLE `tenants`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `tenant_languages`
--
ALTER TABLE `tenant_languages`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `tenant_system_links`
--
ALTER TABLE `tenant_system_links`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `user_channel_endpoints`
--
ALTER TABLE `user_channel_endpoints`
  MODIFY `id` bigint(20) NOT NULL AUTO_INCREMENT;
COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
