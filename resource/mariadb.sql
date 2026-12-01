-- phpMyAdmin SQL Dump
-- version 5.2.3
-- https://www.phpmyadmin.net/
--
-- Host: mariadb:3306
-- Generation Time: Dec 01, 2026 at 01:14 PM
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
-- Database: `adc`
--
CREATE DATABASE IF NOT EXISTS `adc` DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE `adc`;

-- --------------------------------------------------------

--
-- Table structure for table `ab_tests`
--

CREATE TABLE `ab_tests` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `public_id` char(36) NOT NULL,
  `company_id` bigint(20) UNSIGNED NOT NULL,
  `control_ad_id` bigint(20) UNSIGNED NOT NULL,
  `variant_ad_id` bigint(20) UNSIGNED NOT NULL,
  `kpi_target` varchar(100) NOT NULL,
  `confidence_score` decimal(5,2) DEFAULT 0.00,
  `status` enum('Running','Completed','Stopped') NOT NULL DEFAULT 'Running',
  `started_at` datetime NOT NULL DEFAULT current_timestamp(),
  `completed_at` datetime DEFAULT NULL,
  `winner_ad_id` bigint(20) UNSIGNED DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `account_audit_alerts`
--

CREATE TABLE `account_audit_alerts` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `rule_id` bigint(20) UNSIGNED DEFAULT NULL,
  `account_id` bigint(20) UNSIGNED DEFAULT NULL,
  `alert_message` text DEFAULT NULL,
  `action_payload` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`action_payload`)),
  `execution_status` enum('manual_review','approved_for_queue','processing','api_success','api_failed','rejected') NOT NULL DEFAULT 'manual_review',
  `status` enum('active','resolved') NOT NULL DEFAULT 'active',
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `resolved_at` datetime DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `admin_users`
--

CREATE TABLE `admin_users` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `public_id` char(36) NOT NULL,
  `name` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `email` varchar(255) NOT NULL,
  `password_hash` varchar(255) NOT NULL,
  `tiktok_open_id` varchar(64) DEFAULT NULL,
  `role` enum('Super Admin','Admin','Member','') NOT NULL DEFAULT 'Admin',
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `last_login_at` datetime DEFAULT NULL,
  `set_password_token` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL,
  `set_password_expires_at` datetime DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `admin_user_company_mappings`
--

CREATE TABLE `admin_user_company_mappings` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `admin_user_id` bigint(20) UNSIGNED NOT NULL,
  `company_id` bigint(20) UNSIGNED NOT NULL,
  `workspace_role` enum('Owner','Admin','Viewer') NOT NULL DEFAULT 'Viewer',
  `assigned_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `ads`
--

CREATE TABLE `ads` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `public_id` char(36) NOT NULL,
  `ad_group_id` bigint(20) UNSIGNED NOT NULL,
  `native_ad_id` varchar(255) DEFAULT NULL,
  `ad_type` varchar(100) DEFAULT NULL,
  `status` enum('Active','Paused','Removed','Draft') NOT NULL DEFAULT 'Draft',
  `headline` varchar(30) DEFAULT NULL,
  `description` varchar(90) DEFAULT NULL,
  `final_url` varchar(2048) DEFAULT NULL,
  `headlines_json` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`headlines_json`)),
  `descriptions_json` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`descriptions_json`)),
  `path1` varchar(15) DEFAULT NULL,
  `path2` varchar(15) DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `deleted_at` datetime DEFAULT NULL,
  `meta_creative_id` varchar(64) DEFAULT NULL COMMENT 'Native adcreative id returned at launch',
  `call_to_action` varchar(32) DEFAULT 'LEARN_MORE' COMMENT 'Meta call_to_action type e.g. LEARN_MORE',
  `link_description` varchar(255) DEFAULT NULL COMMENT 'Meta link_data.description (under headline)',
  `image_url` varchar(2048) DEFAULT NULL COMMENT 'Public image URL for link_data.picture — no /adimages upload in v1'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `ad_accounts`
--

CREATE TABLE `ad_accounts` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `public_id` char(36) NOT NULL,
  `company_id` bigint(20) UNSIGNED NOT NULL,
  `client_id` bigint(20) UNSIGNED DEFAULT NULL,
  `api_token_id` bigint(20) UNSIGNED DEFAULT NULL,
  `network_id` bigint(20) UNSIGNED NOT NULL,
  `currency_code` varchar(3) NOT NULL DEFAULT 'THB',
  `native_account_id` varchar(255) NOT NULL,
  `auth_type` enum('ServiceAccount','PermanentToken','OAuth2') NOT NULL,
  `service_account_json` text DEFAULT NULL,
  `permanent_access_token` text DEFAULT NULL,
  `refresh_token` text DEFAULT NULL,
  `token_expires_at` datetime DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `ad_account_invitations`
--

CREATE TABLE `ad_account_invitations` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `public_id` char(36) NOT NULL,
  `company_id` bigint(20) UNSIGNED NOT NULL,
  `network_id` bigint(20) UNSIGNED NOT NULL,
  `native_account_id` varchar(255) NOT NULL,
  `status` enum('pending','sent','accepted') NOT NULL DEFAULT 'pending',
  `error_message` text DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `ad_audit_alerts`
--

CREATE TABLE `ad_audit_alerts` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `rule_id` bigint(20) UNSIGNED DEFAULT NULL,
  `ad_asset_id` bigint(20) UNSIGNED DEFAULT NULL,
  `alert_message` text DEFAULT NULL,
  `action_payload` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`action_payload`)),
  `execution_status` enum('manual_review','approved_for_queue','processing','api_success','api_failed','rejected') NOT NULL DEFAULT 'manual_review',
  `status` enum('active','resolved') NOT NULL DEFAULT 'active',
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `resolved_at` datetime DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `ad_groups`
--

CREATE TABLE `ad_groups` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `public_id` char(36) NOT NULL,
  `campaign_id` bigint(20) UNSIGNED NOT NULL,
  `native_ad_group_id` varchar(255) DEFAULT NULL,
  `name` varchar(255) NOT NULL,
  `status` enum('Active','Paused','Removed','Draft') NOT NULL DEFAULT 'Draft',
  `cpc_bid` decimal(15,2) DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `meta_optimization_goal` varchar(64) DEFAULT NULL COMMENT 'Meta optimization goal e.g. LINK_CLICKS',
  `meta_billing_event` varchar(32) DEFAULT 'IMPRESSIONS' COMMENT 'Meta billing event e.g. IMPRESSIONS',
  `meta_bid_strategy` varchar(64) DEFAULT 'LOWEST_COST_WITHOUT_CAP' COMMENT 'Meta bid strategy enum',
  `meta_bid_amount` decimal(15,2) DEFAULT NULL COMMENT 'Required for COST_CAP / LOWEST_COST_WITH_BID_CAP',
  `meta_targeting_json` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL COMMENT 'Full targeting_spec persisted at draft-save time' CHECK (json_valid(`meta_targeting_json`))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `ad_group_audit_alerts`
--

CREATE TABLE `ad_group_audit_alerts` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `rule_id` bigint(20) UNSIGNED DEFAULT NULL,
  `ad_group_id` bigint(20) UNSIGNED DEFAULT NULL,
  `alert_message` text DEFAULT NULL,
  `action_payload` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`action_payload`)),
  `execution_status` enum('manual_review','approved_for_queue','processing','api_success','api_failed','rejected') NOT NULL DEFAULT 'manual_review',
  `status` enum('active','resolved') NOT NULL DEFAULT 'active',
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `resolved_at` datetime DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `ad_group_performance_daily`
--

CREATE TABLE `ad_group_performance_daily` (
  `ad_group_id` bigint(20) UNSIGNED NOT NULL,
  `perf_date` date NOT NULL,
  `impressions` bigint(20) UNSIGNED NOT NULL DEFAULT 0,
  `clicks` bigint(20) UNSIGNED NOT NULL DEFAULT 0,
  `cost` decimal(14,4) NOT NULL DEFAULT 0.0000,
  `conversions` decimal(14,4) NOT NULL DEFAULT 0.0000,
  `conversion_value` decimal(14,4) NOT NULL DEFAULT 0.0000,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `ad_networks`
--

CREATE TABLE `ad_networks` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `name` varchar(100) NOT NULL,
  `api_version` varchar(50) NOT NULL,
  `status` enum('active','inactive','maintenance') NOT NULL DEFAULT 'active',
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `ad_performance_daily`
--

CREATE TABLE `ad_performance_daily` (
  `ad_asset_id` bigint(20) UNSIGNED NOT NULL,
  `perf_date` date NOT NULL,
  `impressions` bigint(20) UNSIGNED NOT NULL DEFAULT 0,
  `clicks` bigint(20) UNSIGNED NOT NULL DEFAULT 0,
  `cost` decimal(14,4) NOT NULL DEFAULT 0.0000,
  `conversions` decimal(14,4) NOT NULL DEFAULT 0.0000,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `ad_tests`
--

CREATE TABLE `ad_tests` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `name` varchar(255) NOT NULL,
  `target_metric` enum('CTR','CONVERSION_RATE','ROAS') NOT NULL,
  `significance_threshold` decimal(5,2) NOT NULL DEFAULT 95.00,
  `status` enum('running','completed','paused') NOT NULL DEFAULT 'running',
  `started_at` datetime DEFAULT NULL,
  `completed_at` datetime DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `deleted_at` datetime DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `ad_test_variations`
--

CREATE TABLE `ad_test_variations` (
  `test_id` bigint(20) UNSIGNED NOT NULL,
  `ad_asset_id` bigint(20) UNSIGNED NOT NULL,
  `is_winner` tinyint(1) NOT NULL DEFAULT 0
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `api_tokens`
--

CREATE TABLE `api_tokens` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `client_id` bigint(20) UNSIGNED DEFAULT NULL,
  `platform` enum('google_ads','microsoft_ads','meta_ads','tiktok_ads','linkedin_ads') NOT NULL,
  `credentials` mediumtext NOT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `deleted_at` datetime DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `audit_alerts`
--

CREATE TABLE `audit_alerts` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `rule_id` bigint(20) UNSIGNED DEFAULT NULL,
  `network` varchar(32) NOT NULL DEFAULT 'google',
  `entity_type` varchar(20) NOT NULL COMMENT 'account|campaign|ad_group|keyword|ad',
  `entity_id` bigint(20) UNSIGNED NOT NULL COMMENT 'id in that network''s structure table',
  `alert_message` text DEFAULT NULL,
  `action_payload` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`action_payload`)),
  `execution_status` enum('manual_review','approved_for_queue','processing','api_success','api_failed','rejected') NOT NULL DEFAULT 'manual_review',
  `status` enum('active','resolved') NOT NULL DEFAULT 'active',
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `resolved_at` datetime DEFAULT NULL,
  `attempts` smallint(5) UNSIGNED NOT NULL DEFAULT 0,
  `last_error` varchar(1000) DEFAULT NULL,
  `next_retry_at` datetime DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `audit_logs`
--

CREATE TABLE `audit_logs` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `public_id` char(36) NOT NULL,
  `company_id` bigint(20) UNSIGNED NOT NULL,
  `rule_id` bigint(20) UNSIGNED NOT NULL,
  `ad_id` bigint(20) UNSIGNED DEFAULT NULL,
  `keyword_id` bigint(20) UNSIGNED DEFAULT NULL,
  `action_taken` enum('Paused','Alerted','None') NOT NULL DEFAULT 'None',
  `approval_status` enum('Pending','Approved','Rejected','Auto-Executed') NOT NULL DEFAULT 'Pending',
  `resolved_by` bigint(20) UNSIGNED DEFAULT NULL,
  `triggered_at` datetime NOT NULL DEFAULT current_timestamp(),
  `resolved_at` datetime DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `audit_rules`
--

CREATE TABLE `audit_rules` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `public_id` char(36) NOT NULL,
  `company_id` bigint(20) UNSIGNED NOT NULL,
  `network` varchar(32) NOT NULL DEFAULT 'google',
  `ad_account_id` bigint(20) UNSIGNED DEFAULT NULL,
  `campaign_id` bigint(20) UNSIGNED DEFAULT NULL,
  `rule_name` varchar(255) NOT NULL DEFAULT '',
  `created_by` bigint(20) UNSIGNED DEFAULT NULL,
  `is_global` tinyint(1) NOT NULL DEFAULT 0,
  `requires_human_approval` tinyint(1) NOT NULL DEFAULT 0,
  `rejection_reason` varchar(500) DEFAULT NULL,
  `target_entity` enum('account','campaign','ad_group','ad','keyword') NOT NULL,
  `metric` varchar(100) NOT NULL,
  `operator` enum('>','<','=','>=','<=') NOT NULL,
  `threshold_value` decimal(15,4) NOT NULL,
  `condition_logic` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`condition_logic`)),
  `priority` int(11) NOT NULL DEFAULT 0,
  `approval_status` enum('Draft','Pending','Active','Disabled','Rejected') NOT NULL DEFAULT 'Active',
  `grace_period_hours` int(11) DEFAULT 48,
  `minimum_impressions` int(11) DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `campaigns`
--

CREATE TABLE `campaigns` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `public_id` char(36) NOT NULL,
  `ad_account_id` bigint(20) UNSIGNED NOT NULL,
  `native_campaign_id` varchar(255) DEFAULT NULL,
  `name` varchar(255) NOT NULL,
  `status` enum('Active','Paused','Removed','Draft') NOT NULL DEFAULT 'Draft',
  `budget` decimal(15,2) DEFAULT 0.00,
  `daily_budget` decimal(15,2) DEFAULT NULL,
  `bidding_strategy` varchar(50) NOT NULL DEFAULT 'manual_cpc',
  `target_cpa` decimal(15,2) DEFAULT NULL,
  `geo_target_resource_names` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`geo_target_resource_names`)),
  `geo_target_display` varchar(255) DEFAULT NULL,
  `languages_json` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`languages_json`)),
  `eu_political_ads` tinyint(1) NOT NULL DEFAULT 0,
  `start_date` date DEFAULT NULL,
  `end_date` date DEFAULT NULL,
  `launched_at` datetime DEFAULT NULL,
  `assets_json` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`assets_json`)),
  `archived_at` datetime DEFAULT NULL COMMENT 'Local soft-archive timestamp; NULL = visible in campaign list.',
  `meta_objective` varchar(64) DEFAULT NULL COMMENT 'ODAX objective e.g. OUTCOME_TRAFFIC',
  `meta_special_ad_categories` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL COMMENT 'e.g. ["CREDIT","EMPLOYMENT","HOUSING"]; [] when none' CHECK (json_valid(`meta_special_ad_categories`)),
  `meta_page_id` varchar(64) DEFAULT NULL COMMENT 'Facebook Page used for object_story_spec'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `campaign_audit_alerts`
--

CREATE TABLE `campaign_audit_alerts` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `rule_id` bigint(20) UNSIGNED DEFAULT NULL,
  `campaign_id` bigint(20) UNSIGNED DEFAULT NULL,
  `alert_message` text DEFAULT NULL,
  `action_payload` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`action_payload`)),
  `execution_status` enum('manual_review','approved_for_queue','processing','api_success','api_failed','rejected') NOT NULL DEFAULT 'manual_review',
  `status` enum('active','resolved') NOT NULL DEFAULT 'active',
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `resolved_at` datetime DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `campaign_forecast_drafts`
--

CREATE TABLE `campaign_forecast_drafts` (
  `id` bigint(20) NOT NULL COMMENT 'Unique identifier for the forecast draft.',
  `client_id` bigint(20) UNSIGNED NOT NULL COMMENT 'Links the forecast to the prospective or current client. Required for CRM fallback logic.',
  `created_by` bigint(20) UNSIGNED DEFAULT NULL COMMENT 'Links to the admin_users table to track which marketer created the draft for accountability.',
  `draft_name` varchar(255) NOT NULL COMMENT 'Human-readable name, e.g., "Q3 Personal Injury Expansion Forecast".',
  `forecast_payload` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL COMMENT 'Stores the exact API parameters (target keywords, budget, locations) AND the local math output (Expected ROAS, Expected Sales).' CHECK (json_valid(`forecast_payload`)),
  `status` enum('draft','approved_for_launch','discarded') DEFAULT 'draft' COMMENT 'Tracks the lifecycle. "approved_for_launch" signals the Asynchronous Job Queue to build the real campaigns via the Google Ads API.',
  `created_at` timestamp NULL DEFAULT current_timestamp() COMMENT 'Timestamp of draft creation.',
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp() COMMENT 'Timestamp of last modification.',
  `deleted_at` timestamp NULL DEFAULT NULL COMMENT 'Soft delete timestamp to hide old or discarded drafts without permanently erasing the JSON payload history.'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci COMMENT='Staging area for Google Ads API pre-launch simulations. Fully isolated from core reporting tables.';

-- --------------------------------------------------------

--
-- Table structure for table `campaign_performance_daily`
--

CREATE TABLE `campaign_performance_daily` (
  `campaign_id` bigint(20) UNSIGNED NOT NULL,
  `perf_date` date NOT NULL,
  `impressions` bigint(20) UNSIGNED NOT NULL DEFAULT 0,
  `clicks` bigint(20) UNSIGNED NOT NULL DEFAULT 0,
  `cost` decimal(14,4) NOT NULL DEFAULT 0.0000,
  `conversions` decimal(14,4) NOT NULL DEFAULT 0.0000,
  `conversion_value` decimal(14,4) NOT NULL DEFAULT 0.0000,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `clients`
--

CREATE TABLE `clients` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `name` varchar(255) NOT NULL,
  `industry` varchar(255) DEFAULT NULL,
  `default_lead_close_rate` decimal(5,2) NOT NULL DEFAULT 10.00,
  `default_deal_value` decimal(12,2) NOT NULL DEFAULT 1000.00,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `deleted_at` datetime DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `client_users`
--

CREATE TABLE `client_users` (
  `user_id` bigint(20) UNSIGNED NOT NULL,
  `client_id` bigint(20) UNSIGNED NOT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `companies`
--

CREATE TABLE `companies` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` bigint(20) UNSIGNED DEFAULT NULL,
  `name` varchar(255) NOT NULL,
  `status` enum('active','suspended') NOT NULL DEFAULT 'active',
  `billing_status` enum('Active','Past Due','Canceled') DEFAULT 'Active',
  `subscription_tier` enum('Basic','Pro','Enterprise') NOT NULL DEFAULT 'Basic',
  `max_active_ads_quota` int(11) NOT NULL DEFAULT 500,
  `api_calls_per_minute_limit` int(11) NOT NULL DEFAULT 60,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `google_ads_targeting` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`google_ads_targeting`))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `company_domains`
--

CREATE TABLE `company_domains` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `public_id` char(36) NOT NULL,
  `company_id` bigint(20) UNSIGNED NOT NULL,
  `domain` varchar(255) NOT NULL,
  `gsc_property_url` varchar(512) DEFAULT NULL,
  `is_primary` tinyint(1) NOT NULL DEFAULT 0,
  `status` enum('active','inactive') NOT NULL DEFAULT 'active',
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `daily_metrics`
--

CREATE TABLE `daily_metrics` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `public_id` char(36) NOT NULL,
  `company_id` bigint(20) UNSIGNED NOT NULL,
  `entity_type` enum('Campaign','AdGroup','Ad','Keyword') NOT NULL,
  `entity_id` bigint(20) UNSIGNED NOT NULL,
  `date` date NOT NULL,
  `impressions` int(11) NOT NULL DEFAULT 0,
  `clicks` int(11) NOT NULL DEFAULT 0,
  `spend` decimal(12,4) NOT NULL DEFAULT 0.0000,
  `conversions` decimal(12,4) NOT NULL DEFAULT 0.0000,
  `conversion_value` decimal(12,4) NOT NULL DEFAULT 0.0000,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `forecast_cache`
--

CREATE TABLE `forecast_cache` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `public_id` char(36) NOT NULL,
  `company_id` bigint(20) UNSIGNED NOT NULL,
  `campaign_id` bigint(20) UNSIGNED DEFAULT NULL,
  `forecast_json` longtext NOT NULL,
  `expires_at` datetime NOT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `forecast_history`
--

CREATE TABLE `forecast_history` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `public_id` char(36) NOT NULL,
  `company_id` bigint(20) UNSIGNED NOT NULL,
  `forecast_cache_public_id` char(36) DEFAULT NULL,
  `budget` decimal(15,2) NOT NULL,
  `max_cpa` decimal(15,2) NOT NULL,
  `aov` decimal(15,2) NOT NULL,
  `lead_percentage` decimal(5,2) NOT NULL,
  `close_percentage` decimal(5,2) NOT NULL,
  `target_geo` varchar(255) NOT NULL,
  `target_geo_resource_names` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`target_geo_resource_names`)),
  `keywords` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL CHECK (json_valid(`keywords`)),
  `projected_revenue` decimal(15,2) NOT NULL DEFAULT 0.00,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `integration_settings`
--

CREATE TABLE `integration_settings` (
  `id` int(10) UNSIGNED NOT NULL,
  `public_id` char(36) NOT NULL,
  `company_id` int(10) UNSIGNED DEFAULT NULL,
  `tenant_id` bigint(20) UNSIGNED DEFAULT NULL,
  `provider` varchar(50) NOT NULL,
  `config` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL CHECK (json_valid(`config`)),
  `is_active` tinyint(1) NOT NULL DEFAULT 0,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `keywords`
--

CREATE TABLE `keywords` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `public_id` char(36) NOT NULL,
  `ad_group_id` bigint(20) UNSIGNED NOT NULL,
  `native_keyword_id` varchar(255) DEFAULT NULL,
  `text` varchar(255) NOT NULL,
  `match_type` enum('Exact','Phrase','Broad') NOT NULL,
  `status` enum('Active','Paused','Removed','Draft') NOT NULL DEFAULT 'Draft',
  `quality_score` int(11) DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `keyword_ads_results`
--

CREATE TABLE `keyword_ads_results` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `seed_keyword_id` bigint(20) UNSIGNED NOT NULL,
  `serpapi_scrape_id` bigint(20) UNSIGNED NOT NULL,
  `block_position` enum('top','bottom') NOT NULL,
  `position` tinyint(3) UNSIGNED NOT NULL,
  `title` varchar(512) DEFAULT NULL,
  `link` varchar(2048) DEFAULT NULL,
  `displayed_link` varchar(512) DEFAULT NULL,
  `domain` varchar(255) DEFAULT NULL,
  `description` text DEFAULT NULL,
  `sitelinks` longtext DEFAULT NULL CHECK (json_valid(`sitelinks`)),
  `extensions` longtext DEFAULT NULL CHECK (json_valid(`extensions`)),
  `is_self_domain` tinyint(1) NOT NULL DEFAULT 0,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `keyword_audit_alerts`
--

CREATE TABLE `keyword_audit_alerts` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `rule_id` bigint(20) UNSIGNED DEFAULT NULL,
  `keyword_id` bigint(20) UNSIGNED DEFAULT NULL,
  `alert_message` text DEFAULT NULL,
  `action_payload` longtext DEFAULT NULL CHECK (json_valid(`action_payload`)),
  `execution_status` enum('manual_review','approved_for_queue','processing','api_success','api_failed','rejected') NOT NULL DEFAULT 'manual_review',
  `status` enum('active','resolved') NOT NULL DEFAULT 'active',
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `resolved_at` datetime DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `keyword_immersive_products`
--

CREATE TABLE `keyword_immersive_products` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `seed_keyword_id` bigint(20) UNSIGNED NOT NULL,
  `serpapi_scrape_id` bigint(20) UNSIGNED NOT NULL,
  `position` smallint(5) UNSIGNED DEFAULT NULL,
  `category` varchar(255) DEFAULT NULL,
  `title` varchar(512) DEFAULT NULL,
  `source` varchar(255) DEFAULT NULL,
  `price` varchar(50) DEFAULT NULL,
  `extracted_price` decimal(12,2) DEFAULT NULL,
  `original_price` varchar(50) DEFAULT NULL,
  `extracted_original_price` decimal(12,2) DEFAULT NULL,
  `rating` decimal(3,2) DEFAULT NULL,
  `reviews` int(10) UNSIGNED DEFAULT NULL,
  `extensions` longtext DEFAULT NULL CHECK (json_valid(`extensions`)),
  `delivery` varchar(255) DEFAULT NULL,
  `product_location` varchar(255) DEFAULT NULL,
  `thumbnail` varchar(2048) DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `keyword_local_places`
--

CREATE TABLE `keyword_local_places` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `seed_keyword_id` bigint(20) UNSIGNED NOT NULL,
  `serpapi_scrape_id` bigint(20) UNSIGNED NOT NULL,
  `position` tinyint(3) UNSIGNED NOT NULL,
  `place_id` varchar(64) DEFAULT NULL,
  `title` varchar(512) DEFAULT NULL,
  `place_type` varchar(100) DEFAULT NULL,
  `address` varchar(512) DEFAULT NULL,
  `rating` decimal(3,2) DEFAULT NULL,
  `reviews` int(10) UNSIGNED DEFAULT NULL,
  `price` varchar(50) DEFAULT NULL,
  `description` varchar(1024) DEFAULT NULL,
  `gps_latitude` decimal(10,7) DEFAULT NULL,
  `gps_longitude` decimal(10,7) DEFAULT NULL,
  `lsig` varchar(255) DEFAULT NULL,
  `is_self_place` tinyint(1) NOT NULL DEFAULT 0,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `keyword_organic_results`
--

CREATE TABLE `keyword_organic_results` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `seed_keyword_id` bigint(20) UNSIGNED NOT NULL,
  `serpapi_scrape_id` bigint(20) UNSIGNED NOT NULL,
  `position` tinyint(3) UNSIGNED NOT NULL,
  `title` varchar(512) DEFAULT NULL,
  `link` varchar(2048) DEFAULT NULL,
  `displayed_link` varchar(512) DEFAULT NULL,
  `domain` varchar(255) DEFAULT NULL,
  `snippet` text DEFAULT NULL,
  `snippet_highlighted_words` longtext DEFAULT NULL CHECK (json_valid(`snippet_highlighted_words`)),
  `rich_snippet_extensions` longtext DEFAULT NULL CHECK (json_valid(`rich_snippet_extensions`)),
  `sitelinks` longtext DEFAULT NULL CHECK (json_valid(`sitelinks`)),
  `result_date` varchar(50) DEFAULT NULL,
  `is_self_domain` tinyint(1) NOT NULL DEFAULT 0,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `keyword_performance_daily`
--

CREATE TABLE `keyword_performance_daily` (
  `keyword_id` bigint(20) UNSIGNED NOT NULL,
  `perf_date` date NOT NULL,
  `impressions` bigint(20) UNSIGNED NOT NULL DEFAULT 0,
  `clicks` bigint(20) UNSIGNED NOT NULL DEFAULT 0,
  `cost` decimal(14,4) NOT NULL DEFAULT 0.0000,
  `conversions` decimal(14,4) NOT NULL DEFAULT 0.0000,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `keyword_perspectives`
--

CREATE TABLE `keyword_perspectives` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `seed_keyword_id` bigint(20) UNSIGNED NOT NULL,
  `serpapi_scrape_id` bigint(20) UNSIGNED NOT NULL,
  `source_type` enum('youtube','reddit','instagram','tiktok','forum','article','other') NOT NULL DEFAULT 'other',
  `title` varchar(512) DEFAULT NULL,
  `link` varchar(2048) DEFAULT NULL,
  `source_name` varchar(255) DEFAULT NULL,
  `author` varchar(255) DEFAULT NULL,
  `result_date` varchar(50) DEFAULT NULL,
  `duration` varchar(20) DEFAULT NULL,
  `thumbnail` varchar(2048) DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `keyword_position_history`
--

CREATE TABLE `keyword_position_history` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `seed_keyword_id` bigint(20) UNSIGNED NOT NULL,
  `tracked_date` date NOT NULL,
  `organic_position` decimal(5,1) DEFAULT NULL,
  `organic_source` enum('serpapi','gsc') DEFAULT NULL,
  `ad_position` tinyint(3) UNSIGNED DEFAULT NULL,
  `ad_block_location` enum('top','bottom') DEFAULT NULL,
  `local_pack_position` tinyint(3) UNSIGNED DEFAULT NULL,
  `top_competitor_domain` varchar(255) DEFAULT NULL,
  `competitor_ads_count` smallint(5) UNSIGNED DEFAULT NULL,
  `gsc_impressions` int(10) UNSIGNED DEFAULT NULL,
  `gsc_clicks` int(10) UNSIGNED DEFAULT NULL,
  `gsc_ctr` decimal(6,4) DEFAULT NULL,
  `gsc_position` decimal(6,2) DEFAULT NULL,
  `search_impression_share` decimal(5,4) DEFAULT NULL,
  `search_top_impression_share` decimal(5,4) DEFAULT NULL,
  `search_absolute_top_impression_share` decimal(5,4) DEFAULT NULL,
  `serpapi_scrape_id` bigint(20) UNSIGNED DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `keyword_questions`
--

CREATE TABLE `keyword_questions` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `seed_keyword_id` bigint(20) UNSIGNED NOT NULL,
  `serpapi_scrape_id` bigint(20) UNSIGNED NOT NULL,
  `source_block` enum('related_questions','things_to_know') NOT NULL,
  `question` varchar(1024) DEFAULT NULL,
  `answer_type` varchar(100) DEFAULT NULL,
  `title` varchar(512) DEFAULT NULL,
  `snippet` text DEFAULT NULL,
  `link` varchar(2048) DEFAULT NULL,
  `displayed_link` varchar(512) DEFAULT NULL,
  `result_date` varchar(50) DEFAULT NULL,
  `is_negative_candidate` tinyint(1) NOT NULL DEFAULT 0,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `keyword_refine_filters`
--

CREATE TABLE `keyword_refine_filters` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `seed_keyword_id` bigint(20) UNSIGNED NOT NULL,
  `serpapi_scrape_id` bigint(20) UNSIGNED NOT NULL,
  `filter_category` varchar(100) NOT NULL,
  `option_text` varchar(255) NOT NULL,
  `serpapi_link` varchar(2048) DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `keyword_related_searches`
--

CREATE TABLE `keyword_related_searches` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `seed_keyword_id` bigint(20) UNSIGNED NOT NULL,
  `serpapi_scrape_id` bigint(20) UNSIGNED NOT NULL,
  `query_text` varchar(500) NOT NULL,
  `link` varchar(2048) DEFAULT NULL,
  `serpapi_link` varchar(2048) DEFAULT NULL,
  `expanded_seed_keyword_id` bigint(20) UNSIGNED DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `meta_ads`
--

CREATE TABLE `meta_ads` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `meta_ad_set_id` bigint(20) UNSIGNED NOT NULL,
  `native_ad_id` varchar(64) NOT NULL,
  `name` varchar(255) NOT NULL,
  `status` varchar(32) NOT NULL DEFAULT 'ACTIVE',
  `creative_json` mediumtext DEFAULT NULL COMMENT '{"primary_text": "...", "headlines": [...], "link": "..."}',
  `final_url` varchar(2048) DEFAULT NULL,
  `synced_at` datetime DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `meta_ad_folders`
--

CREATE TABLE `meta_ad_folders` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `public_id` char(36) NOT NULL,
  `company_id` bigint(20) UNSIGNED NOT NULL,
  `name` varchar(120) NOT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `meta_ad_performance_daily`
--

CREATE TABLE `meta_ad_performance_daily` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `meta_ad_id` bigint(20) UNSIGNED NOT NULL,
  `perf_date` date NOT NULL,
  `spend` decimal(14,2) NOT NULL DEFAULT 0.00,
  `impressions` bigint(20) UNSIGNED NOT NULL DEFAULT 0,
  `reach` bigint(20) UNSIGNED NOT NULL DEFAULT 0,
  `inline_clicks` bigint(20) UNSIGNED NOT NULL DEFAULT 0,
  `purchases` decimal(14,4) NOT NULL DEFAULT 0.0000,
  `revenue` decimal(14,2) NOT NULL DEFAULT 0.00,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `meta_ad_sets`
--

CREATE TABLE `meta_ad_sets` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `meta_campaign_id` bigint(20) UNSIGNED NOT NULL,
  `native_ad_set_id` varchar(64) NOT NULL,
  `name` varchar(255) NOT NULL,
  `status` varchar(32) NOT NULL DEFAULT 'ACTIVE',
  `optimization_goal` varchar(64) DEFAULT NULL,
  `billing_event` varchar(64) DEFAULT NULL,
  `daily_budget` decimal(14,2) DEFAULT NULL,
  `synced_at` datetime DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `meta_ad_set_performance_daily`
--

CREATE TABLE `meta_ad_set_performance_daily` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `meta_ad_set_id` bigint(20) UNSIGNED NOT NULL,
  `perf_date` date NOT NULL,
  `spend` decimal(14,2) NOT NULL DEFAULT 0.00,
  `impressions` bigint(20) UNSIGNED NOT NULL DEFAULT 0,
  `reach` bigint(20) UNSIGNED NOT NULL DEFAULT 0,
  `inline_clicks` bigint(20) UNSIGNED NOT NULL DEFAULT 0,
  `purchases` decimal(14,4) NOT NULL DEFAULT 0.0000,
  `revenue` decimal(14,2) NOT NULL DEFAULT 0.00,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `meta_campaigns`
--

CREATE TABLE `meta_campaigns` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `ad_account_id` bigint(20) UNSIGNED NOT NULL,
  `native_campaign_id` varchar(64) NOT NULL,
  `name` varchar(255) NOT NULL,
  `status` varchar(32) NOT NULL DEFAULT 'ACTIVE',
  `objective` varchar(64) DEFAULT NULL,
  `daily_budget` decimal(14,2) DEFAULT NULL,
  `synced_at` datetime DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `meta_campaign_performance_daily`
--

CREATE TABLE `meta_campaign_performance_daily` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `meta_campaign_id` bigint(20) UNSIGNED NOT NULL,
  `perf_date` date NOT NULL,
  `spend` decimal(14,2) NOT NULL DEFAULT 0.00,
  `impressions` bigint(20) UNSIGNED NOT NULL DEFAULT 0,
  `reach` bigint(20) UNSIGNED NOT NULL DEFAULT 0,
  `inline_clicks` bigint(20) UNSIGNED NOT NULL DEFAULT 0,
  `purchases` decimal(14,4) NOT NULL DEFAULT 0.0000,
  `revenue` decimal(14,2) NOT NULL DEFAULT 0.00,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `meta_forecast_history`
--

CREATE TABLE `meta_forecast_history` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `public_id` char(36) NOT NULL,
  `company_id` bigint(20) UNSIGNED NOT NULL,
  `forecast_cache_public_id` char(36) DEFAULT NULL,
  `budget` decimal(15,2) NOT NULL,
  `max_cpa` decimal(15,2) NOT NULL,
  `aov` decimal(15,2) NOT NULL,
  `lead_percentage` decimal(5,2) NOT NULL,
  `close_percentage` decimal(5,2) NOT NULL,
  `optimization_goal` varchar(50) NOT NULL,
  `est_cpr` decimal(15,2) DEFAULT NULL,
  `age_min` int(10) UNSIGNED NOT NULL DEFAULT 18,
  `age_max` int(10) UNSIGNED NOT NULL DEFAULT 65,
  `geo_locations` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`geo_locations`)),
  `interests` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`interests`)),
  `behaviors` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`behaviors`)),
  `placements` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`placements`)),
  `projected_revenue` decimal(15,2) NOT NULL DEFAULT 0.00,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `meta_saved_ads`
--

CREATE TABLE `meta_saved_ads` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `public_id` char(36) NOT NULL,
  `company_id` bigint(20) UNSIGNED NOT NULL,
  `library_id` varchar(32) NOT NULL,
  `item_json` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`item_json`)),
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `meta_saved_ad_folders`
--

CREATE TABLE `meta_saved_ad_folders` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `saved_ad_id` bigint(20) UNSIGNED NOT NULL,
  `folder_id` bigint(20) UNSIGNED NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `offline_conversions`
--

CREATE TABLE `offline_conversions` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `company_id` bigint(20) UNSIGNED NOT NULL,
  `conversion_value` decimal(15,2) NOT NULL DEFAULT 0.00,
  `processed_at` datetime NOT NULL DEFAULT current_timestamp(),
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `openproject_bug_reports`
--

CREATE TABLE `openproject_bug_reports` (
  `id` int(10) UNSIGNED NOT NULL,
  `public_id` char(36) NOT NULL,
  `company_id` int(10) UNSIGNED NOT NULL,
  `reporter_user_id` int(10) UNSIGNED NOT NULL,
  `reporter_name` varchar(255) NOT NULL DEFAULT '',
  `reporter_email` varchar(255) NOT NULL DEFAULT '',
  `title` varchar(500) NOT NULL,
  `description` mediumtext DEFAULT NULL,
  `attachments` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`attachments`)),
  `work_package_id` int(11) DEFAULT NULL,
  `status` enum('queued','processing','submitted','failed') NOT NULL DEFAULT 'queued',
  `attempts` tinyint(3) UNSIGNED NOT NULL DEFAULT 0,
  `error_message` text DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `queued_at` datetime DEFAULT NULL,
  `processed_at` datetime DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `platform_settings`
--

CREATE TABLE `platform_settings` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `setting_key` varchar(100) NOT NULL,
  `setting_value` mediumtext DEFAULT NULL,
  `is_secret` tinyint(1) NOT NULL DEFAULT 0,
  `updated_by` bigint(20) UNSIGNED DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `research_campaigns`
--

CREATE TABLE `research_campaigns` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `public_id` char(36) NOT NULL,
  `company_id` bigint(20) UNSIGNED NOT NULL,
  `ad_account_id` bigint(20) UNSIGNED DEFAULT NULL,
  `company_domain_id` bigint(20) UNSIGNED DEFAULT NULL,
  `name` varchar(255) NOT NULL,
  `description` text DEFAULT NULL,
  `default_location` varchar(255) DEFAULT NULL,
  `default_google_domain` varchar(100) NOT NULL DEFAULT 'google.com',
  `default_language` varchar(20) NOT NULL DEFAULT 'en',
  `default_device` enum('desktop','mobile','tablet') NOT NULL DEFAULT 'desktop',
  `tracking_frequency` enum('manual','daily','weekly') NOT NULL DEFAULT 'manual',
  `status` enum('active','paused','archived') NOT NULL DEFAULT 'active',
  `created_by` bigint(20) UNSIGNED DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `deleted_at` datetime DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `rule_actions`
--

CREATE TABLE `rule_actions` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `rule_id` bigint(20) UNSIGNED NOT NULL,
  `action_type` enum('Alert','Pause','AlertAndPause') NOT NULL,
  `notification_channel` enum('Slack','Email','Webhook','None') DEFAULT 'None',
  `webhook_url` varchar(2048) DEFAULT NULL,
  `slack_channel` varchar(255) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `seed_keywords`
--

CREATE TABLE `seed_keywords` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `public_id` char(36) NOT NULL,
  `research_campaign_id` bigint(20) UNSIGNED NOT NULL,
  `keyword_text` varchar(500) NOT NULL,
  `source` enum('manual','csv','gsc_striking_distance','gsc_high_impression_low_ctr','gsc_top_winners','serpapi_expansion') NOT NULL DEFAULT 'manual',
  `import_batch_id` char(36) DEFAULT NULL,
  `parent_seed_keyword_id` bigint(20) UNSIGNED DEFAULT NULL,
  `expansion_depth` tinyint(3) UNSIGNED NOT NULL DEFAULT 0,
  `location` varchar(255) DEFAULT NULL,
  `google_domain` varchar(100) DEFAULT NULL,
  `language` varchar(20) DEFAULT NULL,
  `device` enum('desktop','mobile','tablet') DEFAULT NULL,
  `scrape_status` enum('pending','queued','scraping','scraped','failed') NOT NULL DEFAULT 'pending',
  `next_scrape_at` datetime DEFAULT NULL,
  `last_scraped_at` datetime DEFAULT NULL,
  `scrape_fail_count` tinyint(3) UNSIGNED NOT NULL DEFAULT 0,
  `serpapi_search_id` varchar(64) DEFAULT NULL,
  `gsc_impressions` int(10) UNSIGNED DEFAULT NULL,
  `gsc_clicks` int(10) UNSIGNED DEFAULT NULL,
  `gsc_ctr` decimal(6,4) DEFAULT NULL,
  `gsc_position` decimal(6,2) DEFAULT NULL,
  `gsc_synced_at` datetime DEFAULT NULL,
  `self_organic_position` decimal(5,1) DEFAULT NULL,
  `self_organic_url` varchar(2048) DEFAULT NULL,
  `self_ad_position` tinyint(3) UNSIGNED DEFAULT NULL,
  `self_ad_block` enum('top','bottom') DEFAULT NULL,
  `self_local_position` tinyint(3) UNSIGNED DEFAULT NULL,
  `positions_updated_at` datetime DEFAULT NULL,
  `search_impression_share` decimal(5,4) DEFAULT NULL,
  `search_top_impression_share` decimal(5,4) DEFAULT NULL,
  `search_absolute_top_impression_share` decimal(5,4) DEFAULT NULL,
  `auction_stats_synced_at` datetime DEFAULT NULL,
  `gads_avg_monthly_searches` int(10) UNSIGNED DEFAULT NULL,
  `gads_monthly_volumes` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`gads_monthly_volumes`)),
  `gads_competition` varchar(16) DEFAULT NULL,
  `gads_competition_index` tinyint(3) UNSIGNED DEFAULT NULL,
  `gads_low_bid_micros` bigint(20) UNSIGNED DEFAULT NULL,
  `gads_high_bid_micros` bigint(20) UNSIGNED DEFAULT NULL,
  `gads_currency` char(3) DEFAULT NULL,
  `gads_synced_at` datetime DEFAULT NULL,
  `gads_sync_status` enum('idle','pending','processing','done','failed') NOT NULL DEFAULT 'idle',
  `gads_sync_requested_at` datetime DEFAULT NULL,
  `gads_sync_locked_at` datetime DEFAULT NULL,
  `gads_sync_attempts` tinyint(3) UNSIGNED NOT NULL DEFAULT 0,
  `gads_sync_next_at` datetime DEFAULT NULL,
  `gads_sync_error` varchar(500) DEFAULT NULL,
  `competitor_ads_count` smallint(5) UNSIGNED NOT NULL DEFAULT 0,
  `top_competitor_domain` varchar(255) DEFAULT NULL,
  `cannibalization_risk` enum('unknown','low','medium','high') NOT NULL DEFAULT 'unknown',
  `negative_keyword_suggestions` longtext DEFAULT NULL CHECK (json_valid(`negative_keyword_suggestions`)),
  `precheck_result` longtext DEFAULT NULL CHECK (json_valid(`precheck_result`)),
  `prechecked_at` datetime DEFAULT NULL,
  `forecast_history_id` bigint(20) UNSIGNED DEFAULT NULL,
  `forecast_verdict` enum('none','green','red') NOT NULL DEFAULT 'none',
  `staged_keyword_id` bigint(20) UNSIGNED DEFAULT NULL,
  `status` enum('active','paused','archived') NOT NULL DEFAULT 'active',
  `is_favorite` tinyint(1) NOT NULL DEFAULT 0,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `serpapi_scrapes`
--

CREATE TABLE `serpapi_scrapes` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `seed_keyword_id` bigint(20) UNSIGNED NOT NULL,
  `serpapi_search_id` varchar(64) DEFAULT NULL,
  `status` enum('success','failed','no_results') NOT NULL,
  `engine` varchar(50) NOT NULL DEFAULT 'google',
  `query_text` varchar(500) NOT NULL,
  `location_requested` varchar(255) DEFAULT NULL,
  `location_used` varchar(255) DEFAULT NULL,
  `google_domain` varchar(100) DEFAULT NULL,
  `language` varchar(20) DEFAULT NULL,
  `device` varchar(20) DEFAULT NULL,
  `total_results` bigint(20) UNSIGNED DEFAULT NULL,
  `time_taken` decimal(6,2) DEFAULT NULL,
  `error_message` text DEFAULT NULL,
  `raw_json` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`raw_json`)),
  `scraped_at` datetime DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `staff`
--

CREATE TABLE `staff` (
  `id` int(11) NOT NULL,
  `public_id` char(36) DEFAULT NULL,
  `name` varchar(255) NOT NULL,
  `email` varchar(255) NOT NULL,
  `password_hash` varchar(255) NOT NULL,
  `role` varchar(50) NOT NULL DEFAULT 'admin',
  `is_active` tinyint(1) DEFAULT 1,
  `last_login_at` timestamp NULL DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `tenants`
--

CREATE TABLE `tenants` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `public_id` char(36) NOT NULL,
  `name` varchar(255) NOT NULL,
  `slug` varchar(255) NOT NULL,
  `status` enum('active','suspended') NOT NULL DEFAULT 'active',
  `plan` varchar(50) DEFAULT NULL,
  `billing_email` varchar(255) DEFAULT NULL,
  `billing_status` varchar(50) DEFAULT NULL,
  `subscription_tier` varchar(50) DEFAULT NULL,
  `max_active_ads_quota` int(11) NOT NULL DEFAULT 0,
  `api_calls_per_minute_limit` int(11) NOT NULL DEFAULT 60,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `tiktok_forecast_history`
--

CREATE TABLE `tiktok_forecast_history` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `public_id` char(36) NOT NULL,
  `company_id` bigint(20) UNSIGNED NOT NULL,
  `forecast_cache_public_id` char(36) DEFAULT NULL,
  `budget` decimal(15,2) NOT NULL,
  `max_cpa` decimal(15,2) NOT NULL,
  `aov` decimal(15,2) NOT NULL,
  `lead_percentage` decimal(5,2) NOT NULL,
  `close_percentage` decimal(5,2) NOT NULL,
  `optimization_goal` varchar(50) NOT NULL,
  `est_cpr` decimal(15,2) DEFAULT NULL,
  `age_min` int(10) UNSIGNED NOT NULL DEFAULT 18,
  `age_max` int(10) UNSIGNED NOT NULL DEFAULT 65,
  `gender` varchar(20) NOT NULL DEFAULT 'ALL',
  `geo_locations` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`geo_locations`)),
  `interests` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`interests`)),
  `hashtags` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`hashtags`)),
  `interactions` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`interactions`)),
  `placements` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`placements`)),
  `projected_revenue` decimal(15,2) NOT NULL DEFAULT 0.00,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `url_crawl_logs`
--

CREATE TABLE `url_crawl_logs` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `ad_asset_id` bigint(20) UNSIGNED NOT NULL,
  `url` varchar(2048) NOT NULL,
  `http_status_code` int(11) DEFAULT NULL,
  `page_load_speed_ms` int(11) DEFAULT NULL,
  `checked_at` datetime DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `webhook_logs`
--

CREATE TABLE `webhook_logs` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `company_id` bigint(20) UNSIGNED DEFAULT NULL,
  `event_id` varchar(255) NOT NULL,
  `payload` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL CHECK (json_valid(`payload`)),
  `status` enum('Success','Failed','Duplicate') NOT NULL,
  `error_message` text DEFAULT NULL,
  `received_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Indexes for dumped tables
--

--
-- Indexes for table `ab_tests`
--
ALTER TABLE `ab_tests`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `public_id` (`public_id`),
  ADD KEY `fk_ab_tests_company` (`company_id`),
  ADD KEY `fk_ab_tests_control_ad` (`control_ad_id`),
  ADD KEY `fk_ab_tests_variant_ad` (`variant_ad_id`);

--
-- Indexes for table `account_audit_alerts`
--
ALTER TABLE `account_audit_alerts`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_account_audit_alerts_rule_id` (`rule_id`),
  ADD KEY `idx_account_audit_alerts_execution_status` (`execution_status`),
  ADD KEY `idx_account_audit_alerts_status` (`status`),
  ADD KEY `idx_account_audit_alerts_account_id` (`account_id`);

--
-- Indexes for table `admin_users`
--
ALTER TABLE `admin_users`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `public_id` (`public_id`),
  ADD UNIQUE KEY `email` (`email`),
  ADD UNIQUE KEY `uniq_admin_users_tiktok_open_id` (`tiktok_open_id`);

--
-- Indexes for table `admin_user_company_mappings`
--
ALTER TABLE `admin_user_company_mappings`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `idx_user_company_mapping` (`admin_user_id`,`company_id`),
  ADD KEY `fk_mapping_company` (`company_id`);

--
-- Indexes for table `ads`
--
ALTER TABLE `ads`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `public_id` (`public_id`),
  ADD KEY `fk_ads_ad_group` (`ad_group_id`);

--
-- Indexes for table `ad_accounts`
--
ALTER TABLE `ad_accounts`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_ad_accounts_public_id` (`public_id`),
  ADD UNIQUE KEY `unique_ad_accounts_company_network_native` (`company_id`,`network_id`,`native_account_id`),
  ADD KEY `idx_ad_accounts_company_id` (`company_id`),
  ADD KEY `idx_ad_accounts_network_id` (`network_id`),
  ADD KEY `idx_ad_accounts_client_id` (`client_id`),
  ADD KEY `idx_ad_accounts_api_token_id` (`api_token_id`);

--
-- Indexes for table `ad_account_invitations`
--
ALTER TABLE `ad_account_invitations`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_ad_account_invitations_public_id` (`public_id`),
  ADD UNIQUE KEY `unique_ad_account_invitations_company_network_native_active` (`company_id`,`network_id`,`native_account_id`,`status`),
  ADD KEY `idx_ad_account_invitations_company_id` (`company_id`),
  ADD KEY `idx_ad_account_invitations_network_id` (`network_id`);

--
-- Indexes for table `ad_audit_alerts`
--
ALTER TABLE `ad_audit_alerts`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_ad_audit_alerts_rule_id` (`rule_id`),
  ADD KEY `idx_ad_audit_alerts_execution_status` (`execution_status`),
  ADD KEY `idx_ad_audit_alerts_status` (`status`),
  ADD KEY `idx_ad_audit_alerts_ad_asset_id` (`ad_asset_id`);

--
-- Indexes for table `ad_groups`
--
ALTER TABLE `ad_groups`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `public_id` (`public_id`),
  ADD KEY `fk_ad_groups_campaign` (`campaign_id`);

--
-- Indexes for table `ad_group_audit_alerts`
--
ALTER TABLE `ad_group_audit_alerts`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_ad_group_audit_alerts_rule_id` (`rule_id`),
  ADD KEY `idx_ad_group_audit_alerts_execution_status` (`execution_status`),
  ADD KEY `idx_ad_group_audit_alerts_status` (`status`),
  ADD KEY `idx_ad_group_audit_alerts_ad_group_id` (`ad_group_id`);

--
-- Indexes for table `ad_group_performance_daily`
--
ALTER TABLE `ad_group_performance_daily`
  ADD PRIMARY KEY (`ad_group_id`,`perf_date`),
  ADD KEY `idx_adgroup_perf_date` (`perf_date`);

--
-- Indexes for table `ad_networks`
--
ALTER TABLE `ad_networks`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_ad_networks_name` (`name`);

--
-- Indexes for table `ad_performance_daily`
--
ALTER TABLE `ad_performance_daily`
  ADD PRIMARY KEY (`ad_asset_id`,`perf_date`),
  ADD KEY `idx_ad_perf_date` (`perf_date`);

--
-- Indexes for table `ad_tests`
--
ALTER TABLE `ad_tests`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `ad_test_variations`
--
ALTER TABLE `ad_test_variations`
  ADD PRIMARY KEY (`test_id`,`ad_asset_id`),
  ADD KEY `idx_ad_test_variations_ad_asset_id` (`ad_asset_id`);

--
-- Indexes for table `api_tokens`
--
ALTER TABLE `api_tokens`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_api_tokens_client_id` (`client_id`),
  ADD KEY `idx_api_tokens_platform` (`platform`),
  ADD KEY `idx_api_tokens_deleted_at` (`deleted_at`);

--
-- Indexes for table `audit_alerts`
--
ALTER TABLE `audit_alerts`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_alerts_exec` (`execution_status`,`status`),
  ADD KEY `idx_alerts_entity_id` (`entity_id`),
  ADD KEY `idx_alerts_rule` (`rule_id`),
  ADD KEY `idx_alerts_entity_type` (`entity_type`,`entity_id`),
  ADD KEY `idx_alerts_retry` (`execution_status`,`next_retry_at`);

--
-- Indexes for table `audit_logs`
--
ALTER TABLE `audit_logs`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_audit_logs_public_id` (`public_id`),
  ADD KEY `idx_audit_logs_company_id` (`company_id`),
  ADD KEY `idx_audit_logs_rule_id` (`rule_id`),
  ADD KEY `idx_audit_logs_ad_id` (`ad_id`),
  ADD KEY `idx_audit_logs_keyword_id` (`keyword_id`),
  ADD KEY `idx_audit_logs_approval_status` (`approval_status`),
  ADD KEY `idx_audit_logs_triggered_at` (`triggered_at`),
  ADD KEY `audit_logs_resolved_by_fk` (`resolved_by`);

--
-- Indexes for table `audit_rules`
--
ALTER TABLE `audit_rules`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `public_id` (`public_id`),
  ADD KEY `fk_audit_rules_company` (`company_id`),
  ADD KEY `fk_audit_rules_created_by` (`created_by`),
  ADD KEY `idx_audit_rules_scope` (`ad_account_id`,`campaign_id`);

--
-- Indexes for table `campaigns`
--
ALTER TABLE `campaigns`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `public_id` (`public_id`),
  ADD KEY `fk_campaigns_ad_account` (`ad_account_id`);

--
-- Indexes for table `campaign_audit_alerts`
--
ALTER TABLE `campaign_audit_alerts`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_campaign_audit_alerts_rule_id` (`rule_id`),
  ADD KEY `idx_campaign_audit_alerts_execution_status` (`execution_status`),
  ADD KEY `idx_campaign_audit_alerts_status` (`status`),
  ADD KEY `idx_campaign_audit_alerts_campaign_id` (`campaign_id`);

--
-- Indexes for table `campaign_forecast_drafts`
--
ALTER TABLE `campaign_forecast_drafts`
  ADD PRIMARY KEY (`id`),
  ADD KEY `fk_forecast_client` (`client_id`),
  ADD KEY `fk_forecast_user` (`created_by`);

--
-- Indexes for table `campaign_performance_daily`
--
ALTER TABLE `campaign_performance_daily`
  ADD PRIMARY KEY (`campaign_id`,`perf_date`),
  ADD KEY `idx_camp_perf_date` (`perf_date`);

--
-- Indexes for table `clients`
--
ALTER TABLE `clients`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_clients_deleted_at` (`deleted_at`);

--
-- Indexes for table `client_users`
--
ALTER TABLE `client_users`
  ADD PRIMARY KEY (`user_id`,`client_id`),
  ADD KEY `idx_client_users_client_id` (`client_id`);

--
-- Indexes for table `companies`
--
ALTER TABLE `companies`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `public_id` (`public_id`),
  ADD KEY `idx_companies_tenant_id` (`tenant_id`);

--
-- Indexes for table `company_domains`
--
ALTER TABLE `company_domains`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_company_domains_public_id` (`public_id`),
  ADD UNIQUE KEY `unique_company_domains_company_domain` (`company_id`,`domain`),
  ADD KEY `idx_company_domains_company_id` (`company_id`);

--
-- Indexes for table `daily_metrics`
--
ALTER TABLE `daily_metrics`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `public_id` (`public_id`),
  ADD UNIQUE KEY `idx_daily_entity` (`entity_type`,`entity_id`,`date`),
  ADD KEY `fk_daily_metrics_company` (`company_id`);

--
-- Indexes for table `forecast_cache`
--
ALTER TABLE `forecast_cache`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_forecast_cache_public_id` (`public_id`),
  ADD KEY `idx_forecast_cache_company_id` (`company_id`),
  ADD KEY `idx_forecast_cache_campaign_id` (`campaign_id`);

--
-- Indexes for table `forecast_history`
--
ALTER TABLE `forecast_history`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_forecast_history_public_id` (`public_id`),
  ADD KEY `idx_forecast_history_company_id` (`company_id`),
  ADD KEY `idx_forecast_history_created_at` (`created_at`);

--
-- Indexes for table `integration_settings`
--
ALTER TABLE `integration_settings`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_integration_settings` (`company_id`,`provider`),
  ADD UNIQUE KEY `uq_integration_settings_tenant` (`tenant_id`,`provider`),
  ADD KEY `idx_integration_settings_company` (`company_id`);

--
-- Indexes for table `keywords`
--
ALTER TABLE `keywords`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `public_id` (`public_id`),
  ADD KEY `fk_keywords_ad_group` (`ad_group_id`);

--
-- Indexes for table `keyword_ads_results`
--
ALTER TABLE `keyword_ads_results`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_kw_ads_keyword_block_pos` (`seed_keyword_id`,`block_position`,`position`),
  ADD KEY `idx_kw_ads_domain` (`domain`),
  ADD KEY `idx_kw_ads_scrape` (`serpapi_scrape_id`);

--
-- Indexes for table `keyword_audit_alerts`
--
ALTER TABLE `keyword_audit_alerts`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_keyword_audit_alerts_rule_id` (`rule_id`),
  ADD KEY `idx_keyword_audit_alerts_execution_status` (`execution_status`),
  ADD KEY `idx_keyword_audit_alerts_status` (`status`),
  ADD KEY `idx_keyword_audit_alerts_keyword_id` (`keyword_id`);

--
-- Indexes for table `keyword_immersive_products`
--
ALTER TABLE `keyword_immersive_products`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_kw_products_seed_keyword` (`seed_keyword_id`),
  ADD KEY `idx_kw_products_scrape` (`serpapi_scrape_id`);

--
-- Indexes for table `keyword_local_places`
--
ALTER TABLE `keyword_local_places`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_kw_places_keyword_pos` (`seed_keyword_id`,`position`),
  ADD KEY `idx_kw_places_scrape` (`serpapi_scrape_id`);

--
-- Indexes for table `keyword_organic_results`
--
ALTER TABLE `keyword_organic_results`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_kw_organic_keyword_pos` (`seed_keyword_id`,`position`),
  ADD KEY `idx_kw_organic_domain` (`domain`),
  ADD KEY `idx_kw_organic_scrape` (`serpapi_scrape_id`);

--
-- Indexes for table `keyword_performance_daily`
--
ALTER TABLE `keyword_performance_daily`
  ADD PRIMARY KEY (`keyword_id`,`perf_date`),
  ADD KEY `idx_keyword_perf_date` (`perf_date`);

--
-- Indexes for table `keyword_perspectives`
--
ALTER TABLE `keyword_perspectives`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_kw_perspectives_seed_keyword` (`seed_keyword_id`,`source_type`),
  ADD KEY `idx_kw_perspectives_scrape` (`serpapi_scrape_id`);

--
-- Indexes for table `keyword_position_history`
--
ALTER TABLE `keyword_position_history`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_kw_pos_history_keyword_date` (`seed_keyword_id`,`tracked_date`),
  ADD KEY `idx_kw_pos_history_tracked_date` (`tracked_date`),
  ADD KEY `idx_kw_pos_history_scrape` (`serpapi_scrape_id`);

--
-- Indexes for table `keyword_questions`
--
ALTER TABLE `keyword_questions`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_kw_questions_seed_keyword` (`seed_keyword_id`,`source_block`),
  ADD KEY `idx_kw_questions_scrape` (`serpapi_scrape_id`);

--
-- Indexes for table `keyword_refine_filters`
--
ALTER TABLE `keyword_refine_filters`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_kw_filters_keyword_opt` (`seed_keyword_id`,`filter_category`,`option_text`),
  ADD KEY `idx_kw_filters_scrape` (`serpapi_scrape_id`);

--
-- Indexes for table `keyword_related_searches`
--
ALTER TABLE `keyword_related_searches`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_kw_related_keyword_query` (`seed_keyword_id`,`query_text`),
  ADD KEY `idx_kw_related_scrape` (`serpapi_scrape_id`),
  ADD KEY `idx_kw_related_expanded` (`expanded_seed_keyword_id`);

--
-- Indexes for table `meta_ads`
--
ALTER TABLE `meta_ads`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_meta_ads_ad_set_native` (`meta_ad_set_id`,`native_ad_id`),
  ADD KEY `idx_meta_ads_status` (`status`);

--
-- Indexes for table `meta_ad_folders`
--
ALTER TABLE `meta_ad_folders`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_meta_ad_folders_public_id` (`public_id`),
  ADD UNIQUE KEY `uq_meta_ad_folders_name` (`company_id`,`name`),
  ADD KEY `idx_meta_ad_folders_company` (`company_id`);

--
-- Indexes for table `meta_ad_performance_daily`
--
ALTER TABLE `meta_ad_performance_daily`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_meta_ad_perf` (`meta_ad_id`,`perf_date`),
  ADD KEY `idx_meta_ad_perf_date` (`perf_date`);

--
-- Indexes for table `meta_ad_sets`
--
ALTER TABLE `meta_ad_sets`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_meta_ad_sets_campaign_native` (`meta_campaign_id`,`native_ad_set_id`),
  ADD KEY `idx_meta_ad_sets_status` (`status`);

--
-- Indexes for table `meta_ad_set_performance_daily`
--
ALTER TABLE `meta_ad_set_performance_daily`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_meta_adset_perf` (`meta_ad_set_id`,`perf_date`),
  ADD KEY `idx_meta_adset_perf_date` (`perf_date`);

--
-- Indexes for table `meta_campaigns`
--
ALTER TABLE `meta_campaigns`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_meta_campaigns_account_native` (`ad_account_id`,`native_campaign_id`),
  ADD KEY `idx_meta_campaigns_status` (`status`);

--
-- Indexes for table `meta_campaign_performance_daily`
--
ALTER TABLE `meta_campaign_performance_daily`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_meta_camp_perf` (`meta_campaign_id`,`perf_date`),
  ADD KEY `idx_meta_camp_perf_date` (`perf_date`);

--
-- Indexes for table `meta_forecast_history`
--
ALTER TABLE `meta_forecast_history`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_meta_forecast_history_public_id` (`public_id`),
  ADD KEY `idx_meta_forecast_history_company_id` (`company_id`),
  ADD KEY `idx_meta_forecast_history_created_at` (`created_at`);

--
-- Indexes for table `meta_saved_ads`
--
ALTER TABLE `meta_saved_ads`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_meta_saved_ads_public_id` (`public_id`),
  ADD UNIQUE KEY `uq_meta_saved_ads_item` (`company_id`,`library_id`),
  ADD KEY `idx_meta_saved_ads_company` (`company_id`);

--
-- Indexes for table `meta_saved_ad_folders`
--
ALTER TABLE `meta_saved_ad_folders`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_meta_saved_ad_folders_pair` (`saved_ad_id`,`folder_id`),
  ADD KEY `idx_meta_saved_ad_folders_folder` (`folder_id`);

--
-- Indexes for table `offline_conversions`
--
ALTER TABLE `offline_conversions`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_offline_conversions_company_id` (`company_id`),
  ADD KEY `idx_offline_conversions_processed_at` (`processed_at`);

--
-- Indexes for table `openproject_bug_reports`
--
ALTER TABLE `openproject_bug_reports`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_obr_public_id` (`public_id`),
  ADD KEY `idx_obr_status` (`status`),
  ADD KEY `idx_obr_company` (`company_id`);

--
-- Indexes for table `platform_settings`
--
ALTER TABLE `platform_settings`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_platform_settings_key` (`setting_key`),
  ADD KEY `idx_platform_settings_updated_by` (`updated_by`);

--
-- Indexes for table `research_campaigns`
--
ALTER TABLE `research_campaigns`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_research_campaigns_public_id` (`public_id`),
  ADD KEY `idx_research_campaigns_company_id` (`company_id`),
  ADD KEY `idx_research_campaigns_ad_account_id` (`ad_account_id`),
  ADD KEY `idx_research_campaigns_company_domain_id` (`company_domain_id`),
  ADD KEY `idx_research_campaigns_status` (`status`),
  ADD KEY `idx_research_campaigns_created_by` (`created_by`);

--
-- Indexes for table `rule_actions`
--
ALTER TABLE `rule_actions`
  ADD PRIMARY KEY (`id`),
  ADD KEY `fk_rule_actions_rule` (`rule_id`);

--
-- Indexes for table `seed_keywords`
--
ALTER TABLE `seed_keywords`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_seed_keywords_public_id` (`public_id`),
  ADD UNIQUE KEY `unique_seed_keywords_campaign_text` (`research_campaign_id`,`keyword_text`),
  ADD KEY `idx_seed_keywords_scrape_queue` (`scrape_status`,`next_scrape_at`),
  ADD KEY `idx_seed_keywords_parent` (`parent_seed_keyword_id`),
  ADD KEY `idx_seed_keywords_import_batch` (`import_batch_id`),
  ADD KEY `idx_seed_keywords_source` (`source`),
  ADD KEY `idx_seed_keywords_status` (`status`),
  ADD KEY `idx_seed_keywords_forecast_history` (`forecast_history_id`),
  ADD KEY `idx_seed_keywords_staged_keyword` (`staged_keyword_id`),
  ADD KEY `idx_seed_keywords_gads_sync_queue` (`gads_sync_status`,`gads_sync_next_at`),
  ADD KEY `idx_seed_keywords_gads_sync_campaign` (`research_campaign_id`,`gads_sync_status`);

--
-- Indexes for table `serpapi_scrapes`
--
ALTER TABLE `serpapi_scrapes`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_serpapi_scrapes_seed_keyword` (`seed_keyword_id`),
  ADD KEY `idx_serpapi_scrapes_status` (`status`),
  ADD KEY `idx_serpapi_scrapes_scraped_at` (`scraped_at`),
  ADD KEY `idx_serpapi_scrapes_search_id` (`serpapi_search_id`);

--
-- Indexes for table `staff`
--
ALTER TABLE `staff`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_staff_email` (`email`),
  ADD UNIQUE KEY `unique_staff_public_id` (`public_id`);

--
-- Indexes for table `tenants`
--
ALTER TABLE `tenants`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_tenants_public_id` (`public_id`),
  ADD UNIQUE KEY `unique_tenants_slug` (`slug`);

--
-- Indexes for table `tiktok_forecast_history`
--
ALTER TABLE `tiktok_forecast_history`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_tiktok_forecast_history_public_id` (`public_id`),
  ADD KEY `idx_tiktok_forecast_history_company_id` (`company_id`),
  ADD KEY `idx_tiktok_forecast_history_created_at` (`created_at`);

--
-- Indexes for table `url_crawl_logs`
--
ALTER TABLE `url_crawl_logs`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_url_crawl_logs_ad_asset_id` (`ad_asset_id`),
  ADD KEY `idx_url_crawl_logs_ad_asset_id_checked_at` (`ad_asset_id`,`checked_at`);

--
-- Indexes for table `webhook_logs`
--
ALTER TABLE `webhook_logs`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `event_id` (`event_id`),
  ADD KEY `fk_webhook_logs_company` (`company_id`);

--
-- AUTO_INCREMENT for dumped tables
--

--
-- AUTO_INCREMENT for table `ab_tests`
--
ALTER TABLE `ab_tests`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `account_audit_alerts`
--
ALTER TABLE `account_audit_alerts`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `admin_users`
--
ALTER TABLE `admin_users`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `admin_user_company_mappings`
--
ALTER TABLE `admin_user_company_mappings`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `ads`
--
ALTER TABLE `ads`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `ad_accounts`
--
ALTER TABLE `ad_accounts`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `ad_account_invitations`
--
ALTER TABLE `ad_account_invitations`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `ad_audit_alerts`
--
ALTER TABLE `ad_audit_alerts`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `ad_groups`
--
ALTER TABLE `ad_groups`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `ad_group_audit_alerts`
--
ALTER TABLE `ad_group_audit_alerts`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `ad_networks`
--
ALTER TABLE `ad_networks`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `ad_tests`
--
ALTER TABLE `ad_tests`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `api_tokens`
--
ALTER TABLE `api_tokens`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `audit_alerts`
--
ALTER TABLE `audit_alerts`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `audit_logs`
--
ALTER TABLE `audit_logs`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `audit_rules`
--
ALTER TABLE `audit_rules`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `campaigns`
--
ALTER TABLE `campaigns`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `campaign_audit_alerts`
--
ALTER TABLE `campaign_audit_alerts`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `campaign_forecast_drafts`
--
ALTER TABLE `campaign_forecast_drafts`
  MODIFY `id` bigint(20) NOT NULL AUTO_INCREMENT COMMENT 'Unique identifier for the forecast draft.';

--
-- AUTO_INCREMENT for table `clients`
--
ALTER TABLE `clients`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `companies`
--
ALTER TABLE `companies`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `company_domains`
--
ALTER TABLE `company_domains`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `daily_metrics`
--
ALTER TABLE `daily_metrics`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `forecast_cache`
--
ALTER TABLE `forecast_cache`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `forecast_history`
--
ALTER TABLE `forecast_history`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `integration_settings`
--
ALTER TABLE `integration_settings`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `keywords`
--
ALTER TABLE `keywords`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `keyword_ads_results`
--
ALTER TABLE `keyword_ads_results`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `keyword_audit_alerts`
--
ALTER TABLE `keyword_audit_alerts`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `keyword_immersive_products`
--
ALTER TABLE `keyword_immersive_products`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `keyword_local_places`
--
ALTER TABLE `keyword_local_places`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `keyword_organic_results`
--
ALTER TABLE `keyword_organic_results`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `keyword_perspectives`
--
ALTER TABLE `keyword_perspectives`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `keyword_position_history`
--
ALTER TABLE `keyword_position_history`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `keyword_questions`
--
ALTER TABLE `keyword_questions`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `keyword_refine_filters`
--
ALTER TABLE `keyword_refine_filters`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `keyword_related_searches`
--
ALTER TABLE `keyword_related_searches`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `meta_ads`
--
ALTER TABLE `meta_ads`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `meta_ad_folders`
--
ALTER TABLE `meta_ad_folders`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `meta_ad_performance_daily`
--
ALTER TABLE `meta_ad_performance_daily`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `meta_ad_sets`
--
ALTER TABLE `meta_ad_sets`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `meta_ad_set_performance_daily`
--
ALTER TABLE `meta_ad_set_performance_daily`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `meta_campaigns`
--
ALTER TABLE `meta_campaigns`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `meta_campaign_performance_daily`
--
ALTER TABLE `meta_campaign_performance_daily`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `meta_forecast_history`
--
ALTER TABLE `meta_forecast_history`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `meta_saved_ads`
--
ALTER TABLE `meta_saved_ads`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `meta_saved_ad_folders`
--
ALTER TABLE `meta_saved_ad_folders`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `offline_conversions`
--
ALTER TABLE `offline_conversions`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `openproject_bug_reports`
--
ALTER TABLE `openproject_bug_reports`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `platform_settings`
--
ALTER TABLE `platform_settings`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `research_campaigns`
--
ALTER TABLE `research_campaigns`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `rule_actions`
--
ALTER TABLE `rule_actions`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `seed_keywords`
--
ALTER TABLE `seed_keywords`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `serpapi_scrapes`
--
ALTER TABLE `serpapi_scrapes`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `staff`
--
ALTER TABLE `staff`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `tenants`
--
ALTER TABLE `tenants`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `tiktok_forecast_history`
--
ALTER TABLE `tiktok_forecast_history`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `url_crawl_logs`
--
ALTER TABLE `url_crawl_logs`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `webhook_logs`
--
ALTER TABLE `webhook_logs`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- Constraints for dumped tables
--

--
-- Constraints for table `ab_tests`
--
ALTER TABLE `ab_tests`
  ADD CONSTRAINT `fk_ab_tests_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_ab_tests_control_ad` FOREIGN KEY (`control_ad_id`) REFERENCES `ads` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_ab_tests_variant_ad` FOREIGN KEY (`variant_ad_id`) REFERENCES `ads` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `admin_user_company_mappings`
--
ALTER TABLE `admin_user_company_mappings`
  ADD CONSTRAINT `fk_mapping_admin_user` FOREIGN KEY (`admin_user_id`) REFERENCES `admin_users` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_mapping_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `ads`
--
ALTER TABLE `ads`
  ADD CONSTRAINT `fk_ads_ad_group` FOREIGN KEY (`ad_group_id`) REFERENCES `ad_groups` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `ad_accounts`
--
ALTER TABLE `ad_accounts`
  ADD CONSTRAINT `ad_accounts_api_token_fk` FOREIGN KEY (`api_token_id`) REFERENCES `api_tokens` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `ad_accounts_client_fk` FOREIGN KEY (`client_id`) REFERENCES `clients` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `ad_accounts_company_fk` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `ad_accounts_network_fk` FOREIGN KEY (`network_id`) REFERENCES `ad_networks` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `ad_account_invitations`
--
ALTER TABLE `ad_account_invitations`
  ADD CONSTRAINT `ad_account_invitations_company_fk` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `ad_account_invitations_network_fk` FOREIGN KEY (`network_id`) REFERENCES `ad_networks` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `ad_audit_alerts`
--
ALTER TABLE `ad_audit_alerts`
  ADD CONSTRAINT `ad_audit_alerts_ad_fk` FOREIGN KEY (`ad_asset_id`) REFERENCES `ads` (`id`) ON DELETE SET NULL;

--
-- Constraints for table `ad_groups`
--
ALTER TABLE `ad_groups`
  ADD CONSTRAINT `fk_ad_groups_campaign` FOREIGN KEY (`campaign_id`) REFERENCES `campaigns` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `ad_group_performance_daily`
--
ALTER TABLE `ad_group_performance_daily`
  ADD CONSTRAINT `adgroup_perf_ad_group_fk` FOREIGN KEY (`ad_group_id`) REFERENCES `ad_groups` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `ad_performance_daily`
--
ALTER TABLE `ad_performance_daily`
  ADD CONSTRAINT `ad_perf_ad_fk` FOREIGN KEY (`ad_asset_id`) REFERENCES `ads` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `ad_test_variations`
--
ALTER TABLE `ad_test_variations`
  ADD CONSTRAINT `ad_test_variations_ad_fk` FOREIGN KEY (`ad_asset_id`) REFERENCES `ads` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `ad_test_variations_test_fk` FOREIGN KEY (`test_id`) REFERENCES `ad_tests` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `api_tokens`
--
ALTER TABLE `api_tokens`
  ADD CONSTRAINT `api_tokens_client_fk` FOREIGN KEY (`client_id`) REFERENCES `clients` (`id`) ON DELETE SET NULL;

--
-- Constraints for table `audit_logs`
--
ALTER TABLE `audit_logs`
  ADD CONSTRAINT `audit_logs_ad_fk` FOREIGN KEY (`ad_id`) REFERENCES `ads` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `audit_logs_company_fk` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `audit_logs_keyword_fk` FOREIGN KEY (`keyword_id`) REFERENCES `keywords` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `audit_logs_resolved_by_fk` FOREIGN KEY (`resolved_by`) REFERENCES `admin_users` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `audit_logs_rule_fk` FOREIGN KEY (`rule_id`) REFERENCES `audit_rules` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `audit_rules`
--
ALTER TABLE `audit_rules`
  ADD CONSTRAINT `fk_audit_rules_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_audit_rules_created_by` FOREIGN KEY (`created_by`) REFERENCES `admin_users` (`id`) ON DELETE SET NULL;

--
-- Constraints for table `campaigns`
--
ALTER TABLE `campaigns`
  ADD CONSTRAINT `fk_campaigns_ad_account` FOREIGN KEY (`ad_account_id`) REFERENCES `ad_accounts` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `campaign_forecast_drafts`
--
ALTER TABLE `campaign_forecast_drafts`
  ADD CONSTRAINT `fk_forecast_client` FOREIGN KEY (`client_id`) REFERENCES `clients` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_forecast_user` FOREIGN KEY (`created_by`) REFERENCES `admin_users` (`id`) ON DELETE SET NULL;

--
-- Constraints for table `campaign_performance_daily`
--
ALTER TABLE `campaign_performance_daily`
  ADD CONSTRAINT `camp_perf_campaign_fk` FOREIGN KEY (`campaign_id`) REFERENCES `campaigns` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `client_users`
--
ALTER TABLE `client_users`
  ADD CONSTRAINT `client_users_client_fk` FOREIGN KEY (`client_id`) REFERENCES `clients` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `client_users_user_fk` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `companies`
--
ALTER TABLE `companies`
  ADD CONSTRAINT `companies_tenant_fk` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE SET NULL;

--
-- Constraints for table `company_domains`
--
ALTER TABLE `company_domains`
  ADD CONSTRAINT `company_domains_company_fk` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `daily_metrics`
--
ALTER TABLE `daily_metrics`
  ADD CONSTRAINT `fk_daily_metrics_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `forecast_cache`
--
ALTER TABLE `forecast_cache`
  ADD CONSTRAINT `forecast_cache_campaign_fk` FOREIGN KEY (`campaign_id`) REFERENCES `campaigns` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `forecast_cache_company_fk` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `forecast_history`
--
ALTER TABLE `forecast_history`
  ADD CONSTRAINT `forecast_history_company_fk` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `integration_settings`
--
ALTER TABLE `integration_settings`
  ADD CONSTRAINT `fk_integration_settings_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `keywords`
--
ALTER TABLE `keywords`
  ADD CONSTRAINT `fk_keywords_ad_group` FOREIGN KEY (`ad_group_id`) REFERENCES `ad_groups` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `keyword_ads_results`
--
ALTER TABLE `keyword_ads_results`
  ADD CONSTRAINT `kw_ads_scrape_fk` FOREIGN KEY (`serpapi_scrape_id`) REFERENCES `serpapi_scrapes` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `kw_ads_seed_keyword_fk` FOREIGN KEY (`seed_keyword_id`) REFERENCES `seed_keywords` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `keyword_immersive_products`
--
ALTER TABLE `keyword_immersive_products`
  ADD CONSTRAINT `kw_products_scrape_fk` FOREIGN KEY (`serpapi_scrape_id`) REFERENCES `serpapi_scrapes` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `kw_products_seed_keyword_fk` FOREIGN KEY (`seed_keyword_id`) REFERENCES `seed_keywords` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `keyword_local_places`
--
ALTER TABLE `keyword_local_places`
  ADD CONSTRAINT `kw_places_scrape_fk` FOREIGN KEY (`serpapi_scrape_id`) REFERENCES `serpapi_scrapes` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `kw_places_seed_keyword_fk` FOREIGN KEY (`seed_keyword_id`) REFERENCES `seed_keywords` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `keyword_organic_results`
--
ALTER TABLE `keyword_organic_results`
  ADD CONSTRAINT `kw_organic_scrape_fk` FOREIGN KEY (`serpapi_scrape_id`) REFERENCES `serpapi_scrapes` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `kw_organic_seed_keyword_fk` FOREIGN KEY (`seed_keyword_id`) REFERENCES `seed_keywords` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `keyword_performance_daily`
--
ALTER TABLE `keyword_performance_daily`
  ADD CONSTRAINT `keyword_perf_keyword_fk` FOREIGN KEY (`keyword_id`) REFERENCES `keywords` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `keyword_perspectives`
--
ALTER TABLE `keyword_perspectives`
  ADD CONSTRAINT `kw_perspectives_scrape_fk` FOREIGN KEY (`serpapi_scrape_id`) REFERENCES `serpapi_scrapes` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `kw_perspectives_seed_keyword_fk` FOREIGN KEY (`seed_keyword_id`) REFERENCES `seed_keywords` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `keyword_position_history`
--
ALTER TABLE `keyword_position_history`
  ADD CONSTRAINT `kw_pos_history_scrape_fk` FOREIGN KEY (`serpapi_scrape_id`) REFERENCES `serpapi_scrapes` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `kw_pos_history_seed_keyword_fk` FOREIGN KEY (`seed_keyword_id`) REFERENCES `seed_keywords` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `keyword_questions`
--
ALTER TABLE `keyword_questions`
  ADD CONSTRAINT `kw_questions_scrape_fk` FOREIGN KEY (`serpapi_scrape_id`) REFERENCES `serpapi_scrapes` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `kw_questions_seed_keyword_fk` FOREIGN KEY (`seed_keyword_id`) REFERENCES `seed_keywords` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `keyword_refine_filters`
--
ALTER TABLE `keyword_refine_filters`
  ADD CONSTRAINT `kw_filters_scrape_fk` FOREIGN KEY (`serpapi_scrape_id`) REFERENCES `serpapi_scrapes` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `kw_filters_seed_keyword_fk` FOREIGN KEY (`seed_keyword_id`) REFERENCES `seed_keywords` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `keyword_related_searches`
--
ALTER TABLE `keyword_related_searches`
  ADD CONSTRAINT `kw_related_expanded_fk` FOREIGN KEY (`expanded_seed_keyword_id`) REFERENCES `seed_keywords` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `kw_related_scrape_fk` FOREIGN KEY (`serpapi_scrape_id`) REFERENCES `serpapi_scrapes` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `kw_related_seed_keyword_fk` FOREIGN KEY (`seed_keyword_id`) REFERENCES `seed_keywords` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `meta_ads`
--
ALTER TABLE `meta_ads`
  ADD CONSTRAINT `meta_ads_ad_set_fk` FOREIGN KEY (`meta_ad_set_id`) REFERENCES `meta_ad_sets` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `meta_ad_folders`
--
ALTER TABLE `meta_ad_folders`
  ADD CONSTRAINT `meta_ad_folders_company_fk` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `meta_ad_performance_daily`
--
ALTER TABLE `meta_ad_performance_daily`
  ADD CONSTRAINT `meta_ad_perf_ad_fk` FOREIGN KEY (`meta_ad_id`) REFERENCES `meta_ads` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `meta_ad_sets`
--
ALTER TABLE `meta_ad_sets`
  ADD CONSTRAINT `meta_ad_sets_campaign_fk` FOREIGN KEY (`meta_campaign_id`) REFERENCES `meta_campaigns` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `meta_ad_set_performance_daily`
--
ALTER TABLE `meta_ad_set_performance_daily`
  ADD CONSTRAINT `meta_adset_perf_ad_set_fk` FOREIGN KEY (`meta_ad_set_id`) REFERENCES `meta_ad_sets` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `meta_campaigns`
--
ALTER TABLE `meta_campaigns`
  ADD CONSTRAINT `meta_campaigns_account_fk` FOREIGN KEY (`ad_account_id`) REFERENCES `ad_accounts` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `meta_campaign_performance_daily`
--
ALTER TABLE `meta_campaign_performance_daily`
  ADD CONSTRAINT `meta_camp_perf_campaign_fk` FOREIGN KEY (`meta_campaign_id`) REFERENCES `meta_campaigns` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `meta_forecast_history`
--
ALTER TABLE `meta_forecast_history`
  ADD CONSTRAINT `meta_forecast_history_company_fk` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `meta_saved_ads`
--
ALTER TABLE `meta_saved_ads`
  ADD CONSTRAINT `meta_saved_ads_company_fk` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `meta_saved_ad_folders`
--
ALTER TABLE `meta_saved_ad_folders`
  ADD CONSTRAINT `meta_saved_ad_folders_ad_fk` FOREIGN KEY (`saved_ad_id`) REFERENCES `meta_saved_ads` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `meta_saved_ad_folders_folder_fk` FOREIGN KEY (`folder_id`) REFERENCES `meta_ad_folders` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `offline_conversions`
--
ALTER TABLE `offline_conversions`
  ADD CONSTRAINT `offline_conversions_company_fk` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `platform_settings`
--
ALTER TABLE `platform_settings`
  ADD CONSTRAINT `platform_settings_updated_by_fk` FOREIGN KEY (`updated_by`) REFERENCES `admin_users` (`id`) ON DELETE SET NULL;

--
-- Constraints for table `research_campaigns`
--
ALTER TABLE `research_campaigns`
  ADD CONSTRAINT `research_campaigns_ad_account_fk` FOREIGN KEY (`ad_account_id`) REFERENCES `ad_accounts` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `research_campaigns_company_domain_fk` FOREIGN KEY (`company_domain_id`) REFERENCES `company_domains` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `research_campaigns_company_fk` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `research_campaigns_created_by_fk` FOREIGN KEY (`created_by`) REFERENCES `admin_users` (`id`) ON DELETE SET NULL;

--
-- Constraints for table `rule_actions`
--
ALTER TABLE `rule_actions`
  ADD CONSTRAINT `fk_rule_actions_rule` FOREIGN KEY (`rule_id`) REFERENCES `audit_rules` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `seed_keywords`
--
ALTER TABLE `seed_keywords`
  ADD CONSTRAINT `seed_keywords_forecast_history_fk` FOREIGN KEY (`forecast_history_id`) REFERENCES `forecast_history` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `seed_keywords_parent_fk` FOREIGN KEY (`parent_seed_keyword_id`) REFERENCES `seed_keywords` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `seed_keywords_research_campaign_fk` FOREIGN KEY (`research_campaign_id`) REFERENCES `research_campaigns` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `seed_keywords_staged_keyword_fk` FOREIGN KEY (`staged_keyword_id`) REFERENCES `keywords` (`id`) ON DELETE SET NULL;

--
-- Constraints for table `serpapi_scrapes`
--
ALTER TABLE `serpapi_scrapes`
  ADD CONSTRAINT `serpapi_scrapes_seed_keyword_fk` FOREIGN KEY (`seed_keyword_id`) REFERENCES `seed_keywords` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `tiktok_forecast_history`
--
ALTER TABLE `tiktok_forecast_history`
  ADD CONSTRAINT `tiktok_forecast_history_company_fk` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `url_crawl_logs`
--
ALTER TABLE `url_crawl_logs`
  ADD CONSTRAINT `url_crawl_logs_ad_fk` FOREIGN KEY (`ad_asset_id`) REFERENCES `ads` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `webhook_logs`
--
ALTER TABLE `webhook_logs`
  ADD CONSTRAINT `fk_webhook_logs_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE;
--
-- Database: `crm`
--
CREATE DATABASE IF NOT EXISTS `crm` DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_uca1400_ai_ci;
USE `crm`;

-- --------------------------------------------------------

--
-- Table structure for table `accounts`
--

CREATE TABLE `accounts` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `company_id` int(11) DEFAULT NULL,
  `owner_id` char(36) DEFAULT NULL,
  `company_name` varchar(255) NOT NULL,
  `domain` varchar(255) DEFAULT NULL,
  `custom_data` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`custom_data`)),
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `activities`
--

CREATE TABLE `activities` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `entity_type` varchar(50) NOT NULL,
  `entity_id` bigint(20) UNSIGNED NOT NULL,
  `user_id` int(11) DEFAULT NULL,
  `activity_type` varchar(30) NOT NULL,
  `is_pinned` tinyint(1) DEFAULT 0,
  `payload` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`payload`)),
  `created_at` timestamp NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `admin_users`
--

CREATE TABLE `admin_users` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) DEFAULT NULL,
  `name` varchar(255) NOT NULL,
  `email` varchar(255) NOT NULL,
  `saml_id` varchar(255) DEFAULT NULL,
  `password_hash` varchar(255) NOT NULL,
  `set_password_token` varchar(255) DEFAULT NULL,
  `role_id` int(11) DEFAULT NULL,
  `territory_id` int(11) DEFAULT NULL,
  `is_active` tinyint(1) DEFAULT 1,
  `last_login_at` timestamp NULL DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `admin_user_company_mappings`
--

CREATE TABLE `admin_user_company_mappings` (
  `id` int(11) NOT NULL,
  `admin_user_id` int(11) NOT NULL,
  `company_id` int(11) NOT NULL,
  `is_default` tinyint(1) NOT NULL DEFAULT 0,
  `workspace_role` varchar(100) DEFAULT NULL,
  `assigned_at` timestamp NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `admin_user_tenant_mappings`
--

CREATE TABLE `admin_user_tenant_mappings` (
  `id` int(11) NOT NULL,
  `admin_user_id` int(11) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `workspace_role` varchar(100) DEFAULT NULL,
  `assigned_at` timestamp NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `ads`
--

CREATE TABLE `ads` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `company_id` int(11) DEFAULT NULL,
  `ad_id` varchar(255) NOT NULL,
  `ad_name` varchar(255) NOT NULL,
  `description` text DEFAULT NULL,
  `campaign_id` varchar(255) DEFAULT NULL,
  `platform` varchar(100) DEFAULT NULL,
  `is_active` tinyint(1) DEFAULT 1,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `ad_sets`
--

CREATE TABLE `ad_sets` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `company_id` int(11) DEFAULT NULL,
  `adset_id` varchar(255) NOT NULL,
  `adset_name` varchar(255) NOT NULL,
  `description` text DEFAULT NULL,
  `campaign_id` varchar(255) DEFAULT NULL,
  `platform` varchar(100) DEFAULT NULL,
  `is_active` tinyint(1) DEFAULT 1,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `aihub_request_logs`
--

CREATE TABLE `aihub_request_logs` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(10) UNSIGNED DEFAULT NULL,
  `event` varchar(32) NOT NULL COMMENT 'staff_stream | widget_session | widget_rate_limited',
  `outcome` varchar(16) NOT NULL COMMENT 'ok | error | denied',
  `http_status` smallint(5) UNSIGNED DEFAULT NULL COMMENT 'Upstream status (0 = curl/network failure)',
  `error` varchar(255) DEFAULT NULL COMMENT 'Reason code or curl error',
  `detail` text DEFAULT NULL COMMENT 'Opaque upstream error body, capped at 2000 chars — staff-only',
  `actor` varchar(128) DEFAULT NULL COMMENT 'admin user public_id (staff) or visitor:uuid (widget)',
  `ip` varchar(45) DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `aihub_session_rate_limits`
--

CREATE TABLE `aihub_session_rate_limits` (
  `id` int(10) UNSIGNED NOT NULL,
  `tenant_id` int(10) UNSIGNED NOT NULL,
  `ip` varbinary(16) NOT NULL COMMENT 'inet_pton() packed IPv4/IPv6',
  `window_start` datetime NOT NULL COMMENT 'Truncated to the minute (YYYY-MM-DD HH:ii:00)',
  `count` int(10) UNSIGNED NOT NULL DEFAULT 0
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `api_keys`
--

CREATE TABLE `api_keys` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `key_hash` varchar(255) NOT NULL,
  `scopes` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`scopes`)),
  `expires_at` timestamp NULL DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `audit_logs`
--

CREATE TABLE `audit_logs` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) DEFAULT NULL,
  `user_id` int(11) DEFAULT NULL,
  `action` varchar(20) NOT NULL,
  `table_affected` varchar(100) NOT NULL,
  `record_public_id` char(36) DEFAULT NULL,
  `old_value` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`old_value`)),
  `new_value` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`new_value`)),
  `created_at` timestamp NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `automations`
--

CREATE TABLE `automations` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `name` varchar(255) NOT NULL,
  `is_active` tinyint(1) DEFAULT 1,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `automation_rules`
--

CREATE TABLE `automation_rules` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `automation_id` int(11) NOT NULL,
  `trigger_event` varchar(255) NOT NULL,
  `conditions` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`conditions`)),
  `actions` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`actions`)),
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `call_metadata`
--

CREATE TABLE `call_metadata` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `company_id` int(11) DEFAULT NULL,
  `contact_id` int(11) DEFAULT NULL,
  `lead_id` int(11) DEFAULT NULL,
  `duration_sec` int(11) DEFAULT 0,
  `disposition` varchar(50) DEFAULT NULL,
  `direction` varchar(20) DEFAULT NULL,
  `s3_recording_url` varchar(512) DEFAULT NULL,
  `call_timestamp` timestamp NULL DEFAULT NULL,
  `custom_data` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`custom_data`)),
  `created_at` timestamp NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `campaigns`
--

CREATE TABLE `campaigns` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `company_id` int(11) DEFAULT NULL,
  `campaign_id` varchar(255) NOT NULL,
  `campaign_name` varchar(255) NOT NULL,
  `description` text DEFAULT NULL,
  `platform` varchar(100) DEFAULT NULL,
  `is_active` tinyint(1) DEFAULT 1,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `chat_messages`
--

CREATE TABLE `chat_messages` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `public_id` char(36) NOT NULL,
  `session_id` int(11) NOT NULL,
  `sender_type` enum('customer','agent','system','bot') NOT NULL,
  `platform` enum('line','meta') NOT NULL,
  `payload` longtext NOT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `is_unsent` tinyint(1) NOT NULL DEFAULT 0,
  `unsent_at` timestamp NULL DEFAULT NULL,
  `delivery_status` enum('queued','sent','failed','cancelled') NOT NULL DEFAULT 'sent'
) ;

-- --------------------------------------------------------

--
-- Table structure for table `chat_sessions`
--

CREATE TABLE `chat_sessions` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `channel_id` varchar(255) NOT NULL,
  `contact_id` int(11) DEFAULT NULL,
  `assigned_user_id` int(11) DEFAULT NULL,
  `status` enum('unassigned','active','resolved') NOT NULL DEFAULT 'unassigned',
  `chat_type` enum('direct','group','room') NOT NULL DEFAULT 'direct',
  `customer_name` varchar(255) DEFAULT NULL,
  `custom_customer_name` varchar(255) DEFAULT NULL,
  `customer_avatar_url` varchar(512) DEFAULT NULL,
  `customer_social_id` varchar(255) DEFAULT NULL,
  `last_message_preview` varchar(500) DEFAULT NULL,
  `last_message_at` timestamp NULL DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `ai_assist_enabled` tinyint(1) NOT NULL DEFAULT 1,
  `ai_conversation_id` varchar(128) DEFAULT NULL,
  `ai_conversation_updated_at` datetime DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `companies`
--

CREATE TABLE `companies` (
  `id` int(11) NOT NULL,
  `public_id` char(36) DEFAULT NULL,
  `name` varchar(255) NOT NULL,
  `address_line1` varchar(255) DEFAULT NULL,
  `address_line2` varchar(255) DEFAULT NULL,
  `city` varchar(100) DEFAULT NULL,
  `state` varchar(100) DEFAULT NULL,
  `zip_code` varchar(20) DEFAULT NULL,
  `country` varchar(100) DEFAULT NULL,
  `tax_id` varchar(100) DEFAULT NULL,
  `phone` varchar(50) DEFAULT NULL,
  `phone_country_code` varchar(8) DEFAULT NULL,
  `email` varchar(255) DEFAULT NULL,
  `website` varchar(255) DEFAULT NULL,
  `bank_name` varchar(255) DEFAULT NULL,
  `bank_account_name` varchar(255) DEFAULT NULL,
  `bank_account_number` varchar(100) DEFAULT NULL,
  `bank_swift_code` varchar(50) DEFAULT NULL,
  `authorized_name` varchar(255) DEFAULT NULL,
  `authorized_title` varchar(255) DEFAULT NULL,
  `logo_path` varchar(500) DEFAULT NULL,
  `status` varchar(50) DEFAULT 'active',
  `created_at` timestamp NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `company_attribute_values`
--

CREATE TABLE `company_attribute_values` (
  `id` int(11) NOT NULL,
  `company_id` int(11) NOT NULL,
  `attribute_id` int(11) NOT NULL,
  `value` text DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `contacts`
--

CREATE TABLE `contacts` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `company_id` int(11) DEFAULT NULL,
  `owner_id` char(36) DEFAULT NULL,
  `account_id` int(11) DEFAULT NULL,
  `first_name` varchar(255) NOT NULL,
  `last_name` varchar(255) DEFAULT NULL,
  `email` varchar(255) DEFAULT NULL,
  `source` varchar(100) DEFAULT NULL,
  `role` enum('owner','end_user','billing_contact','technical_contact','other') NOT NULL DEFAULT 'other',
  `category_id` int(11) DEFAULT NULL,
  `campaign_id` char(36) DEFAULT NULL,
  `ad_id` char(36) DEFAULT NULL,
  `ad_set_id` char(36) DEFAULT NULL,
  `phone_country_code` varchar(8) DEFAULT NULL,
  `province` varchar(100) DEFAULT NULL,
  `country` varchar(100) DEFAULT NULL,
  `phone` varchar(50) DEFAULT NULL,
  `custom_data` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`custom_data`)),
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `contact_categories`
--

CREATE TABLE `contact_categories` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `name` varchar(100) NOT NULL,
  `color` char(7) NOT NULL DEFAULT '#6B7280',
  `description` varchar(255) DEFAULT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `sort_order` int(11) NOT NULL DEFAULT 0,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `contact_tags`
--

CREATE TABLE `contact_tags` (
  `id` int(11) NOT NULL,
  `tag_id` int(11) NOT NULL,
  `contact_id` int(11) NOT NULL,
  `assigned_by` int(11) DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `custom_attributes`
--

CREATE TABLE `custom_attributes` (
  `id` int(11) NOT NULL,
  `company_id` int(11) DEFAULT NULL,
  `name` varchar(255) NOT NULL,
  `attribute_entity` varchar(50) NOT NULL DEFAULT 'company',
  `field_type` varchar(50) NOT NULL DEFAULT 'text',
  `dropdown_choices` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`dropdown_choices`)),
  `is_required` tinyint(1) DEFAULT 0,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `custom_field_schemas`
--

CREATE TABLE `custom_field_schemas` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `module` enum('lead','contact','product','quotation','call_metadata') NOT NULL,
  `field_key` varchar(100) NOT NULL,
  `field_label` varchar(255) NOT NULL,
  `category` varchar(100) DEFAULT NULL,
  `description` text DEFAULT NULL,
  `input_type` enum('text','number','date','select','boolean','textarea') NOT NULL DEFAULT 'text',
  `is_required` tinyint(1) DEFAULT 0,
  `dropdown_choices` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`dropdown_choices`)),
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `custom_objects`
--

CREATE TABLE `custom_objects` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `name` varchar(255) NOT NULL,
  `schema_definition` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`schema_definition`)),
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `custom_object_records`
--

CREATE TABLE `custom_object_records` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `object_id` int(11) NOT NULL,
  `data` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`data`)),
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `dashboard_daily_summary`
--

CREATE TABLE `dashboard_daily_summary` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `company_id` int(11) DEFAULT NULL,
  `summary_date` date NOT NULL,
  `metric_type` varchar(50) NOT NULL,
  `metric_key` varchar(100) NOT NULL,
  `metric_subtype` varchar(50) DEFAULT NULL,
  `count` int(11) NOT NULL DEFAULT 0,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `dashboard_widgets`
--

CREATE TABLE `dashboard_widgets` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `report_id` int(11) DEFAULT NULL,
  `chart_type` varchar(50) NOT NULL DEFAULT 'bar',
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `encryption_keys`
--

CREATE TABLE `encryption_keys` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `key_hash` varchar(255) NOT NULL,
  `is_active` tinyint(1) DEFAULT 1,
  `rotated_at` timestamp NULL DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `error_logs`
--

CREATE TABLE `error_logs` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(10) UNSIGNED DEFAULT NULL,
  `level` varchar(20) NOT NULL DEFAULT 'error',
  `message` text NOT NULL,
  `exception_class` varchar(255) DEFAULT NULL,
  `file` varchar(512) DEFAULT NULL,
  `line` int(10) UNSIGNED DEFAULT NULL,
  `stack_trace` mediumtext DEFAULT NULL,
  `context` mediumtext DEFAULT NULL,
  `http_method` varchar(10) DEFAULT NULL,
  `request_uri` varchar(2048) DEFAULT NULL,
  `ip_address` varchar(45) DEFAULT NULL,
  `user_agent` varchar(512) DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `execution_logs`
--

CREATE TABLE `execution_logs` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `automation_id` int(11) NOT NULL,
  `rule_id` int(11) DEFAULT NULL,
  `status` enum('pending','success','failed') NOT NULL DEFAULT 'pending',
  `error_trace` text DEFAULT NULL,
  `executed_at` timestamp NULL DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `export_jobs`
--

CREATE TABLE `export_jobs` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `report_id` int(11) DEFAULT NULL,
  `user_id` int(11) DEFAULT NULL,
  `format` varchar(20) NOT NULL DEFAULT 'csv',
  `status` varchar(20) NOT NULL DEFAULT 'pending',
  `s3_url` varchar(512) DEFAULT NULL,
  `error` text DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `completed_at` timestamp NULL DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `export_schedules`
--

CREATE TABLE `export_schedules` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `report_id` int(11) NOT NULL,
  `cron_expression` varchar(100) NOT NULL,
  `format` varchar(20) NOT NULL DEFAULT 'pdf',
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `facebook_comments`
--

CREATE TABLE `facebook_comments` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `post_id` int(11) NOT NULL,
  `parent_comment_id` int(11) DEFAULT NULL,
  `comment_id` varchar(255) NOT NULL,
  `from_id` varchar(255) NOT NULL,
  `from_name` varchar(255) DEFAULT NULL,
  `from_avatar_url` text DEFAULT NULL,
  `message` text DEFAULT NULL,
  `like_count` int(11) NOT NULL DEFAULT 0,
  `reply_count` int(11) NOT NULL DEFAULT 0,
  `is_hidden` tinyint(1) NOT NULL DEFAULT 0,
  `is_replied` tinyint(1) NOT NULL DEFAULT 0,
  `can_reply_privately` tinyint(1) NOT NULL DEFAULT 0,
  `permalink_url` text DEFAULT NULL,
  `created_time` timestamp NULL DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `facebook_posts`
--

CREATE TABLE `facebook_posts` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `page_id` varchar(255) NOT NULL,
  `post_id` varchar(255) NOT NULL,
  `permalink_url` text DEFAULT NULL,
  `message` text DEFAULT NULL,
  `story` text DEFAULT NULL,
  `picture_url` text DEFAULT NULL,
  `created_time` timestamp NULL DEFAULT NULL,
  `updated_time` timestamp NULL DEFAULT NULL,
  `comment_count` int(11) NOT NULL DEFAULT 0,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `facebook_webhook_logs`
--

CREATE TABLE `facebook_webhook_logs` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(10) UNSIGNED DEFAULT NULL,
  `event_type` varchar(20) NOT NULL,
  `status` varchar(20) NOT NULL,
  `leadgen_id` varchar(64) DEFAULT NULL,
  `page_id` varchar(64) DEFAULT NULL,
  `form_id` varchar(64) DEFAULT NULL,
  `ad_id` varchar(64) DEFAULT NULL,
  `campaign_id` varchar(64) DEFAULT NULL,
  `http_status` smallint(5) UNSIGNED DEFAULT NULL,
  `detail` text DEFAULT NULL,
  `payload` mediumtext DEFAULT NULL,
  `request_headers` mediumtext DEFAULT NULL,
  `worker_request_url` text DEFAULT NULL,
  `worker_response_status` smallint(5) UNSIGNED DEFAULT NULL,
  `worker_response_body` mediumtext DEFAULT NULL,
  `worker_resolution_log` text DEFAULT NULL,
  `received_at` datetime NOT NULL,
  `facebook_created_time` datetime DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `field_security_matrices`
--

CREATE TABLE `field_security_matrices` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `role_id` int(11) NOT NULL,
  `restricted_fields` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL CHECK (json_valid(`restricted_fields`)),
  `created_at` timestamp NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `google_ads_deliveries`
--

CREATE TABLE `google_ads_deliveries` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `lead_id` int(11) NOT NULL,
  `lead_public_id` char(36) NOT NULL,
  `identifier_type` enum('gclid','user_identifiers') NOT NULL,
  `gclid` varchar(255) DEFAULT NULL,
  `user_identifiers` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`user_identifiers`)),
  `previous_funnel` varchar(50) DEFAULT NULL,
  `funnel` varchar(50) NOT NULL,
  `conversion_action` varchar(191) NOT NULL,
  `event_id` varchar(191) NOT NULL,
  `conversion_value` decimal(12,2) DEFAULT NULL,
  `currency_code` char(3) NOT NULL DEFAULT 'THB',
  `event_time` bigint(20) UNSIGNED NOT NULL,
  `status` enum('queued','processing','submitted','failed','skipped') NOT NULL DEFAULT 'queued',
  `attempts` int(10) UNSIGNED NOT NULL DEFAULT 0,
  `request_payload` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`request_payload`)),
  `response_status` int(11) DEFAULT NULL,
  `response_body` mediumtext DEFAULT NULL,
  `error_message` text DEFAULT NULL,
  `queued_at` datetime NOT NULL,
  `last_attempt_at` datetime DEFAULT NULL,
  `submitted_at` datetime DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `google_webhook_logs`
--

CREATE TABLE `google_webhook_logs` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(10) UNSIGNED DEFAULT NULL,
  `event_type` varchar(20) NOT NULL,
  `status` varchar(20) NOT NULL,
  `google_lead_id` varchar(100) DEFAULT NULL,
  `customer_id` varchar(32) DEFAULT NULL,
  `campaign_id` varchar(64) DEFAULT NULL,
  `adgroup_id` varchar(64) DEFAULT NULL,
  `creative_id` varchar(64) DEFAULT NULL,
  `form_id` varchar(64) DEFAULT NULL,
  `gclid` varchar(255) DEFAULT NULL,
  `http_status` smallint(5) UNSIGNED DEFAULT NULL,
  `detail` text DEFAULT NULL,
  `payload` mediumtext DEFAULT NULL,
  `request_headers` mediumtext DEFAULT NULL,
  `worker_payload` mediumtext DEFAULT NULL,
  `worker_request_url` text DEFAULT NULL,
  `worker_response_status` smallint(5) UNSIGNED DEFAULT NULL,
  `worker_response_body` mediumtext DEFAULT NULL,
  `worker_resolution_log` text DEFAULT NULL,
  `received_at` datetime NOT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `hubspot_field_mappings`
--

CREATE TABLE `hubspot_field_mappings` (
  `id` int(10) UNSIGNED NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `hubspot_field_name` varchar(100) NOT NULL,
  `crm_field` varchar(100) NOT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `sort_order` int(11) NOT NULL DEFAULT 0,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `hubspot_webhook_logs`
--

CREATE TABLE `hubspot_webhook_logs` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) DEFAULT NULL,
  `event_type` varchar(30) NOT NULL,
  `status` varchar(20) NOT NULL,
  `hubspot_event_id` varchar(64) DEFAULT NULL,
  `subscription_id` varchar(64) DEFAULT NULL,
  `subscription_type` varchar(64) DEFAULT NULL,
  `portal_id` varchar(64) DEFAULT NULL,
  `object_id` varchar(64) DEFAULT NULL,
  `form_id` varchar(64) DEFAULT NULL,
  `http_status` smallint(5) UNSIGNED DEFAULT NULL,
  `detail` text DEFAULT NULL,
  `payload` mediumtext DEFAULT NULL,
  `request_headers` mediumtext DEFAULT NULL,
  `worker_request_url` varchar(512) DEFAULT NULL,
  `worker_response_status` smallint(5) UNSIGNED DEFAULT NULL,
  `worker_response_body` mediumtext DEFAULT NULL,
  `received_at` datetime NOT NULL,
  `hubspot_occurred_at` datetime DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `integration_settings`
--

CREATE TABLE `integration_settings` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `provider` varchar(100) NOT NULL,
  `company_id` int(11) DEFAULT NULL,
  `verify_token` varchar(255) DEFAULT NULL,
  `app_secret` varchar(255) DEFAULT NULL,
  `app_id` varchar(100) DEFAULT NULL,
  `webhook_confirmed` tinyint(1) NOT NULL DEFAULT 0,
  `default_lead_source_key` varchar(100) DEFAULT NULL,
  `channel_secret` varchar(512) DEFAULT NULL,
  `channel_access_token` varchar(1024) DEFAULT NULL,
  `page_id` varchar(255) DEFAULT NULL,
  `description` varchar(255) DEFAULT NULL,
  `visible_roles` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`visible_roles`)),
  `config` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`config`)),
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `leads`
--

CREATE TABLE `leads` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `company_id` int(11) DEFAULT NULL,
  `owner_id` char(36) DEFAULT NULL,
  `funnel` enum('new','contacted','qualified','quotation_sent','converted','lost','unavailable') DEFAULT 'new',
  `funnel_reason` varchar(100) DEFAULT NULL,
  `funnel_reason_text` text DEFAULT NULL,
  `converted_at` datetime DEFAULT NULL,
  `call_counter` int(11) NOT NULL DEFAULT 0,
  `no_pickup_counter` int(11) NOT NULL DEFAULT 0,
  `is_rescheduled` tinyint(1) NOT NULL DEFAULT 0,
  `rescheduled_at` datetime DEFAULT NULL,
  `reschedule_reason` varchar(255) DEFAULT NULL,
  `source` varchar(100) DEFAULT NULL,
  `campaign_id` char(36) DEFAULT NULL,
  `ad_id` char(36) DEFAULT NULL,
  `ad_set_id` char(36) DEFAULT NULL,
  `form_id` varchar(64) DEFAULT NULL,
  `potential_score` int(11) DEFAULT 0,
  `potential_criteria` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`potential_criteria`)),
  `leadgen_id` varchar(100) GENERATED ALWAYS AS (json_unquote(json_extract(`custom_data`,'$.leadgen_id'))) STORED,
  `google_lead_id` varchar(100) GENERATED ALWAYS AS (json_unquote(json_extract(`custom_data`,'$.google_lead_id'))) STORED,
  `hubspot_submission_id` varchar(100) DEFAULT NULL,
  `contact_id` int(11) DEFAULT NULL,
  `first_name` varchar(255) DEFAULT NULL,
  `last_name` varchar(255) DEFAULT NULL,
  `email` varchar(255) DEFAULT NULL,
  `phone_country_code` varchar(8) DEFAULT NULL,
  `phone` varchar(50) DEFAULT NULL,
  `province` varchar(100) DEFAULT NULL,
  `country` varchar(100) DEFAULT NULL,
  `company` varchar(255) DEFAULT NULL,
  `custom_data` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`custom_data`)),
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `lead_potential_criteria`
--

CREATE TABLE `lead_potential_criteria` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `criterion_key` varchar(100) NOT NULL,
  `criterion_label` varchar(255) NOT NULL,
  `description` text DEFAULT NULL,
  `score` int(11) NOT NULL DEFAULT 0,
  `is_active` tinyint(1) DEFAULT 1,
  `sort_order` int(11) DEFAULT 0,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `lead_products`
--

CREATE TABLE `lead_products` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `lead_id` int(11) NOT NULL,
  `product_category_id` int(11) DEFAULT NULL,
  `product_id` int(11) DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `lead_reasons`
--

CREATE TABLE `lead_reasons` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `reason_type` enum('qualified','lost') NOT NULL,
  `reason_key` varchar(100) NOT NULL,
  `reason_label` varchar(255) NOT NULL,
  `description` text DEFAULT NULL,
  `is_active` tinyint(1) DEFAULT 1,
  `sort_order` int(11) DEFAULT 0,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `lead_reason_settings`
--

CREATE TABLE `lead_reason_settings` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `allow_other` tinyint(1) DEFAULT 0,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `lead_sources`
--

CREATE TABLE `lead_sources` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `source_key` varchar(100) NOT NULL,
  `source_label` varchar(255) NOT NULL,
  `description` text DEFAULT NULL,
  `is_active` tinyint(1) DEFAULT 1,
  `sort_order` int(11) DEFAULT 0,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `liff_attribution_rate_limits`
--

CREATE TABLE `liff_attribution_rate_limits` (
  `id` int(10) UNSIGNED NOT NULL,
  `tenant_id` int(10) UNSIGNED NOT NULL,
  `ip` varbinary(16) NOT NULL COMMENT 'inet_pton() packed IPv4/IPv6',
  `window_start` datetime NOT NULL COMMENT 'Truncated to the minute (YYYY-MM-DD HH:ii:00)',
  `count` int(10) UNSIGNED NOT NULL DEFAULT 0
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `line_ad_attributions`
--

CREATE TABLE `line_ad_attributions` (
  `id` bigint(20) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `integration_setting_id` int(11) NOT NULL DEFAULT 0,
  `link_id` bigint(20) DEFAULT NULL,
  `contact_id` bigint(20) DEFAULT NULL,
  `line_user_id` varchar(64) NOT NULL,
  `gclid` varchar(255) NOT NULL DEFAULT '',
  `fbclid` varchar(255) DEFAULT NULL,
  `utm_source` varchar(100) DEFAULT NULL,
  `utm_medium` varchar(100) DEFAULT NULL,
  `utm_campaign` varchar(255) DEFAULT NULL,
  `utm_adgroup` varchar(255) DEFAULT NULL,
  `utm_creative` varchar(255) DEFAULT NULL,
  `utm_term` varchar(255) DEFAULT NULL,
  `raw_query` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`raw_query`)),
  `friend_flag_at_click` tinyint(1) NOT NULL DEFAULT 0,
  `status` enum('clicked','followed','converted') NOT NULL DEFAULT 'clicked',
  `clicked_at` datetime(3) NOT NULL,
  `followed_at` datetime(3) DEFAULT NULL,
  `converted_at` datetime(3) DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `line_ad_links`
--

CREATE TABLE `line_ad_links` (
  `id` bigint(20) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `integration_setting_id` int(11) NOT NULL,
  `name` varchar(150) NOT NULL,
  `utm_source` varchar(100) DEFAULT NULL,
  `utm_medium` varchar(100) DEFAULT NULL,
  `utm_campaign` varchar(255) DEFAULT NULL,
  `utm_adgroup` varchar(255) DEFAULT NULL,
  `utm_creative` varchar(255) DEFAULT NULL,
  `utm_term` varchar(255) DEFAULT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `created_by` int(11) DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `line_sync_jobs`
--

CREATE TABLE `line_sync_jobs` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `integration_setting_id` int(11) NOT NULL COMMENT 'The LINE OA (integration_settings.id) being synced',
  `requested_by` int(11) DEFAULT NULL COMMENT 'admin_users.id of whoever clicked Sync',
  `status` enum('queued','processing','done','partial','failed','cancelled') NOT NULL DEFAULT 'queued',
  `stats` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL COMMENT 'Incremental progress counters + cursors (see header comment)' CHECK (json_valid(`stats`)),
  `error_message` text DEFAULT NULL,
  `attempts` int(10) UNSIGNED NOT NULL DEFAULT 0,
  `queued_at` datetime NOT NULL,
  `started_at` datetime DEFAULT NULL,
  `finished_at` datetime DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `marketing_attributions`
--

CREATE TABLE `marketing_attributions` (
  `id` bigint(20) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) DEFAULT NULL,
  `lead_id` bigint(20) DEFAULT NULL,
  `contact_id` bigint(20) DEFAULT NULL,
  `gclid` varchar(255) DEFAULT NULL,
  `fbclid` varchar(255) DEFAULT NULL,
  `utm_source` varchar(100) DEFAULT NULL,
  `utm_medium` varchar(100) DEFAULT NULL,
  `utm_campaign` varchar(255) DEFAULT NULL,
  `status` enum('pending','converted','submitted','failed') NOT NULL DEFAULT 'pending',
  `converted_at` timestamp NULL DEFAULT NULL,
  `submitted_at` timestamp NULL DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `meta_capi_deliveries`
--

CREATE TABLE `meta_capi_deliveries` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `lead_id` int(11) NOT NULL,
  `lead_public_id` char(36) NOT NULL,
  `leadgen_id` varchar(64) DEFAULT NULL,
  `fbc` varchar(512) DEFAULT NULL,
  `previous_funnel` varchar(50) DEFAULT NULL,
  `funnel` varchar(50) NOT NULL,
  `event_name` varchar(100) NOT NULL,
  `event_id` varchar(191) NOT NULL,
  `event_time` bigint(20) UNSIGNED NOT NULL,
  `status` enum('queued','processing','submitted','failed','skipped') NOT NULL DEFAULT 'queued',
  `attempts` int(10) UNSIGNED NOT NULL DEFAULT 0,
  `request_payload` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`request_payload`)),
  `response_status` int(11) DEFAULT NULL,
  `response_body` mediumtext DEFAULT NULL,
  `error_message` text DEFAULT NULL,
  `queued_at` datetime NOT NULL,
  `last_attempt_at` datetime DEFAULT NULL,
  `submitted_at` datetime DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `notifications`
--

CREATE TABLE `notifications` (
  `id` int(10) UNSIGNED NOT NULL,
  `public_id` varchar(36) NOT NULL,
  `tenant_id` int(10) UNSIGNED NOT NULL,
  `user_id` int(10) UNSIGNED DEFAULT NULL,
  `title` varchar(255) NOT NULL,
  `message` text NOT NULL,
  `channel` varchar(50) NOT NULL DEFAULT 'internal',
  `source` varchar(100) NOT NULL DEFAULT 'automation',
  `is_read` tinyint(1) NOT NULL DEFAULT 0,
  `is_dismissed` tinyint(1) NOT NULL DEFAULT 0,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `scheduled_at` datetime DEFAULT NULL,
  `read_at` datetime DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `oauth_tokens`
--

CREATE TABLE `oauth_tokens` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `provider` varchar(100) NOT NULL,
  `page_id` varchar(100) DEFAULT NULL,
  `token_type` enum('page','permanent') NOT NULL DEFAULT 'page',
  `token_scope` varchar(20) DEFAULT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `access_token` text NOT NULL,
  `refresh_token` text DEFAULT NULL,
  `expires_at` timestamp NULL DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `openproject_bug_reports`
--

CREATE TABLE `openproject_bug_reports` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `reporter_user_id` int(11) DEFAULT NULL,
  `reporter_name` varchar(255) DEFAULT NULL,
  `reporter_email` varchar(255) DEFAULT NULL,
  `title` varchar(500) NOT NULL,
  `description` mediumtext NOT NULL,
  `attachments` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL COMMENT 'Staged file metadata: [{filename,mime,path,size}]' CHECK (json_valid(`attachments`)),
  `status` enum('queued','processing','submitted','failed','skipped') NOT NULL DEFAULT 'queued',
  `work_package_id` int(11) DEFAULT NULL COMMENT 'OpenProject work package id once created',
  `attempts` int(10) UNSIGNED NOT NULL DEFAULT 0,
  `request_payload` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`request_payload`)),
  `response_status` int(11) DEFAULT NULL,
  `response_body` mediumtext DEFAULT NULL,
  `error_message` text DEFAULT NULL,
  `queued_at` datetime NOT NULL,
  `last_attempt_at` datetime DEFAULT NULL,
  `submitted_at` datetime DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `opportunities`
--

CREATE TABLE `opportunities` (
  `id` int(11) NOT NULL,
  `name` varchar(255) DEFAULT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `company_id` int(11) DEFAULT NULL,
  `account_id` int(11) NOT NULL,
  `contact_id` int(11) NOT NULL,
  `owner_id` char(36) DEFAULT NULL,
  `amount` decimal(12,2) DEFAULT 0.00,
  `stage` enum('prospecting','qualification','proposal','negotiation','closed_won','closed_lost') DEFAULT 'prospecting',
  `expected_close_date` date DEFAULT NULL,
  `custom_data` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`custom_data`)),
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `permission_log`
--

CREATE TABLE `permission_log` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `tenant_id` int(11) DEFAULT NULL,
  `user_id` int(11) DEFAULT NULL,
  `role_id` int(11) DEFAULT NULL,
  `kind` varchar(16) NOT NULL,
  `required` varchar(100) DEFAULT NULL,
  `route` varchar(190) DEFAULT NULL,
  `method` varchar(10) NOT NULL,
  `uri` varchar(512) NOT NULL,
  `ip_address` varchar(45) DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `products`
--

CREATE TABLE `products` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `company_id` int(11) DEFAULT NULL,
  `name` varchar(255) NOT NULL,
  `description` text DEFAULT NULL,
  `sku` varchar(100) DEFAULT NULL,
  `base_price` decimal(12,2) DEFAULT 0.00,
  `category_id` int(11) DEFAULT NULL,
  `is_active` tinyint(1) DEFAULT 1,
  `custom_data` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`custom_data`)),
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `product_categories`
--

CREATE TABLE `product_categories` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `company_id` int(11) DEFAULT NULL,
  `name` varchar(255) NOT NULL,
  `description` text DEFAULT NULL,
  `is_active` tinyint(1) DEFAULT 1,
  `sort_order` int(11) DEFAULT 0,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `quick_replies`
--

CREATE TABLE `quick_replies` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `title` varchar(255) NOT NULL,
  `body` text NOT NULL,
  `created_by` int(11) DEFAULT NULL,
  `is_active` tinyint(1) DEFAULT 1,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `quotations`
--

CREATE TABLE `quotations` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `company_id` int(11) DEFAULT NULL,
  `contact_id` int(11) DEFAULT NULL,
  `owner_id` int(11) DEFAULT NULL,
  `status` enum('draft','sent','accepted','rejected','expired') DEFAULT 'draft',
  `sub_total` decimal(12,2) DEFAULT 0.00,
  `discount_type` enum('percentage','fixed') DEFAULT NULL,
  `discount_amount` decimal(12,2) DEFAULT 0.00,
  `tax_amount` decimal(12,2) DEFAULT 0.00,
  `tax_rate` decimal(5,2) DEFAULT 0.00,
  `grand_total` decimal(12,2) DEFAULT 0.00,
  `valid_until` date DEFAULT NULL,
  `custom_data` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`custom_data`)),
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `quotation_items`
--

CREATE TABLE `quotation_items` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `quotation_id` int(11) NOT NULL,
  `product_id` int(11) DEFAULT NULL,
  `quantity` int(11) DEFAULT 1,
  `unit_price` decimal(12,2) DEFAULT 0.00,
  `line_total` decimal(12,2) DEFAULT 0.00,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `reports`
--

CREATE TABLE `reports` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `name` varchar(255) NOT NULL,
  `query_definition` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`query_definition`)),
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `roles`
--

CREATE TABLE `roles` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `name` varchar(100) NOT NULL,
  `permissions` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`permissions`)),
  `created_at` timestamp NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `staff`
--

CREATE TABLE `staff` (
  `id` int(11) NOT NULL,
  `public_id` char(36) DEFAULT NULL,
  `name` varchar(255) NOT NULL,
  `email` varchar(255) NOT NULL,
  `password_hash` varchar(255) NOT NULL,
  `role` varchar(50) NOT NULL DEFAULT 'admin',
  `is_active` tinyint(1) DEFAULT 1,
  `last_login_at` timestamp NULL DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `support_tickets`
--

CREATE TABLE `support_tickets` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `chat_session_id` int(11) DEFAULT NULL,
  `assigned_user_id` int(11) DEFAULT NULL,
  `subject` varchar(255) NOT NULL,
  `description` text DEFAULT NULL,
  `status` enum('open','pending','resolved','closed') NOT NULL DEFAULT 'open',
  `priority` enum('low','medium','high','urgent') NOT NULL DEFAULT 'medium',
  `problem_id` int(11) DEFAULT NULL,
  `problem_type_id` int(11) DEFAULT NULL,
  `source` enum('chat','email','phone','manual','web_form') NOT NULL DEFAULT 'manual',
  `sla_due_at` timestamp NULL DEFAULT NULL,
  `first_response_at` timestamp NULL DEFAULT NULL,
  `resolved_at` timestamp NULL DEFAULT NULL,
  `custom_data` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`custom_data`)),
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `support_ticket_contacts`
--

CREATE TABLE `support_ticket_contacts` (
  `id` int(11) NOT NULL,
  `ticket_id` int(11) NOT NULL,
  `contact_id` int(11) NOT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `support_ticket_messages`
--

CREATE TABLE `support_ticket_messages` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `public_id` char(36) NOT NULL,
  `ticket_id` int(11) NOT NULL,
  `user_id` int(11) DEFAULT NULL,
  `author_type` enum('agent','customer','system') NOT NULL DEFAULT 'agent',
  `body` longtext DEFAULT NULL,
  `is_internal` tinyint(1) NOT NULL DEFAULT 0,
  `attachments` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`attachments`)),
  `created_at` timestamp NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `tags`
--

CREATE TABLE `tags` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `name` varchar(100) NOT NULL,
  `color` char(7) NOT NULL DEFAULT '#6B7280',
  `description` varchar(255) DEFAULT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `sort_order` int(11) NOT NULL DEFAULT 0,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `tasks`
--

CREATE TABLE `tasks` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `title` varchar(255) NOT NULL,
  `description` text DEFAULT NULL,
  `assignee_id` int(11) DEFAULT NULL,
  `source` varchar(50) DEFAULT 'manual',
  `status` enum('pending','in_progress','completed','cancelled') NOT NULL DEFAULT 'pending',
  `due_date` date DEFAULT NULL,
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
  `sso_provider_url` varchar(512) DEFAULT NULL,
  `sso_entity_id` varchar(512) DEFAULT NULL,
  `sso_x509_cert` text DEFAULT NULL,
  `billing_status` varchar(50) DEFAULT NULL,
  `subscription_tier` varchar(50) DEFAULT NULL,
  `max_active_ads_quota` int(11) NOT NULL DEFAULT 0,
  `api_calls_per_minute_limit` int(11) NOT NULL DEFAULT 60,
  `created_at` timestamp NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `territories`
--

CREATE TABLE `territories` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `name` varchar(255) NOT NULL,
  `parent_id` int(11) DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `ticket_problems`
--

CREATE TABLE `ticket_problems` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `name` varchar(100) NOT NULL,
  `color` char(7) NOT NULL DEFAULT '#6366F1',
  `description` varchar(255) DEFAULT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `sort_order` int(11) NOT NULL DEFAULT 0,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `ticket_problem_types`
--

CREATE TABLE `ticket_problem_types` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `problem_id` int(11) NOT NULL,
  `name` varchar(100) NOT NULL,
  `description` varchar(255) DEFAULT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `sort_order` int(11) NOT NULL DEFAULT 0,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `ui_layouts`
--

CREATE TABLE `ui_layouts` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `role_id` int(11) DEFAULT NULL,
  `placement_type` varchar(30) NOT NULL DEFAULT 'dashboard_widget',
  `data_source_public_id` char(36) DEFAULT NULL,
  `menu_config` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`menu_config`)),
  `layout_config` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`layout_config`)),
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `user_favorites`
--

CREATE TABLE `user_favorites` (
  `id` int(11) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `admin_user_id` int(11) NOT NULL,
  `entity_type` varchar(32) NOT NULL,
  `entity_id` int(11) NOT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `user_preferences`
--

CREATE TABLE `user_preferences` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `user_id` int(11) NOT NULL,
  `preferences` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`preferences`)),
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `webhook_endpoints`
--

CREATE TABLE `webhook_endpoints` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `endpoint_url` varchar(512) NOT NULL,
  `type` varchar(20) NOT NULL DEFAULT 'telephony',
  `label` varchar(255) DEFAULT NULL,
  `secret` varchar(255) DEFAULT NULL,
  `is_active` tinyint(1) DEFAULT 1,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Indexes for dumped tables
--

--
-- Indexes for table `accounts`
--
ALTER TABLE `accounts`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_accounts_public_id` (`public_id`),
  ADD KEY `idx_accounts_tenant` (`tenant_id`),
  ADD KEY `idx_accounts_company` (`tenant_id`,`company_name`),
  ADD KEY `idx_accounts_company2` (`company_id`),
  ADD KEY `idx_accounts_owner` (`owner_id`);

--
-- Indexes for table `activities`
--
ALTER TABLE `activities`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_activities_public_id` (`public_id`),
  ADD KEY `idx_activities_tenant_entity` (`tenant_id`,`entity_type`,`entity_id`),
  ADD KEY `idx_activities_tenant_type` (`tenant_id`,`activity_type`),
  ADD KEY `idx_activities_user` (`user_id`),
  ADD KEY `idx_activities_is_pinned` (`is_pinned`),
  ADD KEY `idx_activities_throttle` (`entity_id`,`activity_type`,`created_at`);

--
-- Indexes for table `admin_users`
--
ALTER TABLE `admin_users`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_admin_users_public_id` (`public_id`),
  ADD UNIQUE KEY `tenant_id` (`tenant_id`,`email`),
  ADD KEY `idx_admin_users_tenant` (`tenant_id`),
  ADD KEY `idx_admin_users_role` (`role_id`),
  ADD KEY `idx_admin_users_territory` (`territory_id`),
  ADD KEY `idx_admin_users_saml_id` (`saml_id`);

--
-- Indexes for table `admin_user_company_mappings`
--
ALTER TABLE `admin_user_company_mappings`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_user_company` (`admin_user_id`,`company_id`),
  ADD KEY `idx_aucm_user` (`admin_user_id`),
  ADD KEY `idx_aucm_company` (`company_id`);

--
-- Indexes for table `admin_user_tenant_mappings`
--
ALTER TABLE `admin_user_tenant_mappings`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_autm_user_tenant` (`admin_user_id`,`tenant_id`),
  ADD KEY `idx_autm_admin_user` (`admin_user_id`),
  ADD KEY `idx_autm_tenant` (`tenant_id`);

--
-- Indexes for table `ads`
--
ALTER TABLE `ads`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_ads_public_id` (`public_id`),
  ADD UNIQUE KEY `unique_ads_tenant_company_aid` (`tenant_id`,`company_id`,`ad_id`),
  ADD KEY `idx_ads_tenant` (`tenant_id`),
  ADD KEY `idx_ads_company` (`company_id`);

--
-- Indexes for table `ad_sets`
--
ALTER TABLE `ad_sets`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_ad_sets_public_id` (`public_id`),
  ADD UNIQUE KEY `unique_ad_sets_tenant_company_asid` (`tenant_id`,`company_id`,`adset_id`),
  ADD KEY `idx_ad_sets_tenant` (`tenant_id`),
  ADD KEY `idx_ad_sets_company` (`company_id`);

--
-- Indexes for table `aihub_request_logs`
--
ALTER TABLE `aihub_request_logs`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_aihub_logs_public_id` (`public_id`),
  ADD KEY `idx_aihub_logs_tenant` (`tenant_id`),
  ADD KEY `idx_aihub_logs_event` (`event`,`outcome`),
  ADD KEY `idx_aihub_logs_created` (`created_at`);

--
-- Indexes for table `aihub_session_rate_limits`
--
ALTER TABLE `aihub_session_rate_limits`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_aihub_rate_limits_window` (`tenant_id`,`ip`,`window_start`),
  ADD KEY `idx_aihub_rate_limits_cleanup` (`window_start`);

--
-- Indexes for table `api_keys`
--
ALTER TABLE `api_keys`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_api_keys_public_id` (`public_id`),
  ADD KEY `idx_api_keys_tenant` (`tenant_id`);

--
-- Indexes for table `audit_logs`
--
ALTER TABLE `audit_logs`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_audit_logs_public_id` (`public_id`),
  ADD KEY `idx_audit_logs_tenant` (`tenant_id`),
  ADD KEY `idx_audit_logs_user` (`user_id`),
  ADD KEY `idx_audit_logs_table` (`table_affected`);

--
-- Indexes for table `automations`
--
ALTER TABLE `automations`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_automations_public_id` (`public_id`),
  ADD KEY `idx_automations_tenant` (`tenant_id`);

--
-- Indexes for table `automation_rules`
--
ALTER TABLE `automation_rules`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_automation_rules_public_id` (`public_id`),
  ADD KEY `idx_automation_rules_automation` (`automation_id`);

--
-- Indexes for table `call_metadata`
--
ALTER TABLE `call_metadata`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_call_metadata_public_id` (`public_id`),
  ADD KEY `idx_call_metadata_tenant` (`tenant_id`),
  ADD KEY `idx_call_metadata_contact` (`contact_id`),
  ADD KEY `idx_call_metadata_lead` (`lead_id`),
  ADD KEY `idx_call_metadata_company` (`company_id`);

--
-- Indexes for table `campaigns`
--
ALTER TABLE `campaigns`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_campaigns_public_id` (`public_id`),
  ADD UNIQUE KEY `unique_campaigns_tenant_company_cid` (`tenant_id`,`company_id`,`campaign_id`),
  ADD KEY `idx_campaigns_tenant` (`tenant_id`),
  ADD KEY `idx_campaigns_company` (`company_id`);

--
-- Indexes for table `chat_messages`
--
ALTER TABLE `chat_messages`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_chat_messages_public_id` (`public_id`),
  ADD KEY `idx_chat_messages_session` (`session_id`),
  ADD KEY `idx_chat_messages_time` (`created_at`);

--
-- Indexes for table `chat_sessions`
--
ALTER TABLE `chat_sessions`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_chat_sessions_public_id` (`public_id`),
  ADD UNIQUE KEY `unique_chat_sessions_tenant_channel` (`tenant_id`,`channel_id`),
  ADD KEY `idx_chat_sessions_tenant` (`tenant_id`),
  ADD KEY `idx_chat_sessions_contact` (`contact_id`),
  ADD KEY `idx_chat_sessions_user` (`assigned_user_id`),
  ADD KEY `idx_chat_sessions_status` (`tenant_id`,`status`),
  ADD KEY `idx_chat_sessions_last_message` (`tenant_id`,`last_message_at`),
  ADD KEY `idx_chat_sessions_chat_type` (`tenant_id`,`chat_type`);

--
-- Indexes for table `companies`
--
ALTER TABLE `companies`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_companies_public_id` (`public_id`);

--
-- Indexes for table `company_attribute_values`
--
ALTER TABLE `company_attribute_values`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_company_attribute` (`company_id`,`attribute_id`),
  ADD KEY `idx_cav_company` (`company_id`),
  ADD KEY `idx_cav_attribute` (`attribute_id`);

--
-- Indexes for table `contacts`
--
ALTER TABLE `contacts`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_contacts_public_id` (`public_id`),
  ADD KEY `idx_contacts_tenant` (`tenant_id`),
  ADD KEY `idx_contacts_account` (`account_id`),
  ADD KEY `idx_contacts_company` (`company_id`),
  ADD KEY `idx_contacts_source` (`source`),
  ADD KEY `idx_contacts_owner` (`owner_id`),
  ADD KEY `idx_contacts_campaign` (`campaign_id`),
  ADD KEY `idx_contacts_ad` (`ad_id`),
  ADD KEY `idx_contacts_ad_set` (`ad_set_id`),
  ADD KEY `idx_contacts_role` (`tenant_id`,`role`),
  ADD KEY `idx_contacts_category` (`tenant_id`,`category_id`),
  ADD KEY `fk_contacts_category` (`category_id`);

--
-- Indexes for table `contact_categories`
--
ALTER TABLE `contact_categories`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_contact_categories_public_id` (`public_id`),
  ADD UNIQUE KEY `unique_contact_categories_tenant_name` (`tenant_id`,`name`),
  ADD KEY `idx_contact_categories_tenant` (`tenant_id`);

--
-- Indexes for table `contact_tags`
--
ALTER TABLE `contact_tags`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_contact_tag` (`tag_id`,`contact_id`),
  ADD KEY `idx_contact_tags_contact` (`contact_id`),
  ADD KEY `fk_contact_tags_user` (`assigned_by`);

--
-- Indexes for table `custom_attributes`
--
ALTER TABLE `custom_attributes`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_custom_attributes_company` (`company_id`);

--
-- Indexes for table `custom_field_schemas`
--
ALTER TABLE `custom_field_schemas`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_cfs_public_id` (`public_id`),
  ADD UNIQUE KEY `unique_cfs_module_field` (`tenant_id`,`module`,`field_key`),
  ADD KEY `idx_cfs_tenant` (`tenant_id`),
  ADD KEY `idx_cfs_module` (`module`);

--
-- Indexes for table `custom_objects`
--
ALTER TABLE `custom_objects`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_custom_objects_public_id` (`public_id`),
  ADD KEY `idx_custom_objects_tenant` (`tenant_id`);

--
-- Indexes for table `custom_object_records`
--
ALTER TABLE `custom_object_records`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_custom_object_records_public_id` (`public_id`),
  ADD KEY `idx_cor_tenant` (`tenant_id`),
  ADD KEY `idx_cor_object` (`object_id`);

--
-- Indexes for table `dashboard_daily_summary`
--
ALTER TABLE `dashboard_daily_summary`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_dds` (`tenant_id`,`company_id`,`summary_date`,`metric_type`,`metric_key`,`metric_subtype`),
  ADD KEY `idx_dds_tenant_date` (`tenant_id`,`summary_date`);

--
-- Indexes for table `dashboard_widgets`
--
ALTER TABLE `dashboard_widgets`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_dashboard_widgets_public_id` (`public_id`),
  ADD KEY `idx_dashboard_widgets_tenant` (`tenant_id`),
  ADD KEY `idx_dashboard_widgets_report` (`report_id`);

--
-- Indexes for table `encryption_keys`
--
ALTER TABLE `encryption_keys`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_encryption_keys_public_id` (`public_id`),
  ADD KEY `idx_encryption_keys_tenant` (`tenant_id`);

--
-- Indexes for table `error_logs`
--
ALTER TABLE `error_logs`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_error_logs_tenant` (`tenant_id`),
  ADD KEY `idx_error_logs_level` (`level`),
  ADD KEY `idx_error_logs_created` (`created_at`);

--
-- Indexes for table `execution_logs`
--
ALTER TABLE `execution_logs`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_execution_logs_public_id` (`public_id`),
  ADD KEY `idx_execution_logs_tenant` (`tenant_id`),
  ADD KEY `idx_execution_logs_automation` (`automation_id`),
  ADD KEY `idx_execution_logs_status` (`status`),
  ADD KEY `idx_execution_logs_rule` (`rule_id`);

--
-- Indexes for table `export_jobs`
--
ALTER TABLE `export_jobs`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_export_jobs_public_id` (`public_id`),
  ADD KEY `idx_export_jobs_tenant` (`tenant_id`),
  ADD KEY `idx_export_jobs_report` (`report_id`),
  ADD KEY `idx_export_jobs_status` (`status`);

--
-- Indexes for table `export_schedules`
--
ALTER TABLE `export_schedules`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_export_schedules_public_id` (`public_id`),
  ADD KEY `idx_export_schedules_report` (`report_id`);

--
-- Indexes for table `facebook_comments`
--
ALTER TABLE `facebook_comments`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_facebook_comments_public_id` (`public_id`),
  ADD UNIQUE KEY `unique_facebook_comments_tenant_comment` (`tenant_id`,`comment_id`),
  ADD KEY `idx_facebook_comments_post` (`post_id`),
  ADD KEY `idx_facebook_comments_parent` (`parent_comment_id`),
  ADD KEY `idx_facebook_comments_tenant` (`tenant_id`),
  ADD KEY `idx_facebook_comments_from` (`tenant_id`,`from_id`),
  ADD KEY `idx_facebook_comments_hidden` (`tenant_id`,`is_hidden`),
  ADD KEY `idx_facebook_comments_replied` (`tenant_id`,`is_replied`);

--
-- Indexes for table `facebook_posts`
--
ALTER TABLE `facebook_posts`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_facebook_posts_public_id` (`public_id`),
  ADD UNIQUE KEY `unique_facebook_posts_tenant_page_post` (`tenant_id`,`page_id`,`post_id`),
  ADD KEY `idx_facebook_posts_tenant` (`tenant_id`),
  ADD KEY `idx_facebook_posts_page` (`tenant_id`,`page_id`),
  ADD KEY `idx_facebook_posts_created` (`tenant_id`,`created_time`);

--
-- Indexes for table `facebook_webhook_logs`
--
ALTER TABLE `facebook_webhook_logs`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_fb_webhook_logs_tenant` (`tenant_id`),
  ADD KEY `idx_fb_webhook_logs_received` (`received_at`),
  ADD KEY `idx_fb_webhook_logs_status` (`status`),
  ADD KEY `idx_fb_webhook_logs_event` (`event_type`),
  ADD KEY `idx_fb_webhook_logs_leadgen` (`leadgen_id`);

--
-- Indexes for table `field_security_matrices`
--
ALTER TABLE `field_security_matrices`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_fsm_public_id` (`public_id`),
  ADD KEY `idx_fsm_tenant` (`tenant_id`),
  ADD KEY `idx_fsm_role` (`role_id`);

--
-- Indexes for table `google_ads_deliveries`
--
ALTER TABLE `google_ads_deliveries`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uniq_gads_delivery_public_id` (`public_id`),
  ADD UNIQUE KEY `uniq_gads_delivery_event` (`tenant_id`,`event_id`),
  ADD KEY `idx_gads_deliveries_tenant_status` (`tenant_id`,`status`),
  ADD KEY `idx_gads_deliveries_lead` (`lead_id`),
  ADD KEY `idx_gads_deliveries_gclid` (`gclid`);

--
-- Indexes for table `google_webhook_logs`
--
ALTER TABLE `google_webhook_logs`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uniq_gads_log_public_id` (`public_id`),
  ADD KEY `idx_gads_logs_tenant` (`tenant_id`),
  ADD KEY `idx_gads_logs_received` (`received_at`),
  ADD KEY `idx_gads_logs_status` (`status`),
  ADD KEY `idx_gads_logs_event` (`event_type`),
  ADD KEY `idx_gads_logs_lead` (`google_lead_id`);

--
-- Indexes for table `hubspot_field_mappings`
--
ALTER TABLE `hubspot_field_mappings`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_hsfm_public_id` (`public_id`),
  ADD UNIQUE KEY `unique_hsfm_tenant_hubspot_field` (`tenant_id`,`hubspot_field_name`),
  ADD KEY `idx_hsfm_tenant` (`tenant_id`);

--
-- Indexes for table `hubspot_webhook_logs`
--
ALTER TABLE `hubspot_webhook_logs`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_hs_webhook_logs_tenant` (`tenant_id`),
  ADD KEY `idx_hs_webhook_logs_received` (`received_at`),
  ADD KEY `idx_hs_webhook_logs_status` (`status`),
  ADD KEY `idx_hs_webhook_logs_event` (`event_type`),
  ADD KEY `idx_hs_webhook_logs_object` (`object_id`);

--
-- Indexes for table `integration_settings`
--
ALTER TABLE `integration_settings`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_integration_settings_public_id` (`public_id`),
  ADD UNIQUE KEY `unique_integration_settings_tenant_provider_page` (`tenant_id`,`provider`,`page_id`),
  ADD KEY `idx_integration_settings_tenant` (`tenant_id`),
  ADD KEY `idx_integration_settings_company` (`company_id`);

--
-- Indexes for table `leads`
--
ALTER TABLE `leads`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_leads_public_id` (`public_id`),
  ADD KEY `idx_leads_tenant` (`tenant_id`),
  ADD KEY `idx_leads_contact` (`contact_id`),
  ADD KEY `idx_leads_company` (`company_id`),
  ADD KEY `idx_leads_source` (`source`),
  ADD KEY `idx_leads_tenant_leadgen` (`tenant_id`,`leadgen_id`),
  ADD KEY `idx_leads_funnel` (`funnel`),
  ADD KEY `idx_leads_owner` (`owner_id`),
  ADD KEY `idx_leads_campaign` (`campaign_id`),
  ADD KEY `idx_leads_ad` (`ad_id`),
  ADD KEY `idx_leads_ad_set` (`ad_set_id`),
  ADD KEY `idx_leads_form_id` (`form_id`),
  ADD KEY `idx_leads_rescheduled` (`is_rescheduled`,`rescheduled_at`),
  ADD KEY `idx_leads_hubspot_submission` (`tenant_id`,`hubspot_submission_id`),
  ADD KEY `idx_leads_converted_at` (`converted_at`),
  ADD KEY `idx_leads_tenant_gads_lead` (`tenant_id`,`google_lead_id`);

--
-- Indexes for table `lead_potential_criteria`
--
ALTER TABLE `lead_potential_criteria`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_lpc_public_id` (`public_id`),
  ADD UNIQUE KEY `unique_lpc_tenant_key` (`tenant_id`,`criterion_key`),
  ADD KEY `idx_lpc_tenant` (`tenant_id`);

--
-- Indexes for table `lead_products`
--
ALTER TABLE `lead_products`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_lp_public_id` (`public_id`),
  ADD KEY `idx_lp_tenant` (`tenant_id`),
  ADD KEY `idx_lp_lead` (`lead_id`),
  ADD KEY `idx_lp_category` (`product_category_id`),
  ADD KEY `idx_lp_product` (`product_id`);

--
-- Indexes for table `lead_reasons`
--
ALTER TABLE `lead_reasons`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_lr_public_id` (`public_id`),
  ADD UNIQUE KEY `unique_lr_tenant_type_key` (`tenant_id`,`reason_type`,`reason_key`),
  ADD KEY `idx_lr_tenant` (`tenant_id`);

--
-- Indexes for table `lead_reason_settings`
--
ALTER TABLE `lead_reason_settings`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_lrs_public_id` (`public_id`),
  ADD UNIQUE KEY `unique_lrs_tenant` (`tenant_id`);

--
-- Indexes for table `lead_sources`
--
ALTER TABLE `lead_sources`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_ls_public_id` (`public_id`),
  ADD UNIQUE KEY `unique_ls_tenant_key` (`tenant_id`,`source_key`),
  ADD KEY `idx_ls_tenant` (`tenant_id`);

--
-- Indexes for table `liff_attribution_rate_limits`
--
ALTER TABLE `liff_attribution_rate_limits`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_liff_rate_limits_window` (`tenant_id`,`ip`,`window_start`),
  ADD KEY `idx_liff_rate_limits_cleanup` (`window_start`);

--
-- Indexes for table `line_ad_attributions`
--
ALTER TABLE `line_ad_attributions`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_line_ad_attributions_public_id` (`public_id`),
  ADD UNIQUE KEY `uq_line_ad_attributions_user_gclid` (`tenant_id`,`integration_setting_id`,`line_user_id`,`gclid`),
  ADD KEY `idx_line_ad_attributions_user` (`tenant_id`,`line_user_id`,`status`,`clicked_at`),
  ADD KEY `idx_line_ad_attributions_setting` (`integration_setting_id`),
  ADD KEY `idx_line_ad_attributions_contact` (`contact_id`),
  ADD KEY `idx_line_ad_attributions_link` (`link_id`);

--
-- Indexes for table `line_ad_links`
--
ALTER TABLE `line_ad_links`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_line_ad_links_public_id` (`public_id`),
  ADD KEY `idx_line_ad_links_tenant` (`tenant_id`,`is_active`),
  ADD KEY `idx_line_ad_links_setting` (`integration_setting_id`);

--
-- Indexes for table `line_sync_jobs`
--
ALTER TABLE `line_sync_jobs`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_line_sync_jobs_public_id` (`public_id`),
  ADD KEY `idx_line_sync_jobs_tenant_status` (`tenant_id`,`status`),
  ADD KEY `idx_line_sync_jobs_setting` (`integration_setting_id`),
  ADD KEY `fk_line_sync_jobs_requester` (`requested_by`);

--
-- Indexes for table `marketing_attributions`
--
ALTER TABLE `marketing_attributions`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_marketing_attributions_public_id` (`public_id`),
  ADD KEY `idx_marketing_attributions_tenant` (`tenant_id`),
  ADD KEY `idx_marketing_attributions_lead` (`lead_id`),
  ADD KEY `idx_marketing_attributions_contact` (`contact_id`),
  ADD KEY `idx_marketing_attributions_gclid` (`gclid`),
  ADD KEY `idx_marketing_attributions_fbclid` (`fbclid`),
  ADD KEY `idx_marketing_attributions_status` (`status`);

--
-- Indexes for table `meta_capi_deliveries`
--
ALTER TABLE `meta_capi_deliveries`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_meta_capi_delivery_public_id` (`public_id`),
  ADD UNIQUE KEY `unique_meta_capi_delivery_event` (`tenant_id`,`event_id`),
  ADD KEY `idx_meta_capi_deliveries_tenant_status` (`tenant_id`,`status`),
  ADD KEY `idx_meta_capi_deliveries_lead` (`lead_id`),
  ADD KEY `idx_meta_capi_deliveries_leadgen` (`leadgen_id`),
  ADD KEY `idx_meta_capi_deliveries_event_time` (`event_time`);

--
-- Indexes for table `notifications`
--
ALTER TABLE `notifications`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `public_id` (`public_id`),
  ADD KEY `idx_notifications_tenant` (`tenant_id`),
  ADD KEY `idx_notifications_user` (`user_id`),
  ADD KEY `idx_notifications_unread` (`tenant_id`,`user_id`,`is_read`),
  ADD KEY `idx_notifications_dismissed` (`tenant_id`,`user_id`,`is_dismissed`),
  ADD KEY `idx_notifications_scheduled` (`tenant_id`,`user_id`,`scheduled_at`);

--
-- Indexes for table `oauth_tokens`
--
ALTER TABLE `oauth_tokens`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_oauth_tokens_public_id` (`public_id`),
  ADD KEY `idx_oauth_tokens_tenant` (`tenant_id`),
  ADD KEY `idx_oauth_tokens_is_active` (`is_active`),
  ADD KEY `idx_oauth_tokens_page_id` (`page_id`),
  ADD KEY `idx_oauth_tokens_token_scope` (`token_scope`);

--
-- Indexes for table `openproject_bug_reports`
--
ALTER TABLE `openproject_bug_reports`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_openproject_bug_reports_public_id` (`public_id`),
  ADD KEY `idx_openproject_bug_reports_tenant_status` (`tenant_id`,`status`),
  ADD KEY `idx_openproject_bug_reports_reporter` (`reporter_user_id`);

--
-- Indexes for table `opportunities`
--
ALTER TABLE `opportunities`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_opportunities_public_id` (`public_id`),
  ADD KEY `idx_opportunities_tenant` (`tenant_id`),
  ADD KEY `idx_opportunities_account` (`account_id`),
  ADD KEY `idx_opportunities_contact` (`contact_id`),
  ADD KEY `idx_opportunities_stage` (`stage`),
  ADD KEY `idx_opportunities_company` (`company_id`),
  ADD KEY `idx_opportunities_company2` (`company_id`),
  ADD KEY `idx_opportunities_owner` (`owner_id`);

--
-- Indexes for table `permission_log`
--
ALTER TABLE `permission_log`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_permission_log_tenant_created` (`tenant_id`,`created_at`),
  ADD KEY `idx_permission_log_kind` (`kind`),
  ADD KEY `idx_permission_log_created` (`created_at`);

--
-- Indexes for table `products`
--
ALTER TABLE `products`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_products_public_id` (`public_id`),
  ADD UNIQUE KEY `unique_products_sku` (`sku`,`tenant_id`),
  ADD KEY `idx_products_tenant` (`tenant_id`),
  ADD KEY `idx_products_company` (`company_id`),
  ADD KEY `idx_products_category` (`category_id`);

--
-- Indexes for table `product_categories`
--
ALTER TABLE `product_categories`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_pc_public_id` (`public_id`),
  ADD UNIQUE KEY `unique_pc_tenant_company_name` (`tenant_id`,`company_id`,`name`),
  ADD KEY `idx_pc_tenant` (`tenant_id`),
  ADD KEY `idx_pc_company` (`company_id`);

--
-- Indexes for table `quick_replies`
--
ALTER TABLE `quick_replies`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_qr_public_id` (`public_id`),
  ADD KEY `idx_qr_tenant` (`tenant_id`),
  ADD KEY `idx_qr_created_by` (`created_by`);

--
-- Indexes for table `quotations`
--
ALTER TABLE `quotations`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_quotations_public_id` (`public_id`),
  ADD KEY `idx_quotations_tenant` (`tenant_id`),
  ADD KEY `idx_quotations_contact` (`contact_id`),
  ADD KEY `idx_quotations_owner` (`owner_id`),
  ADD KEY `idx_quotations_status` (`status`),
  ADD KEY `idx_quotations_company` (`company_id`);

--
-- Indexes for table `quotation_items`
--
ALTER TABLE `quotation_items`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_quotation_items_public_id` (`public_id`),
  ADD KEY `idx_qi_quotation` (`quotation_id`),
  ADD KEY `idx_qi_product` (`product_id`);

--
-- Indexes for table `reports`
--
ALTER TABLE `reports`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_reports_public_id` (`public_id`),
  ADD KEY `idx_reports_tenant` (`tenant_id`);

--
-- Indexes for table `roles`
--
ALTER TABLE `roles`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_roles_public_id` (`public_id`),
  ADD KEY `idx_roles_tenant` (`tenant_id`);

--
-- Indexes for table `staff`
--
ALTER TABLE `staff`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_staff_email` (`email`),
  ADD UNIQUE KEY `unique_staff_public_id` (`public_id`);

--
-- Indexes for table `support_tickets`
--
ALTER TABLE `support_tickets`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_support_tickets_public_id` (`public_id`),
  ADD KEY `idx_support_tickets_tenant` (`tenant_id`),
  ADD KEY `idx_support_tickets_tenant_status` (`tenant_id`,`status`),
  ADD KEY `idx_support_tickets_assigned_user` (`assigned_user_id`,`status`),
  ADD KEY `idx_support_tickets_sla` (`tenant_id`,`status`,`sla_due_at`),
  ADD KEY `fk_support_tickets_chat` (`chat_session_id`),
  ADD KEY `idx_support_tickets_problem` (`tenant_id`,`problem_id`),
  ADD KEY `idx_support_tickets_problem_type` (`problem_type_id`),
  ADD KEY `fk_support_tickets_problem` (`problem_id`);

--
-- Indexes for table `support_ticket_contacts`
--
ALTER TABLE `support_ticket_contacts`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_ticket_contact` (`ticket_id`,`contact_id`),
  ADD KEY `idx_ticket_contacts_ticket` (`ticket_id`),
  ADD KEY `idx_ticket_contacts_contact` (`contact_id`);

--
-- Indexes for table `support_ticket_messages`
--
ALTER TABLE `support_ticket_messages`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_ticket_messages_public_id` (`public_id`),
  ADD KEY `idx_ticket_messages_ticket` (`ticket_id`),
  ADD KEY `idx_ticket_messages_user` (`user_id`);

--
-- Indexes for table `tags`
--
ALTER TABLE `tags`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_tags_public_id` (`public_id`),
  ADD UNIQUE KEY `unique_tags_tenant_name` (`tenant_id`,`name`),
  ADD KEY `idx_tags_tenant` (`tenant_id`);

--
-- Indexes for table `tasks`
--
ALTER TABLE `tasks`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_tasks_public_id` (`public_id`),
  ADD KEY `idx_tasks_tenant` (`tenant_id`),
  ADD KEY `idx_tasks_assignee` (`assignee_id`),
  ADD KEY `idx_tasks_status` (`status`);

--
-- Indexes for table `tenants`
--
ALTER TABLE `tenants`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_tenants_public_id` (`public_id`);

--
-- Indexes for table `territories`
--
ALTER TABLE `territories`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_territories_public_id` (`public_id`),
  ADD KEY `idx_territories_tenant` (`tenant_id`),
  ADD KEY `idx_territories_parent` (`parent_id`);

--
-- Indexes for table `ticket_problems`
--
ALTER TABLE `ticket_problems`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_ticket_problems_public_id` (`public_id`),
  ADD UNIQUE KEY `unique_ticket_problems_tenant_name` (`tenant_id`,`name`),
  ADD KEY `idx_ticket_problems_tenant` (`tenant_id`);

--
-- Indexes for table `ticket_problem_types`
--
ALTER TABLE `ticket_problem_types`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_ticket_problem_types_public_id` (`public_id`),
  ADD UNIQUE KEY `unique_ticket_problem_types_problem_name` (`problem_id`,`name`),
  ADD KEY `idx_ticket_problem_types_tenant` (`tenant_id`),
  ADD KEY `idx_ticket_problem_types_problem` (`problem_id`);

--
-- Indexes for table `ui_layouts`
--
ALTER TABLE `ui_layouts`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_ui_layouts_public_id` (`public_id`),
  ADD KEY `idx_ui_layouts_tenant` (`tenant_id`),
  ADD KEY `idx_ui_layouts_role` (`role_id`),
  ADD KEY `idx_ui_layouts_placement` (`placement_type`);

--
-- Indexes for table `user_favorites`
--
ALTER TABLE `user_favorites`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_user_favorite` (`admin_user_id`,`entity_type`,`entity_id`),
  ADD KEY `idx_user_favorites_entity` (`entity_type`,`entity_id`),
  ADD KEY `idx_user_favorites_tenant` (`tenant_id`);

--
-- Indexes for table `user_preferences`
--
ALTER TABLE `user_preferences`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_user_preferences_public_id` (`public_id`),
  ADD KEY `idx_user_preferences_user` (`user_id`);

--
-- Indexes for table `webhook_endpoints`
--
ALTER TABLE `webhook_endpoints`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_webhook_endpoints_public_id` (`public_id`),
  ADD KEY `idx_webhook_endpoints_tenant` (`tenant_id`),
  ADD KEY `idx_webhook_endpoints_type` (`type`);

--
-- AUTO_INCREMENT for dumped tables
--

--
-- AUTO_INCREMENT for table `accounts`
--
ALTER TABLE `accounts`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `activities`
--
ALTER TABLE `activities`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `admin_users`
--
ALTER TABLE `admin_users`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `admin_user_company_mappings`
--
ALTER TABLE `admin_user_company_mappings`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `admin_user_tenant_mappings`
--
ALTER TABLE `admin_user_tenant_mappings`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `ads`
--
ALTER TABLE `ads`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `ad_sets`
--
ALTER TABLE `ad_sets`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `aihub_request_logs`
--
ALTER TABLE `aihub_request_logs`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `aihub_session_rate_limits`
--
ALTER TABLE `aihub_session_rate_limits`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `api_keys`
--
ALTER TABLE `api_keys`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `audit_logs`
--
ALTER TABLE `audit_logs`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `automations`
--
ALTER TABLE `automations`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `automation_rules`
--
ALTER TABLE `automation_rules`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `call_metadata`
--
ALTER TABLE `call_metadata`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `campaigns`
--
ALTER TABLE `campaigns`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `chat_messages`
--
ALTER TABLE `chat_messages`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `chat_sessions`
--
ALTER TABLE `chat_sessions`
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
-- AUTO_INCREMENT for table `contacts`
--
ALTER TABLE `contacts`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `contact_categories`
--
ALTER TABLE `contact_categories`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `contact_tags`
--
ALTER TABLE `contact_tags`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `custom_attributes`
--
ALTER TABLE `custom_attributes`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `custom_field_schemas`
--
ALTER TABLE `custom_field_schemas`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `custom_objects`
--
ALTER TABLE `custom_objects`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `custom_object_records`
--
ALTER TABLE `custom_object_records`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `dashboard_daily_summary`
--
ALTER TABLE `dashboard_daily_summary`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `dashboard_widgets`
--
ALTER TABLE `dashboard_widgets`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `encryption_keys`
--
ALTER TABLE `encryption_keys`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `error_logs`
--
ALTER TABLE `error_logs`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `execution_logs`
--
ALTER TABLE `execution_logs`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `export_jobs`
--
ALTER TABLE `export_jobs`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `export_schedules`
--
ALTER TABLE `export_schedules`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `facebook_comments`
--
ALTER TABLE `facebook_comments`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `facebook_posts`
--
ALTER TABLE `facebook_posts`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `facebook_webhook_logs`
--
ALTER TABLE `facebook_webhook_logs`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `field_security_matrices`
--
ALTER TABLE `field_security_matrices`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `google_ads_deliveries`
--
ALTER TABLE `google_ads_deliveries`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `google_webhook_logs`
--
ALTER TABLE `google_webhook_logs`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `hubspot_field_mappings`
--
ALTER TABLE `hubspot_field_mappings`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `hubspot_webhook_logs`
--
ALTER TABLE `hubspot_webhook_logs`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `integration_settings`
--
ALTER TABLE `integration_settings`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `leads`
--
ALTER TABLE `leads`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `lead_potential_criteria`
--
ALTER TABLE `lead_potential_criteria`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `lead_products`
--
ALTER TABLE `lead_products`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `lead_reasons`
--
ALTER TABLE `lead_reasons`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `lead_reason_settings`
--
ALTER TABLE `lead_reason_settings`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `lead_sources`
--
ALTER TABLE `lead_sources`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `liff_attribution_rate_limits`
--
ALTER TABLE `liff_attribution_rate_limits`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `line_ad_attributions`
--
ALTER TABLE `line_ad_attributions`
  MODIFY `id` bigint(20) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `line_ad_links`
--
ALTER TABLE `line_ad_links`
  MODIFY `id` bigint(20) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `line_sync_jobs`
--
ALTER TABLE `line_sync_jobs`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `marketing_attributions`
--
ALTER TABLE `marketing_attributions`
  MODIFY `id` bigint(20) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `meta_capi_deliveries`
--
ALTER TABLE `meta_capi_deliveries`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `notifications`
--
ALTER TABLE `notifications`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `oauth_tokens`
--
ALTER TABLE `oauth_tokens`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `openproject_bug_reports`
--
ALTER TABLE `openproject_bug_reports`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `opportunities`
--
ALTER TABLE `opportunities`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `permission_log`
--
ALTER TABLE `permission_log`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `products`
--
ALTER TABLE `products`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `product_categories`
--
ALTER TABLE `product_categories`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `quick_replies`
--
ALTER TABLE `quick_replies`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `quotations`
--
ALTER TABLE `quotations`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `quotation_items`
--
ALTER TABLE `quotation_items`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `reports`
--
ALTER TABLE `reports`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `roles`
--
ALTER TABLE `roles`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `staff`
--
ALTER TABLE `staff`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `support_tickets`
--
ALTER TABLE `support_tickets`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `support_ticket_contacts`
--
ALTER TABLE `support_ticket_contacts`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `support_ticket_messages`
--
ALTER TABLE `support_ticket_messages`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `tags`
--
ALTER TABLE `tags`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `tasks`
--
ALTER TABLE `tasks`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `tenants`
--
ALTER TABLE `tenants`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `territories`
--
ALTER TABLE `territories`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `ticket_problems`
--
ALTER TABLE `ticket_problems`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `ticket_problem_types`
--
ALTER TABLE `ticket_problem_types`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `ui_layouts`
--
ALTER TABLE `ui_layouts`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `user_favorites`
--
ALTER TABLE `user_favorites`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `user_preferences`
--
ALTER TABLE `user_preferences`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `webhook_endpoints`
--
ALTER TABLE `webhook_endpoints`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- Constraints for dumped tables
--

--
-- Constraints for table `accounts`
--
ALTER TABLE `accounts`
  ADD CONSTRAINT `fk_accounts_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_accounts_owner` FOREIGN KEY (`owner_id`) REFERENCES `admin_users` (`public_id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_accounts_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `activities`
--
ALTER TABLE `activities`
  ADD CONSTRAINT `fk_activities_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_activities_user` FOREIGN KEY (`user_id`) REFERENCES `admin_users` (`id`) ON DELETE SET NULL;

--
-- Constraints for table `admin_users`
--
ALTER TABLE `admin_users`
  ADD CONSTRAINT `fk_admin_users_role` FOREIGN KEY (`role_id`) REFERENCES `roles` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_admin_users_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_admin_users_territory` FOREIGN KEY (`territory_id`) REFERENCES `territories` (`id`) ON DELETE SET NULL;

--
-- Constraints for table `admin_user_company_mappings`
--
ALTER TABLE `admin_user_company_mappings`
  ADD CONSTRAINT `fk_aucm_admin_user` FOREIGN KEY (`admin_user_id`) REFERENCES `admin_users` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_aucm_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `admin_user_tenant_mappings`
--
ALTER TABLE `admin_user_tenant_mappings`
  ADD CONSTRAINT `fk_autm_admin_user` FOREIGN KEY (`admin_user_id`) REFERENCES `admin_users` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_autm_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `ads`
--
ALTER TABLE `ads`
  ADD CONSTRAINT `fk_ads_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_ads_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `ad_sets`
--
ALTER TABLE `ad_sets`
  ADD CONSTRAINT `fk_ad_sets_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_ad_sets_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `api_keys`
--
ALTER TABLE `api_keys`
  ADD CONSTRAINT `fk_api_keys_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `audit_logs`
--
ALTER TABLE `audit_logs`
  ADD CONSTRAINT `fk_audit_logs_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_audit_logs_user` FOREIGN KEY (`user_id`) REFERENCES `admin_users` (`id`) ON DELETE SET NULL;

--
-- Constraints for table `automations`
--
ALTER TABLE `automations`
  ADD CONSTRAINT `fk_automations_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `automation_rules`
--
ALTER TABLE `automation_rules`
  ADD CONSTRAINT `fk_automation_rules_automation` FOREIGN KEY (`automation_id`) REFERENCES `automations` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `call_metadata`
--
ALTER TABLE `call_metadata`
  ADD CONSTRAINT `fk_call_metadata_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_call_metadata_contact` FOREIGN KEY (`contact_id`) REFERENCES `contacts` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_call_metadata_lead` FOREIGN KEY (`lead_id`) REFERENCES `leads` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_call_metadata_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `campaigns`
--
ALTER TABLE `campaigns`
  ADD CONSTRAINT `fk_campaigns_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_campaigns_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `chat_messages`
--
ALTER TABLE `chat_messages`
  ADD CONSTRAINT `fk_chat_messages_session` FOREIGN KEY (`session_id`) REFERENCES `chat_sessions` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `chat_sessions`
--
ALTER TABLE `chat_sessions`
  ADD CONSTRAINT `fk_chat_sessions_contact` FOREIGN KEY (`contact_id`) REFERENCES `contacts` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_chat_sessions_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_chat_sessions_user` FOREIGN KEY (`assigned_user_id`) REFERENCES `admin_users` (`id`) ON DELETE SET NULL;

--
-- Constraints for table `company_attribute_values`
--
ALTER TABLE `company_attribute_values`
  ADD CONSTRAINT `fk_cav_attribute` FOREIGN KEY (`attribute_id`) REFERENCES `custom_attributes` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_cav_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `contacts`
--
ALTER TABLE `contacts`
  ADD CONSTRAINT `fk_contacts_account` FOREIGN KEY (`account_id`) REFERENCES `accounts` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_contacts_ad` FOREIGN KEY (`ad_id`) REFERENCES `ads` (`public_id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_contacts_ad_set` FOREIGN KEY (`ad_set_id`) REFERENCES `ad_sets` (`public_id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_contacts_campaign` FOREIGN KEY (`campaign_id`) REFERENCES `campaigns` (`public_id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_contacts_category` FOREIGN KEY (`category_id`) REFERENCES `contact_categories` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_contacts_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_contacts_owner` FOREIGN KEY (`owner_id`) REFERENCES `admin_users` (`public_id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_contacts_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `contact_categories`
--
ALTER TABLE `contact_categories`
  ADD CONSTRAINT `fk_contact_categories_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `contact_tags`
--
ALTER TABLE `contact_tags`
  ADD CONSTRAINT `fk_contact_tags_contact` FOREIGN KEY (`contact_id`) REFERENCES `contacts` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_contact_tags_tag` FOREIGN KEY (`tag_id`) REFERENCES `tags` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_contact_tags_user` FOREIGN KEY (`assigned_by`) REFERENCES `admin_users` (`id`) ON DELETE SET NULL;

--
-- Constraints for table `custom_attributes`
--
ALTER TABLE `custom_attributes`
  ADD CONSTRAINT `fk_custom_attributes_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `custom_field_schemas`
--
ALTER TABLE `custom_field_schemas`
  ADD CONSTRAINT `fk_cfs_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `custom_objects`
--
ALTER TABLE `custom_objects`
  ADD CONSTRAINT `fk_custom_objects_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `custom_object_records`
--
ALTER TABLE `custom_object_records`
  ADD CONSTRAINT `fk_cor_object` FOREIGN KEY (`object_id`) REFERENCES `custom_objects` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_cor_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `dashboard_daily_summary`
--
ALTER TABLE `dashboard_daily_summary`
  ADD CONSTRAINT `fk_dds_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `dashboard_widgets`
--
ALTER TABLE `dashboard_widgets`
  ADD CONSTRAINT `fk_dashboard_widgets_report` FOREIGN KEY (`report_id`) REFERENCES `reports` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_dashboard_widgets_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `encryption_keys`
--
ALTER TABLE `encryption_keys`
  ADD CONSTRAINT `fk_encryption_keys_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `execution_logs`
--
ALTER TABLE `execution_logs`
  ADD CONSTRAINT `fk_execution_logs_automation` FOREIGN KEY (`automation_id`) REFERENCES `automations` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_execution_logs_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `export_jobs`
--
ALTER TABLE `export_jobs`
  ADD CONSTRAINT `fk_export_jobs_report` FOREIGN KEY (`report_id`) REFERENCES `reports` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_export_jobs_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `export_schedules`
--
ALTER TABLE `export_schedules`
  ADD CONSTRAINT `fk_export_schedules_report` FOREIGN KEY (`report_id`) REFERENCES `reports` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `facebook_comments`
--
ALTER TABLE `facebook_comments`
  ADD CONSTRAINT `fk_facebook_comments_parent` FOREIGN KEY (`parent_comment_id`) REFERENCES `facebook_comments` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_facebook_comments_post` FOREIGN KEY (`post_id`) REFERENCES `facebook_posts` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_facebook_comments_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `facebook_posts`
--
ALTER TABLE `facebook_posts`
  ADD CONSTRAINT `fk_facebook_posts_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `field_security_matrices`
--
ALTER TABLE `field_security_matrices`
  ADD CONSTRAINT `fk_fsm_role` FOREIGN KEY (`role_id`) REFERENCES `roles` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_fsm_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `google_ads_deliveries`
--
ALTER TABLE `google_ads_deliveries`
  ADD CONSTRAINT `fk_gads_deliveries_lead` FOREIGN KEY (`lead_id`) REFERENCES `leads` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_gads_deliveries_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `hubspot_field_mappings`
--
ALTER TABLE `hubspot_field_mappings`
  ADD CONSTRAINT `fk_hsfm_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `integration_settings`
--
ALTER TABLE `integration_settings`
  ADD CONSTRAINT `fk_integration_settings_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_integration_settings_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `leads`
--
ALTER TABLE `leads`
  ADD CONSTRAINT `fk_leads_ad` FOREIGN KEY (`ad_id`) REFERENCES `ads` (`public_id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_leads_ad_set` FOREIGN KEY (`ad_set_id`) REFERENCES `ad_sets` (`public_id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_leads_campaign` FOREIGN KEY (`campaign_id`) REFERENCES `campaigns` (`public_id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_leads_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_leads_contact` FOREIGN KEY (`contact_id`) REFERENCES `contacts` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_leads_owner` FOREIGN KEY (`owner_id`) REFERENCES `admin_users` (`public_id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_leads_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `lead_potential_criteria`
--
ALTER TABLE `lead_potential_criteria`
  ADD CONSTRAINT `fk_lpc_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `lead_products`
--
ALTER TABLE `lead_products`
  ADD CONSTRAINT `fk_lp_category` FOREIGN KEY (`product_category_id`) REFERENCES `product_categories` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_lp_lead` FOREIGN KEY (`lead_id`) REFERENCES `leads` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_lp_product` FOREIGN KEY (`product_id`) REFERENCES `products` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_lp_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `lead_reasons`
--
ALTER TABLE `lead_reasons`
  ADD CONSTRAINT `fk_lr_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `lead_reason_settings`
--
ALTER TABLE `lead_reason_settings`
  ADD CONSTRAINT `fk_lrs_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `lead_sources`
--
ALTER TABLE `lead_sources`
  ADD CONSTRAINT `fk_ls_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `line_sync_jobs`
--
ALTER TABLE `line_sync_jobs`
  ADD CONSTRAINT `fk_line_sync_jobs_requester` FOREIGN KEY (`requested_by`) REFERENCES `admin_users` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_line_sync_jobs_setting` FOREIGN KEY (`integration_setting_id`) REFERENCES `integration_settings` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_line_sync_jobs_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `meta_capi_deliveries`
--
ALTER TABLE `meta_capi_deliveries`
  ADD CONSTRAINT `fk_meta_capi_deliveries_lead` FOREIGN KEY (`lead_id`) REFERENCES `leads` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_meta_capi_deliveries_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `oauth_tokens`
--
ALTER TABLE `oauth_tokens`
  ADD CONSTRAINT `fk_oauth_tokens_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `openproject_bug_reports`
--
ALTER TABLE `openproject_bug_reports`
  ADD CONSTRAINT `fk_openproject_bug_reports_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `opportunities`
--
ALTER TABLE `opportunities`
  ADD CONSTRAINT `fk_opportunities_account` FOREIGN KEY (`account_id`) REFERENCES `accounts` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_opportunities_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_opportunities_contact` FOREIGN KEY (`contact_id`) REFERENCES `contacts` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_opportunities_owner` FOREIGN KEY (`owner_id`) REFERENCES `admin_users` (`public_id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_opportunities_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `products`
--
ALTER TABLE `products`
  ADD CONSTRAINT `fk_products_category` FOREIGN KEY (`category_id`) REFERENCES `product_categories` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_products_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_products_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `product_categories`
--
ALTER TABLE `product_categories`
  ADD CONSTRAINT `fk_pc_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_pc_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `quick_replies`
--
ALTER TABLE `quick_replies`
  ADD CONSTRAINT `fk_qr_created_by` FOREIGN KEY (`created_by`) REFERENCES `admin_users` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_qr_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `quotations`
--
ALTER TABLE `quotations`
  ADD CONSTRAINT `fk_quotations_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_quotations_contact` FOREIGN KEY (`contact_id`) REFERENCES `contacts` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_quotations_owner` FOREIGN KEY (`owner_id`) REFERENCES `admin_users` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_quotations_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `quotation_items`
--
ALTER TABLE `quotation_items`
  ADD CONSTRAINT `fk_qi_product` FOREIGN KEY (`product_id`) REFERENCES `products` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_qi_quotation` FOREIGN KEY (`quotation_id`) REFERENCES `quotations` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `reports`
--
ALTER TABLE `reports`
  ADD CONSTRAINT `fk_reports_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `roles`
--
ALTER TABLE `roles`
  ADD CONSTRAINT `fk_roles_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `support_tickets`
--
ALTER TABLE `support_tickets`
  ADD CONSTRAINT `fk_support_tickets_chat` FOREIGN KEY (`chat_session_id`) REFERENCES `chat_sessions` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_support_tickets_problem` FOREIGN KEY (`problem_id`) REFERENCES `ticket_problems` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_support_tickets_problem_type` FOREIGN KEY (`problem_type_id`) REFERENCES `ticket_problem_types` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_support_tickets_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_support_tickets_user` FOREIGN KEY (`assigned_user_id`) REFERENCES `admin_users` (`id`) ON DELETE SET NULL;

--
-- Constraints for table `support_ticket_contacts`
--
ALTER TABLE `support_ticket_contacts`
  ADD CONSTRAINT `fk_ticket_contacts_contact` FOREIGN KEY (`contact_id`) REFERENCES `contacts` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_ticket_contacts_ticket` FOREIGN KEY (`ticket_id`) REFERENCES `support_tickets` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `support_ticket_messages`
--
ALTER TABLE `support_ticket_messages`
  ADD CONSTRAINT `fk_ticket_messages_ticket` FOREIGN KEY (`ticket_id`) REFERENCES `support_tickets` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_ticket_messages_user` FOREIGN KEY (`user_id`) REFERENCES `admin_users` (`id`) ON DELETE SET NULL;

--
-- Constraints for table `tags`
--
ALTER TABLE `tags`
  ADD CONSTRAINT `fk_tags_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `tasks`
--
ALTER TABLE `tasks`
  ADD CONSTRAINT `fk_tasks_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `territories`
--
ALTER TABLE `territories`
  ADD CONSTRAINT `fk_territories_parent` FOREIGN KEY (`parent_id`) REFERENCES `territories` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_territories_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `ticket_problems`
--
ALTER TABLE `ticket_problems`
  ADD CONSTRAINT `fk_ticket_problems_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `ticket_problem_types`
--
ALTER TABLE `ticket_problem_types`
  ADD CONSTRAINT `fk_ticket_problem_types_problem` FOREIGN KEY (`problem_id`) REFERENCES `ticket_problems` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_ticket_problem_types_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `ui_layouts`
--
ALTER TABLE `ui_layouts`
  ADD CONSTRAINT `fk_ui_layouts_role` FOREIGN KEY (`role_id`) REFERENCES `roles` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_ui_layouts_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `user_favorites`
--
ALTER TABLE `user_favorites`
  ADD CONSTRAINT `fk_user_favorites_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_user_favorites_user` FOREIGN KEY (`admin_user_id`) REFERENCES `admin_users` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `user_preferences`
--
ALTER TABLE `user_preferences`
  ADD CONSTRAINT `fk_user_preferences_user` FOREIGN KEY (`user_id`) REFERENCES `admin_users` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `webhook_endpoints`
--
ALTER TABLE `webhook_endpoints`
  ADD CONSTRAINT `fk_webhook_endpoints_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE;
--
-- Database: `executive`
--
CREATE DATABASE IF NOT EXISTS `executive` DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_uca1400_ai_ci;
USE `executive`;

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
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) DEFAULT NULL,
  `name` varchar(255) NOT NULL,
  `email` varchar(255) NOT NULL,
  `saml_id` varchar(255) DEFAULT NULL,
  `password_hash` varchar(255) NOT NULL,
  `set_password_token` varchar(255) DEFAULT NULL,
  `role_id` int(11) DEFAULT NULL,
  `territory_id` int(11) DEFAULT NULL,
  `is_active` tinyint(1) DEFAULT 1,
  `last_login_at` timestamp NULL DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `admin_user_company_mappings`
--

CREATE TABLE `admin_user_company_mappings` (
  `id` int(11) NOT NULL,
  `admin_user_id` int(11) NOT NULL,
  `company_id` int(11) NOT NULL,
  `is_default` tinyint(1) NOT NULL DEFAULT 0,
  `workspace_role` varchar(100) DEFAULT NULL,
  `assigned_at` timestamp NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `audit_logs`
--

CREATE TABLE `audit_logs` (
  `id` int(11) NOT NULL,
  `tenant_id` int(11) DEFAULT NULL,
  `user_id` int(11) DEFAULT NULL,
  `action` varchar(20) NOT NULL,
  `table_affected` varchar(100) NOT NULL,
  `record_public_id` char(36) DEFAULT NULL,
  `old_value` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`old_value`)),
  `new_value` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`new_value`)),
  `created_at` timestamp NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `companies`
--

CREATE TABLE `companies` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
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
  `public_id` char(36) NOT NULL,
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
  `public_id` char(36) NOT NULL,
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
-- Table structure for table `field_security_matrices`
--

CREATE TABLE `field_security_matrices` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `role_id` int(11) NOT NULL,
  `restricted_fields` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL CHECK (json_valid(`restricted_fields`)),
  `created_at` timestamp NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `integration_settings`
--

CREATE TABLE `integration_settings` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `provider` varchar(100) NOT NULL,
  `company_id` int(11) DEFAULT NULL,
  `verify_token` varchar(255) DEFAULT NULL,
  `app_secret` varchar(255) DEFAULT NULL,
  `app_id` varchar(100) DEFAULT NULL,
  `webhook_confirmed` tinyint(1) NOT NULL DEFAULT 0,
  `default_lead_source_key` varchar(100) DEFAULT NULL,
  `channel_secret` varchar(512) DEFAULT NULL,
  `channel_access_token` varchar(1024) DEFAULT NULL,
  `page_id` varchar(255) DEFAULT NULL,
  `description` varchar(255) DEFAULT NULL,
  `visible_roles` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`visible_roles`)),
  `config` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`config`)),
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `notifications`
--

CREATE TABLE `notifications` (
  `id` int(10) UNSIGNED NOT NULL,
  `public_id` varchar(36) NOT NULL,
  `tenant_id` int(10) UNSIGNED NOT NULL,
  `user_id` int(10) UNSIGNED DEFAULT NULL,
  `title` varchar(255) NOT NULL,
  `message` text NOT NULL,
  `channel` varchar(50) NOT NULL DEFAULT 'internal',
  `source` varchar(100) NOT NULL DEFAULT 'automation',
  `is_read` tinyint(1) NOT NULL DEFAULT 0,
  `is_dismissed` tinyint(1) NOT NULL DEFAULT 0,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `scheduled_at` datetime DEFAULT NULL,
  `read_at` datetime DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `openproject_bug_reports`
--

CREATE TABLE `openproject_bug_reports` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `reporter_user_id` int(11) DEFAULT NULL,
  `reporter_name` varchar(255) DEFAULT NULL,
  `reporter_email` varchar(255) DEFAULT NULL,
  `title` varchar(500) NOT NULL,
  `description` mediumtext NOT NULL,
  `attachments` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL COMMENT 'Staged file metadata: [{filename,mime,path,size}]' CHECK (json_valid(`attachments`)),
  `status` enum('queued','processing','submitted','failed','skipped') NOT NULL DEFAULT 'queued',
  `work_package_id` int(11) DEFAULT NULL COMMENT 'OpenProject work package id once created',
  `attempts` int(10) UNSIGNED NOT NULL DEFAULT 0,
  `request_payload` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`request_payload`)),
  `response_status` int(11) DEFAULT NULL,
  `response_body` mediumtext DEFAULT NULL,
  `error_message` text DEFAULT NULL,
  `queued_at` datetime NOT NULL,
  `last_attempt_at` datetime DEFAULT NULL,
  `submitted_at` datetime DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `roles`
--

CREATE TABLE `roles` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `name` varchar(100) NOT NULL,
  `permissions` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`permissions`)),
  `created_at` timestamp NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `staff`
--

CREATE TABLE `staff` (
  `id` int(11) NOT NULL,
  `public_id` char(36) DEFAULT NULL,
  `name` varchar(255) NOT NULL,
  `email` varchar(255) NOT NULL,
  `password_hash` varchar(255) NOT NULL,
  `role` varchar(50) NOT NULL DEFAULT 'admin',
  `is_active` tinyint(1) DEFAULT 1,
  `last_login_at` timestamp NULL DEFAULT NULL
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
  `public_id` char(36) NOT NULL,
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
-- Table structure for table `ui_layouts`
--

CREATE TABLE `ui_layouts` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `role_id` int(11) DEFAULT NULL,
  `placement_type` varchar(30) NOT NULL DEFAULT 'dashboard_widget',
  `data_source_public_id` char(36) DEFAULT NULL,
  `menu_config` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`menu_config`)),
  `layout_config` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`layout_config`)),
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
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
  ADD UNIQUE KEY `unique_admin_users_public_id` (`public_id`),
  ADD KEY `idx_admin_users_tenant` (`tenant_id`),
  ADD KEY `idx_admin_users_role` (`role_id`),
  ADD KEY `idx_admin_users_territory` (`territory_id`),
  ADD KEY `idx_admin_users_saml_id` (`saml_id`);

--
-- Indexes for table `admin_user_company_mappings`
--
ALTER TABLE `admin_user_company_mappings`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_user_company` (`admin_user_id`,`company_id`),
  ADD KEY `idx_aucm_user` (`admin_user_id`),
  ADD KEY `idx_aucm_company` (`company_id`);

--
-- Indexes for table `audit_logs`
--
ALTER TABLE `audit_logs`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_audit_logs_tenant` (`tenant_id`),
  ADD KEY `idx_audit_logs_user` (`user_id`),
  ADD KEY `idx_audit_logs_table` (`table_affected`);

--
-- Indexes for table `companies`
--
ALTER TABLE `companies`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uk_companies_tenant_slug` (`tenant_id`,`slug`),
  ADD UNIQUE KEY `uq_companies_public_id` (`public_id`),
  ADD KEY `idx_companies_tenant` (`tenant_id`);

--
-- Indexes for table `company_attribute_values`
--
ALTER TABLE `company_attribute_values`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_company_attribute` (`company_id`,`attribute_id`),
  ADD UNIQUE KEY `uq_company_attribute_values_public_id` (`public_id`),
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
  ADD UNIQUE KEY `uq_custom_attributes_public_id` (`public_id`),
  ADD KEY `company_id` (`company_id`);

--
-- Indexes for table `email_outbox`
--
ALTER TABLE `email_outbox`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_worker_queue` (`status`,`next_retry_at`),
  ADD KEY `idx_purge_cleanup` (`status`,`updated_at`);

--
-- Indexes for table `field_security_matrices`
--
ALTER TABLE `field_security_matrices`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_fsm_public_id` (`public_id`),
  ADD KEY `idx_fsm_tenant` (`tenant_id`),
  ADD KEY `idx_fsm_role` (`role_id`);

--
-- Indexes for table `integration_settings`
--
ALTER TABLE `integration_settings`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_integration_settings_public_id` (`public_id`),
  ADD UNIQUE KEY `unique_integration_settings_tenant_provider_page` (`tenant_id`,`provider`,`page_id`),
  ADD KEY `idx_integration_settings_tenant` (`tenant_id`),
  ADD KEY `idx_integration_settings_company` (`company_id`);

--
-- Indexes for table `notifications`
--
ALTER TABLE `notifications`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `public_id` (`public_id`),
  ADD KEY `idx_notifications_tenant` (`tenant_id`),
  ADD KEY `idx_notifications_user` (`user_id`),
  ADD KEY `idx_notifications_unread` (`tenant_id`,`user_id`,`is_read`),
  ADD KEY `idx_notifications_dismissed` (`tenant_id`,`user_id`,`is_dismissed`),
  ADD KEY `idx_notifications_scheduled` (`tenant_id`,`user_id`,`scheduled_at`);

--
-- Indexes for table `openproject_bug_reports`
--
ALTER TABLE `openproject_bug_reports`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_openproject_bug_reports_public_id` (`public_id`),
  ADD KEY `idx_openproject_bug_reports_tenant_status` (`tenant_id`,`status`),
  ADD KEY `idx_openproject_bug_reports_reporter` (`reporter_user_id`);

--
-- Indexes for table `roles`
--
ALTER TABLE `roles`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_roles_public_id` (`public_id`),
  ADD KEY `idx_roles_tenant` (`tenant_id`);

--
-- Indexes for table `staff`
--
ALTER TABLE `staff`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_staff_email` (`email`),
  ADD UNIQUE KEY `unique_staff_public_id` (`public_id`);

--
-- Indexes for table `tenants`
--
ALTER TABLE `tenants`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uk_tenants_slug` (`slug`),
  ADD UNIQUE KEY `uq_tenants_public_id` (`public_id`);

--
-- Indexes for table `tenant_languages`
--
ALTER TABLE `tenant_languages`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_tenant_language` (`company_id`,`language_code`),
  ADD UNIQUE KEY `uq_tenant_languages_public_id` (`public_id`);

--
-- Indexes for table `tenant_system_links`
--
ALTER TABLE `tenant_system_links`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_tenant_system_links` (`tenant_id`,`system`),
  ADD UNIQUE KEY `uq_tenant_system_links_public_id` (`public_id`),
  ADD KEY `idx_tenant` (`tenant_id`);

--
-- Indexes for table `tenant_user_map`
--
ALTER TABLE `tenant_user_map`
  ADD PRIMARY KEY (`admin_user_id`,`tenant_id`),
  ADD KEY `idx_tum_tenant` (`tenant_id`);

--
-- Indexes for table `ui_layouts`
--
ALTER TABLE `ui_layouts`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_ui_layouts_public_id` (`public_id`),
  ADD KEY `idx_ui_layouts_tenant` (`tenant_id`),
  ADD KEY `idx_ui_layouts_role` (`role_id`),
  ADD KEY `idx_ui_layouts_placement` (`placement_type`);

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
-- AUTO_INCREMENT for table `admin_user_company_mappings`
--
ALTER TABLE `admin_user_company_mappings`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `audit_logs`
--
ALTER TABLE `audit_logs`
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
-- AUTO_INCREMENT for table `field_security_matrices`
--
ALTER TABLE `field_security_matrices`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `integration_settings`
--
ALTER TABLE `integration_settings`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `notifications`
--
ALTER TABLE `notifications`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `openproject_bug_reports`
--
ALTER TABLE `openproject_bug_reports`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `roles`
--
ALTER TABLE `roles`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `staff`
--
ALTER TABLE `staff`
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
-- AUTO_INCREMENT for table `ui_layouts`
--
ALTER TABLE `ui_layouts`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- Constraints for dumped tables
--

--
-- Constraints for table `tenant_system_links`
--
ALTER TABLE `tenant_system_links`
  ADD CONSTRAINT `fk_tsl_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE;
--
-- Database: `finance`
--
CREATE DATABASE IF NOT EXISTS `finance` DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_uca1400_ai_ci;
USE `finance`;

-- --------------------------------------------------------

--
-- Table structure for table `admin_users`
--

CREATE TABLE `admin_users` (
  `id` int(11) NOT NULL,
  `name` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `email` varchar(255) NOT NULL,
  `password_hash` varchar(255) NOT NULL,
  `role` enum('Super Admin','Admin','Member','','AR Officer','IT Auditor') NOT NULL DEFAULT 'Admin',
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `last_login_at` datetime DEFAULT NULL,
  `set_password_token` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `ai_generation_tasks`
--

CREATE TABLE `ai_generation_tasks` (
  `id` int(10) UNSIGNED NOT NULL,
  `public_id` char(36) NOT NULL,
  `task_type` enum('AR_REMINDER','MA_RENEWAL') NOT NULL DEFAULT 'AR_REMINDER',
  `invoice_id` int(10) UNSIGNED DEFAULT NULL,
  `contract_id` int(10) UNSIGNED DEFAULT NULL,
  `customer_id` int(10) UNSIGNED NOT NULL,
  `ai_tone` varchar(20) NOT NULL DEFAULT 'POLITE',
  `email_recipient` varchar(255) NOT NULL,
  `subject` varchar(500) NOT NULL,
  `draft_body_html` mediumtext NOT NULL,
  `edited_body_html` mediumtext DEFAULT NULL,
  `status` enum('DRAFT','READY','SENT','DEFERRED','CANCELLED') NOT NULL DEFAULT 'DRAFT',
  `generated_at` datetime NOT NULL DEFAULT current_timestamp(),
  `sent_at` datetime DEFAULT NULL,
  `sent_by` int(10) UNSIGNED DEFAULT NULL,
  `email_outbox_id` int(10) UNSIGNED DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `ai_tone_levels`
--

CREATE TABLE `ai_tone_levels` (
  `id` int(10) UNSIGNED NOT NULL,
  `code` varchar(50) NOT NULL COMMENT 'POLITE, LEGAL, CUSTOM_XXXXXX …',
  `name_th` varchar(150) NOT NULL,
  `description` varchar(255) DEFAULT NULL,
  `greeting` text DEFAULT NULL COMMENT 'คำขึ้นต้น — รองรับตัวแปร {CUSTOMER_NAME}',
  `request_phrase` text DEFAULT NULL COMMENT 'ประโยคขอความร่วมมือ — NULL = ใช้ข้อความตามอายุหนี้อัตโนมัติ',
  `closing` text DEFAULT NULL COMMENT 'คำลงท้ายจดหมาย',
  `is_builtin` tinyint(1) NOT NULL DEFAULT 0,
  `sort_order` int(11) NOT NULL DEFAULT 100,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `ar_audit_logs`
--

CREATE TABLE `ar_audit_logs` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `public_id` char(36) DEFAULT NULL,
  `actor_admin_user_id` int(10) UNSIGNED NOT NULL,
  `actor_name` varchar(255) NOT NULL,
  `actor_role` varchar(50) NOT NULL,
  `action` varchar(50) NOT NULL,
  `target_entity_type` varchar(50) NOT NULL,
  `target_entity_id` int(10) UNSIGNED DEFAULT NULL,
  `target_public_id` char(36) DEFAULT NULL,
  `detail` mediumtext DEFAULT NULL,
  `ip_address` varchar(45) DEFAULT NULL,
  `prev_hash` char(64) DEFAULT NULL,
  `current_hash` char(64) DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `ar_audit_log_chain_state`
--

CREATE TABLE `ar_audit_log_chain_state` (
  `id` tinyint(3) UNSIGNED NOT NULL DEFAULT 1,
  `last_hash` char(64) NOT NULL,
  `last_verified_at` datetime DEFAULT NULL,
  `last_verify_status` varchar(20) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `ar_email_log`
--

CREATE TABLE `ar_email_log` (
  `id` int(10) UNSIGNED NOT NULL,
  `public_id` char(36) DEFAULT NULL,
  `ai_task_id` int(10) UNSIGNED NOT NULL,
  `invoice_id` int(10) UNSIGNED DEFAULT NULL,
  `contract_id` int(10) UNSIGNED DEFAULT NULL,
  `customer_id` int(10) UNSIGNED NOT NULL,
  `email_outbox_id` int(10) UNSIGNED DEFAULT NULL,
  `recipient` varchar(255) NOT NULL,
  `subject` varchar(500) NOT NULL,
  `sent_by` int(10) UNSIGNED NOT NULL,
  `sent_at` datetime NOT NULL DEFAULT current_timestamp(),
  `send_batch_id` char(36) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `cashcard`
--

CREATE TABLE `cashcard` (
  `id` int(10) UNSIGNED NOT NULL,
  `job_id` int(10) UNSIGNED NOT NULL,
  `ownerid` smallint(5) UNSIGNED NOT NULL,
  `kioskid` mediumint(8) UNSIGNED NOT NULL,
  `mobile` varchar(10) NOT NULL,
  `type` int(11) NOT NULL,
  `amount` double NOT NULL,
  `fee` double NOT NULL,
  `commission` double NOT NULL,
  `status` tinyint(4) NOT NULL,
  `detail` varchar(255) NOT NULL,
  `inputtime` int(10) UNSIGNED NOT NULL,
  `finishtime` int(10) UNSIGNED NOT NULL,
  `lastupdate` int(10) UNSIGNED NOT NULL,
  `staffid` int(10) UNSIGNED NOT NULL
) ENGINE=MyISAM DEFAULT CHARSET=tis620 COLLATE=tis620_thai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `companies`
--

CREATE TABLE `companies` (
  `id` int(11) NOT NULL,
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
-- Table structure for table `contract_edit_requests`
--

CREATE TABLE `contract_edit_requests` (
  `id` int(10) UNSIGNED NOT NULL,
  `public_id` char(36) NOT NULL,
  `contract_id` int(10) UNSIGNED NOT NULL,
  `requested_by` int(10) UNSIGNED NOT NULL,
  `field_name` varchar(50) NOT NULL,
  `old_value` varchar(255) DEFAULT NULL,
  `new_value` varchar(255) NOT NULL,
  `reason` text NOT NULL,
  `status` enum('PENDING','APPROVED','REJECTED') NOT NULL DEFAULT 'PENDING',
  `approved_by` int(10) UNSIGNED DEFAULT NULL,
  `approved_at` datetime DEFAULT NULL,
  `rejection_reason` varchar(500) DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `customers`
--

CREATE TABLE `customers` (
  `id` int(10) UNSIGNED NOT NULL,
  `public_id` char(36) NOT NULL,
  `customer_code` varchar(50) NOT NULL,
  `company_name` varchar(255) NOT NULL,
  `tax_id` varchar(20) DEFAULT NULL,
  `telephone` varchar(50) DEFAULT NULL,
  `email` varchar(255) DEFAULT NULL,
  `address` text DEFAULT NULL,
  `credit_limit` decimal(14,2) NOT NULL DEFAULT 0.00,
  `credit_term_days` smallint(5) UNSIGNED NOT NULL DEFAULT 30,
  `tone_override` varchar(50) NOT NULL DEFAULT 'POLITE',
  `status` enum('ACTIVE','INACTIVE') NOT NULL DEFAULT 'ACTIVE',
  `created_by` int(10) UNSIGNED DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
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
  `id` int(10) UNSIGNED NOT NULL,
  `recipient` varchar(255) NOT NULL,
  `subject` varchar(500) NOT NULL,
  `body` mediumtext NOT NULL,
  `status` varchar(20) NOT NULL DEFAULT 'new',
  `retry_count` int(10) UNSIGNED NOT NULL DEFAULT 0,
  `next_retry_at` datetime DEFAULT NULL,
  `error_message` text DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `invoices`
--

CREATE TABLE `invoices` (
  `id` int(10) UNSIGNED NOT NULL,
  `public_id` char(36) NOT NULL,
  `customer_id` int(10) UNSIGNED NOT NULL,
  `invoice_number` varchar(50) NOT NULL,
  `due_date` date NOT NULL,
  `outstanding_amount` decimal(14,2) NOT NULL,
  `amount_paid` decimal(14,2) NOT NULL DEFAULT 0.00,
  `status` enum('UNPAID','PARTIALLY_PAID','PAID','DEFERRED','CANCELLED') NOT NULL DEFAULT 'UNPAID',
  `deferred_until` date DEFAULT NULL,
  `defer_reason` varchar(500) DEFAULT NULL,
  `payment_slip_path` varchar(512) DEFAULT NULL,
  `paid_at` datetime DEFAULT NULL,
  `recorded_by` int(10) UNSIGNED DEFAULT NULL,
  `created_by` int(10) UNSIGNED DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `ma_contracts`
--

CREATE TABLE `ma_contracts` (
  `id` int(10) UNSIGNED NOT NULL,
  `public_id` char(36) NOT NULL,
  `customer_id` int(10) UNSIGNED NOT NULL,
  `contract_code` varchar(50) NOT NULL,
  `contract_value` decimal(14,2) NOT NULL DEFAULT 0.00,
  `start_date` date NOT NULL,
  `end_date` date NOT NULL,
  `file_path` varchar(512) NOT NULL,
  `original_filename` varchar(255) DEFAULT NULL,
  `file_size_bytes` int(10) UNSIGNED DEFAULT NULL,
  `status` enum('ACTIVE','EXPIRED','TERMINATED') NOT NULL DEFAULT 'ACTIVE',
  `uploaded_by` int(10) UNSIGNED DEFAULT NULL,
  `uploaded_at` datetime NOT NULL DEFAULT current_timestamp(),
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `ma_contract_files`
--

CREATE TABLE `ma_contract_files` (
  `id` int(10) UNSIGNED NOT NULL,
  `public_id` char(36) NOT NULL,
  `contract_id` int(10) UNSIGNED NOT NULL,
  `file_path` varchar(512) NOT NULL,
  `original_filename` varchar(255) DEFAULT NULL,
  `file_size_bytes` int(10) UNSIGNED DEFAULT NULL,
  `is_primary` tinyint(1) NOT NULL DEFAULT 0,
  `uploaded_by` int(10) UNSIGNED DEFAULT NULL,
  `uploaded_at` datetime NOT NULL DEFAULT current_timestamp(),
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `openproject_bug_reports`
--

CREATE TABLE `openproject_bug_reports` (
  `id` int(10) UNSIGNED NOT NULL,
  `public_id` char(36) NOT NULL,
  `reporter_admin_user_id` int(10) UNSIGNED NOT NULL,
  `reporter_name` varchar(255) NOT NULL DEFAULT '',
  `reporter_email` varchar(255) NOT NULL DEFAULT '',
  `title` varchar(500) NOT NULL,
  `description` mediumtext DEFAULT NULL,
  `attachments` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`attachments`)),
  `work_package_id` int(11) DEFAULT NULL,
  `status` enum('queued','processing','submitted','failed') NOT NULL DEFAULT 'queued',
  `attempts` tinyint(3) UNSIGNED NOT NULL DEFAULT 0,
  `error_message` text DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `queued_at` datetime DEFAULT NULL,
  `processed_at` datetime DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `reconciliation_jobs`
--

CREATE TABLE `reconciliation_jobs` (
  `id` int(10) UNSIGNED NOT NULL,
  `file_path` varchar(512) NOT NULL,
  `status` enum('pending','processing','completed','failed') NOT NULL DEFAULT 'pending',
  `total_rows` int(10) UNSIGNED NOT NULL DEFAULT 0,
  `processed_rows` int(10) UNSIGNED NOT NULL DEFAULT 0,
  `error_message` text DEFAULT NULL,
  `created_at` datetime NOT NULL,
  `updated_at` datetime NOT NULL,
  `status_message` varchar(255) DEFAULT NULL,
  `provider` varchar(32) NOT NULL DEFAULT 'truewallet'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `reconciliation_results`
--

CREATE TABLE `reconciliation_results` (
  `id` int(10) UNSIGNED NOT NULL,
  `job_id` int(10) UNSIGNED NOT NULL,
  `type` enum('matched','missing_in_db','discrepancy') NOT NULL,
  `csv_tx_id` varchar(64) NOT NULL,
  `mobile` decimal(10,0) UNSIGNED ZEROFILL NOT NULL,
  `amount` double NOT NULL,
  `csv_date` varchar(32) NOT NULL,
  `db_topup_id` int(10) UNSIGNED DEFAULT NULL,
  `db_finishtime` int(10) UNSIGNED DEFAULT NULL,
  `time_skew_seconds` int(11) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `retention_bonds`
--

CREATE TABLE `retention_bonds` (
  `id` int(10) UNSIGNED NOT NULL,
  `public_id` char(36) NOT NULL,
  `customer_id` int(10) UNSIGNED NOT NULL,
  `contract_code` varchar(50) NOT NULL,
  `project_name` varchar(255) NOT NULL,
  `retention_amount` decimal(14,2) NOT NULL DEFAULT 0.00,
  `due_date` date NOT NULL,
  `file_path` varchar(512) DEFAULT NULL,
  `original_filename` varchar(255) DEFAULT NULL,
  `status` enum('PENDING','SUBMITTED','DEFERRED','REFUNDED') NOT NULL DEFAULT 'PENDING',
  `deferred_until` date DEFAULT NULL,
  `defer_reason` varchar(500) DEFAULT NULL,
  `received_amount` decimal(14,2) DEFAULT NULL,
  `bank_ref` varchar(100) DEFAULT NULL,
  `refunded_at` datetime DEFAULT NULL,
  `created_by` int(10) UNSIGNED DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `retention_bond_files`
--

CREATE TABLE `retention_bond_files` (
  `id` int(10) UNSIGNED NOT NULL,
  `public_id` char(36) NOT NULL,
  `bond_id` int(10) UNSIGNED NOT NULL,
  `file_path` varchar(512) NOT NULL,
  `original_filename` varchar(255) DEFAULT NULL,
  `file_size_bytes` int(10) UNSIGNED DEFAULT NULL,
  `is_primary` tinyint(1) NOT NULL DEFAULT 0,
  `uploaded_by` int(10) UNSIGNED DEFAULT NULL,
  `uploaded_at` datetime NOT NULL DEFAULT current_timestamp(),
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `staging_truewallet`
--

CREATE TABLE `staging_truewallet` (
  `job_id` int(10) UNSIGNED NOT NULL,
  `trxdate` varchar(32) DEFAULT NULL,
  `transaction` varchar(64) DEFAULT NULL,
  `method` varchar(32) DEFAULT NULL,
  `nationality_id` varchar(32) DEFAULT NULL,
  `country_code` varchar(32) DEFAULT NULL,
  `cpgtrans` varchar(64) DEFAULT NULL,
  `merchant_id` varchar(64) DEFAULT NULL,
  `amount` double DEFAULT NULL,
  `service_channel` varchar(32) DEFAULT NULL,
  `status` varchar(32) DEFAULT NULL,
  `caller_status` varchar(32) DEFAULT NULL,
  `approval_code` varchar(64) DEFAULT NULL,
  `ref1` varchar(32) DEFAULT NULL,
  `ref2` varchar(32) DEFAULT NULL,
  `metadata_ref1` varchar(64) DEFAULT NULL,
  `reconciled_status` varchar(32) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `system_configurations`
--

CREATE TABLE `system_configurations` (
  `id` int(10) UNSIGNED NOT NULL,
  `config_key` varchar(100) NOT NULL,
  `config_value` text DEFAULT NULL,
  `updated_by` int(10) UNSIGNED DEFAULT NULL,
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `topup`
--

CREATE TABLE `topup` (
  `id` int(10) UNSIGNED NOT NULL,
  `job_id` int(10) UNSIGNED DEFAULT NULL,
  `kioskid` mediumint(8) UNSIGNED NOT NULL,
  `ownerid` smallint(5) UNSIGNED NOT NULL,
  `mobile` varchar(10) CHARACTER SET ascii COLLATE ascii_general_ci NOT NULL,
  `type` smallint(5) UNSIGNED NOT NULL,
  `amount` double NOT NULL,
  `fee` double NOT NULL,
  `commission` double NOT NULL,
  `status` tinyint(4) NOT NULL,
  `trigger_topup_id` int(10) UNSIGNED NOT NULL,
  `inputtime` int(10) UNSIGNED NOT NULL,
  `finishtime` int(10) UNSIGNED NOT NULL,
  `lastupdate` int(10) UNSIGNED NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

--
-- Indexes for dumped tables
--

--
-- Indexes for table `admin_users`
--
ALTER TABLE `admin_users`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `email` (`email`);

--
-- Indexes for table `ai_generation_tasks`
--
ALTER TABLE `ai_generation_tasks`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uniq_ai_generation_tasks_public_id` (`public_id`),
  ADD KEY `idx_ai_generation_tasks_invoice_id` (`invoice_id`),
  ADD KEY `idx_ai_generation_tasks_customer_id` (`customer_id`),
  ADD KEY `idx_ai_generation_tasks_status` (`status`),
  ADD KEY `idx_ai_generation_tasks_contract_id` (`contract_id`),
  ADD KEY `idx_ai_generation_tasks_task_type` (`task_type`);

--
-- Indexes for table `ai_tone_levels`
--
ALTER TABLE `ai_tone_levels`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uniq_ai_tone_levels_code` (`code`);

--
-- Indexes for table `ar_audit_logs`
--
ALTER TABLE `ar_audit_logs`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uniq_ar_audit_logs_public_id` (`public_id`),
  ADD KEY `idx_ar_audit_logs_action` (`action`),
  ADD KEY `idx_ar_audit_logs_target` (`target_entity_type`,`target_entity_id`),
  ADD KEY `idx_ar_audit_logs_created_at` (`created_at`),
  ADD KEY `idx_ar_audit_logs_actor` (`actor_admin_user_id`);

--
-- Indexes for table `ar_audit_log_chain_state`
--
ALTER TABLE `ar_audit_log_chain_state`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `ar_email_log`
--
ALTER TABLE `ar_email_log`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uniq_ar_email_log_public_id` (`public_id`),
  ADD KEY `idx_ar_email_log_ai_task_id` (`ai_task_id`),
  ADD KEY `idx_ar_email_log_invoice_id` (`invoice_id`),
  ADD KEY `idx_ar_email_log_customer_id` (`customer_id`),
  ADD KEY `idx_ar_email_log_send_batch_id` (`send_batch_id`),
  ADD KEY `idx_ar_email_log_contract_id` (`contract_id`);

--
-- Indexes for table `cashcard`
--
ALTER TABLE `cashcard`
  ADD PRIMARY KEY (`id`),
  ADD KEY `kioskid` (`kioskid`),
  ADD KEY `status` (`status`),
  ADD KEY `idx_mobile` (`mobile`);

--
-- Indexes for table `companies`
--
ALTER TABLE `companies`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `slug` (`slug`);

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
-- Indexes for table `contract_edit_requests`
--
ALTER TABLE `contract_edit_requests`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uniq_contract_edit_requests_public_id` (`public_id`),
  ADD KEY `idx_contract_edit_requests_contract_id` (`contract_id`),
  ADD KEY `idx_contract_edit_requests_status` (`status`);

--
-- Indexes for table `customers`
--
ALTER TABLE `customers`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uniq_customers_public_id` (`public_id`),
  ADD UNIQUE KEY `uniq_customers_customer_code` (`customer_code`),
  ADD KEY `idx_customers_company_name` (`company_name`),
  ADD KEY `idx_customers_status` (`status`);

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
  ADD KEY `idx_email_outbox_status_retry` (`status`,`next_retry_at`);

--
-- Indexes for table `invoices`
--
ALTER TABLE `invoices`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uniq_invoices_public_id` (`public_id`),
  ADD UNIQUE KEY `uniq_invoices_invoice_number` (`invoice_number`),
  ADD KEY `idx_invoices_customer_id` (`customer_id`),
  ADD KEY `idx_invoices_status` (`status`),
  ADD KEY `idx_invoices_due_date` (`due_date`);

--
-- Indexes for table `ma_contracts`
--
ALTER TABLE `ma_contracts`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uniq_ma_contracts_public_id` (`public_id`),
  ADD UNIQUE KEY `uniq_ma_contracts_contract_code` (`contract_code`),
  ADD KEY `idx_ma_contracts_customer_id` (`customer_id`),
  ADD KEY `idx_ma_contracts_end_date` (`end_date`),
  ADD KEY `idx_ma_contracts_status` (`status`);

--
-- Indexes for table `ma_contract_files`
--
ALTER TABLE `ma_contract_files`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uniq_ma_contract_files_public_id` (`public_id`),
  ADD KEY `idx_ma_contract_files_contract_id` (`contract_id`);

--
-- Indexes for table `openproject_bug_reports`
--
ALTER TABLE `openproject_bug_reports`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_obr_public_id` (`public_id`),
  ADD KEY `idx_obr_status` (`status`),
  ADD KEY `idx_obr_wp` (`work_package_id`);

--
-- Indexes for table `reconciliation_jobs`
--
ALTER TABLE `reconciliation_jobs`
  ADD PRIMARY KEY (`id`);

--
-- Indexes for table `reconciliation_results`
--
ALTER TABLE `reconciliation_results`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uniq_csv_job_topup` (`job_id`,`db_topup_id`) USING BTREE,
  ADD KEY `idx_job_type` (`job_id`,`type`);

--
-- Indexes for table `retention_bonds`
--
ALTER TABLE `retention_bonds`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uniq_retention_bonds_public_id` (`public_id`),
  ADD UNIQUE KEY `uniq_retention_bonds_contract_code` (`contract_code`),
  ADD KEY `idx_retention_bonds_customer_id` (`customer_id`),
  ADD KEY `idx_retention_bonds_due_date` (`due_date`),
  ADD KEY `idx_retention_bonds_status` (`status`);

--
-- Indexes for table `retention_bond_files`
--
ALTER TABLE `retention_bond_files`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uniq_retention_bond_files_public_id` (`public_id`),
  ADD KEY `idx_retention_bond_files_bond_id` (`bond_id`);

--
-- Indexes for table `staging_truewallet`
--
ALTER TABLE `staging_truewallet`
  ADD KEY `idx_job_id` (`job_id`);

--
-- Indexes for table `system_configurations`
--
ALTER TABLE `system_configurations`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uniq_system_configurations_key` (`config_key`);

--
-- Indexes for table `topup`
--
ALTER TABLE `topup`
  ADD PRIMARY KEY (`id`);

--
-- AUTO_INCREMENT for dumped tables
--

--
-- AUTO_INCREMENT for table `admin_users`
--
ALTER TABLE `admin_users`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `ai_generation_tasks`
--
ALTER TABLE `ai_generation_tasks`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `ai_tone_levels`
--
ALTER TABLE `ai_tone_levels`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `ar_audit_logs`
--
ALTER TABLE `ar_audit_logs`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `ar_email_log`
--
ALTER TABLE `ar_email_log`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `cashcard`
--
ALTER TABLE `cashcard`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT;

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
-- AUTO_INCREMENT for table `contract_edit_requests`
--
ALTER TABLE `contract_edit_requests`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `customers`
--
ALTER TABLE `customers`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `custom_attributes`
--
ALTER TABLE `custom_attributes`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `email_outbox`
--
ALTER TABLE `email_outbox`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `invoices`
--
ALTER TABLE `invoices`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `ma_contracts`
--
ALTER TABLE `ma_contracts`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `ma_contract_files`
--
ALTER TABLE `ma_contract_files`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `openproject_bug_reports`
--
ALTER TABLE `openproject_bug_reports`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `reconciliation_jobs`
--
ALTER TABLE `reconciliation_jobs`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `reconciliation_results`
--
ALTER TABLE `reconciliation_results`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `retention_bonds`
--
ALTER TABLE `retention_bonds`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `retention_bond_files`
--
ALTER TABLE `retention_bond_files`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `system_configurations`
--
ALTER TABLE `system_configurations`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT;
--
-- Database: `hr`
--
CREATE DATABASE IF NOT EXISTS `hr` DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_uca1400_ai_ci;
USE `hr`;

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
  `password_hash` varchar(255) NOT NULL,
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
-- Table structure for table `company_holidays`
--

CREATE TABLE `company_holidays` (
  `id` int(11) NOT NULL,
  `company_id` int(11) NOT NULL,
  `holiday_date` date NOT NULL,
  `name` varchar(255) DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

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
-- Table structure for table `employees`
--

CREATE TABLE `employees` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `company_id` int(11) NOT NULL,
  `code` varchar(64) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `first_name` varchar(100) NOT NULL,
  `last_name` varchar(100) NOT NULL,
  `gender` varchar(20) DEFAULT NULL,
  `employment_type` varchar(50) DEFAULT NULL,
  `probation_end_date` date DEFAULT NULL,
  `org_unit_id` int(11) DEFAULT NULL,
  `email` varchar(255) DEFAULT NULL,
  `username` varchar(255) DEFAULT NULL,
  `password_hash` varchar(255) DEFAULT NULL,
  `set_password_token` varchar(255) DEFAULT NULL,
  `last_login_at` datetime DEFAULT NULL,
  `must_change_password` tinyint(1) NOT NULL DEFAULT 0,
  `preferred_language` varchar(10) DEFAULT NULL,
  `phone` varchar(50) DEFAULT NULL,
  `date_of_birth` date DEFAULT NULL,
  `salary` int(10) UNSIGNED NOT NULL COMMENT 'Salary of Employees in cents format'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `employee_attribute_values`
--

CREATE TABLE `employee_attribute_values` (
  `id` int(11) NOT NULL,
  `employee_id` int(11) NOT NULL,
  `attribute_id` int(11) NOT NULL,
  `value` text DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `employee_milestones`
--

CREATE TABLE `employee_milestones` (
  `id` int(11) NOT NULL,
  `company_id` int(11) NOT NULL,
  `employee_id` int(11) NOT NULL,
  `event_type_id` int(11) NOT NULL,
  `event_date` date NOT NULL,
  `description` varchar(255) DEFAULT NULL,
  `metadata` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`metadata`)),
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `integration_settings`
--

CREATE TABLE `integration_settings` (
  `id` int(10) UNSIGNED NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(10) UNSIGNED NOT NULL,
  `provider` varchar(50) NOT NULL,
  `config` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin NOT NULL CHECK (json_valid(`config`)),
  `is_active` tinyint(1) NOT NULL DEFAULT 0,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `job_levels`
--

CREATE TABLE `job_levels` (
  `id` int(10) UNSIGNED NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `company_id` int(10) UNSIGNED DEFAULT NULL,
  `code` varchar(10) NOT NULL,
  `category_id` int(10) UNSIGNED NOT NULL,
  `name` varchar(100) NOT NULL,
  `sort_order` int(11) NOT NULL DEFAULT 0,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `can_approve_leave` tinyint(1) NOT NULL DEFAULT 0,
  `can_request_job_position` tinyint(1) NOT NULL DEFAULT 0,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `company_scope_key` int(10) UNSIGNED GENERATED ALWAYS AS (coalesce(`company_id`,0)) VIRTUAL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `job_level_categories`
--

CREATE TABLE `job_level_categories` (
  `id` int(10) UNSIGNED NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `company_id` int(10) UNSIGNED DEFAULT NULL,
  `name` varchar(100) NOT NULL,
  `sort_order` int(11) NOT NULL DEFAULT 0,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `company_scope_key` int(10) UNSIGNED GENERATED ALWAYS AS (coalesce(`company_id`,0)) VIRTUAL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `job_requests`
--

CREATE TABLE `job_requests` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `company_id` int(11) NOT NULL,
  `employee_id` int(11) NOT NULL,
  `position_id` int(11) DEFAULT NULL,
  `parent_position_id` int(11) DEFAULT NULL,
  `job_title` varchar(150) NOT NULL,
  `job_level` varchar(10) DEFAULT NULL,
  `org_unit_id` int(11) DEFAULT NULL,
  `reason` text DEFAULT NULL,
  `status` varchar(20) NOT NULL DEFAULT 'pending',
  `resolved_at` datetime DEFAULT NULL,
  `resolved_by` int(11) DEFAULT NULL,
  `rejection_reason` text DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `leave_allowance_rules`
--

CREATE TABLE `leave_allowance_rules` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `company_id` int(11) NOT NULL,
  `leave_type_id` int(11) NOT NULL,
  `position_id` int(11) DEFAULT NULL,
  `job_level` varchar(10) DEFAULT NULL,
  `min_tenure_months` int(11) DEFAULT NULL,
  `max_tenure_months` int(11) DEFAULT NULL,
  `allowance_minutes` int(11) NOT NULL DEFAULT 0,
  `priority` int(11) NOT NULL DEFAULT 0,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `leave_balances`
--

CREATE TABLE `leave_balances` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `company_id` int(11) NOT NULL,
  `employee_id` int(11) NOT NULL,
  `leave_type_id` int(11) NOT NULL,
  `year` year(4) NOT NULL,
  `allowance_minutes` int(11) NOT NULL DEFAULT 0,
  `used_minutes` int(11) NOT NULL DEFAULT 0
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `leave_requests`
--

CREATE TABLE `leave_requests` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `company_id` int(11) NOT NULL,
  `employee_id` int(11) NOT NULL,
  `leave_type_id` int(11) NOT NULL,
  `start_date` datetime NOT NULL,
  `end_date` datetime NOT NULL,
  `requested_minutes` int(11) NOT NULL,
  `status` enum('pending','approved','rejected') NOT NULL DEFAULT 'pending',
  `requires_hr_approval` tinyint(1) NOT NULL DEFAULT 0,
  `sla_breached` tinyint(1) NOT NULL DEFAULT 0,
  `is_sandwiched` tinyint(1) NOT NULL DEFAULT 0,
  `is_unpaid` tinyint(1) NOT NULL DEFAULT 0,
  `reason` text DEFAULT NULL,
  `attachment_url` varchar(255) DEFAULT NULL,
  `approved_by` int(11) DEFAULT NULL,
  `approved_by_type` enum('admin','employee') NOT NULL DEFAULT 'admin',
  `manager_approved_by` int(11) DEFAULT NULL,
  `manager_approved_at` datetime DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `leave_types`
--

CREATE TABLE `leave_types` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `company_id` int(11) NOT NULL,
  `name` varchar(100) NOT NULL,
  `default_allowance_minutes` int(11) NOT NULL DEFAULT 0,
  `workday_hours` decimal(4,2) NOT NULL DEFAULT 8.00,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `is_toil` tinyint(1) NOT NULL DEFAULT 0,
  `year_end_mode` enum('carry_forward','reset') NOT NULL DEFAULT 'reset',
  `allow_hourly` tinyint(1) NOT NULL DEFAULT 1,
  `allow_whole_day` tinyint(1) NOT NULL DEFAULT 1,
  `allow_multi_day` tinyint(1) NOT NULL DEFAULT 1,
  `min_advance_days` int(10) UNSIGNED NOT NULL DEFAULT 0,
  `max_retroactive_workdays` int(10) UNSIGNED DEFAULT NULL,
  `retro_exceed_action` varchar(10) NOT NULL DEFAULT 'flag',
  `attachment_required_days` decimal(5,2) DEFAULT NULL,
  `attachment_enabled` tinyint(1) NOT NULL DEFAULT 1,
  `sandwich_warning` tinyint(1) NOT NULL DEFAULT 0,
  `probation_exceed_mode` varchar(10) NOT NULL DEFAULT 'block'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `matrix_connections`
--

CREATE TABLE `matrix_connections` (
  `id` int(11) NOT NULL,
  `company_id` int(11) NOT NULL,
  `from_position_id` int(11) NOT NULL,
  `to_position_id` int(11) NOT NULL,
  `connection_label` varchar(100) DEFAULT 'Dotted Line'
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `milestone_event_types`
--

CREATE TABLE `milestone_event_types` (
  `id` int(11) NOT NULL,
  `company_id` int(11) DEFAULT NULL,
  `name` varchar(100) NOT NULL,
  `name_th` varchar(100) DEFAULT NULL,
  `color_tag` varchar(50) DEFAULT NULL,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `openproject_bug_reports`
--

CREATE TABLE `openproject_bug_reports` (
  `id` int(10) UNSIGNED NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(10) UNSIGNED NOT NULL,
  `reporter_user_id` int(10) UNSIGNED NOT NULL,
  `reporter_name` varchar(255) NOT NULL DEFAULT '',
  `reporter_email` varchar(255) NOT NULL DEFAULT '',
  `title` varchar(500) NOT NULL,
  `description` mediumtext DEFAULT NULL,
  `attachments` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`attachments`)),
  `work_package_id` int(11) DEFAULT NULL,
  `status` enum('queued','processing','submitted','failed') NOT NULL DEFAULT 'queued',
  `attempts` tinyint(3) UNSIGNED NOT NULL DEFAULT 0,
  `error_message` text DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `queued_at` datetime DEFAULT NULL,
  `processed_at` datetime DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `org_units`
--

CREATE TABLE `org_units` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `company_id` int(11) NOT NULL,
  `parent_id` int(11) DEFAULT NULL,
  `type` enum('line_of_work','division','department') NOT NULL,
  `name` varchar(100) NOT NULL,
  `sort_order` int(11) NOT NULL DEFAULT 0,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `overtime_policies`
--

CREATE TABLE `overtime_policies` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `company_id` int(11) NOT NULL,
  `name` varchar(100) NOT NULL,
  `multiplier` decimal(4,2) NOT NULL DEFAULT 1.00,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `overtime_requests`
--

CREATE TABLE `overtime_requests` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `company_id` int(11) NOT NULL,
  `employee_id` int(11) NOT NULL,
  `start_time` datetime NOT NULL,
  `end_time` datetime NOT NULL,
  `overtime_policy_id` int(11) NOT NULL,
  `worked_minutes` int(11) NOT NULL,
  `compensation_type` enum('payout','toil') NOT NULL DEFAULT 'payout',
  `status` enum('pending','approved','rejected') NOT NULL DEFAULT 'pending',
  `reason` text DEFAULT NULL,
  `approved_by` int(11) DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `positions`
--

CREATE TABLE `positions` (
  `id` int(11) NOT NULL,
  `company_id` int(11) NOT NULL,
  `parent_position_id` int(11) DEFAULT NULL,
  `job_title` varchar(100) NOT NULL,
  `department` varchar(100) DEFAULT NULL,
  `org_unit_id` int(11) DEFAULT NULL,
  `job_level` varchar(10) DEFAULT NULL,
  `is_approved` tinyint(1) NOT NULL DEFAULT 0
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `position_approvals`
--

CREATE TABLE `position_approvals` (
  `id` int(11) NOT NULL,
  `position_id` int(11) NOT NULL,
  `admin_user_id` int(11) NOT NULL,
  `approved_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `position_assignments`
--

CREATE TABLE `position_assignments` (
  `id` int(11) NOT NULL,
  `employee_id` int(11) NOT NULL,
  `position_id` int(11) NOT NULL,
  `start_date` date NOT NULL,
  `end_date` date DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `position_attribute_values`
--

CREATE TABLE `position_attribute_values` (
  `id` int(11) NOT NULL,
  `position_id` int(11) NOT NULL,
  `attribute_id` int(11) NOT NULL,
  `value` text DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `tenants`
--

CREATE TABLE `tenants` (
  `id` int(11) NOT NULL,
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
-- Table structure for table `translations`
--

CREATE TABLE `translations` (
  `id` bigint(20) NOT NULL,
  `company_id` int(11) NOT NULL,
  `language_code` varchar(10) NOT NULL,
  `target_table` varchar(64) NOT NULL,
  `target_column` varchar(64) NOT NULL,
  `target_id` int(11) NOT NULL,
  `translation_value` text NOT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `updated_at` datetime NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `users`
--

CREATE TABLE `users` (
  `id` bigint(20) NOT NULL,
  `name` varchar(255) CHARACTER SET latin1 COLLATE latin1_swedish_ci NOT NULL,
  `email` varchar(255) CHARACTER SET latin1 COLLATE latin1_swedish_ci NOT NULL,
  `password_hash` varchar(255) CHARACTER SET latin1 COLLATE latin1_swedish_ci NOT NULL,
  `role` enum('admin','agency_marketer','client') CHARACTER SET latin1 COLLATE latin1_swedish_ci DEFAULT 'agency_marketer',
  `created_at` timestamp NULL DEFAULT current_timestamp()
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
-- Indexes for table `company_holidays`
--
ALTER TABLE `company_holidays`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_company_holiday` (`company_id`,`holiday_date`),
  ADD KEY `ch_company_idx` (`company_id`);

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
-- Indexes for table `employees`
--
ALTER TABLE `employees`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_public_id` (`public_id`),
  ADD UNIQUE KEY `uq_employees_username` (`username`),
  ADD KEY `company_id` (`company_id`),
  ADD KEY `idx_employees_email` (`email`),
  ADD KEY `employees_org_unit_idx` (`org_unit_id`);

--
-- Indexes for table `employee_attribute_values`
--
ALTER TABLE `employee_attribute_values`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_employee_attribute` (`employee_id`,`attribute_id`),
  ADD KEY `employee_id` (`employee_id`),
  ADD KEY `attribute_id` (`attribute_id`);

--
-- Indexes for table `employee_milestones`
--
ALTER TABLE `employee_milestones`
  ADD PRIMARY KEY (`id`),
  ADD KEY `company_id` (`company_id`),
  ADD KEY `employee_id` (`employee_id`),
  ADD KEY `event_type_id` (`event_type_id`);

--
-- Indexes for table `integration_settings`
--
ALTER TABLE `integration_settings`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_integration_settings` (`tenant_id`,`provider`),
  ADD KEY `idx_integration_settings_tenant` (`tenant_id`);

--
-- Indexes for table `job_levels`
--
ALTER TABLE `job_levels`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uk_job_levels_tenant_scope_code` (`tenant_id`,`company_scope_key`,`code`),
  ADD KEY `idx_job_levels_company` (`company_id`),
  ADD KEY `idx_job_levels_tenant_company` (`tenant_id`,`company_id`),
  ADD KEY `idx_job_levels_category` (`category_id`);

--
-- Indexes for table `job_level_categories`
--
ALTER TABLE `job_level_categories`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uk_jlc_tenant_scope_name` (`tenant_id`,`company_scope_key`,`name`),
  ADD KEY `idx_jlc_tenant_company` (`tenant_id`,`company_id`);

--
-- Indexes for table `job_requests`
--
ALTER TABLE `job_requests`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uk_job_requests_public_id` (`public_id`),
  ADD UNIQUE KEY `uk_job_requests_position` (`position_id`),
  ADD KEY `idx_job_requests_employee` (`employee_id`,`status`),
  ADD KEY `idx_job_requests_company_status` (`company_id`,`status`),
  ADD KEY `fk_job_requests_parent_position` (`parent_position_id`),
  ADD KEY `fk_job_requests_org_unit` (`org_unit_id`),
  ADD KEY `fk_job_requests_resolved_by` (`resolved_by`);

--
-- Indexes for table `leave_allowance_rules`
--
ALTER TABLE `leave_allowance_rules`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_leave_allowance_rules_public_id` (`public_id`),
  ADD KEY `lar_company_idx` (`company_id`),
  ADD KEY `lar_leave_type_idx` (`leave_type_id`),
  ADD KEY `lar_position_idx` (`position_id`);

--
-- Indexes for table `leave_balances`
--
ALTER TABLE `leave_balances`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_public_id` (`public_id`),
  ADD UNIQUE KEY `unique_employee_balance` (`employee_id`,`leave_type_id`,`year`),
  ADD KEY `company_id` (`company_id`),
  ADD KEY `leave_type_id` (`leave_type_id`);

--
-- Indexes for table `leave_requests`
--
ALTER TABLE `leave_requests`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_public_id` (`public_id`),
  ADD KEY `company_id` (`company_id`),
  ADD KEY `employee_id` (`employee_id`),
  ADD KEY `leave_type_id` (`leave_type_id`),
  ADD KEY `approved_by` (`approved_by`);

--
-- Indexes for table `leave_types`
--
ALTER TABLE `leave_types`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_public_id` (`public_id`),
  ADD KEY `company_id` (`company_id`);

--
-- Indexes for table `matrix_connections`
--
ALTER TABLE `matrix_connections`
  ADD PRIMARY KEY (`id`),
  ADD KEY `company_id` (`company_id`),
  ADD KEY `matrix_conn_ibfk_2` (`from_position_id`),
  ADD KEY `matrix_conn_ibfk_3` (`to_position_id`);

--
-- Indexes for table `milestone_event_types`
--
ALTER TABLE `milestone_event_types`
  ADD PRIMARY KEY (`id`),
  ADD KEY `company_id` (`company_id`);

--
-- Indexes for table `openproject_bug_reports`
--
ALTER TABLE `openproject_bug_reports`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_obr_public_id` (`public_id`),
  ADD KEY `idx_obr_status` (`status`),
  ADD KEY `idx_obr_tenant` (`tenant_id`);

--
-- Indexes for table `org_units`
--
ALTER TABLE `org_units`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `org_units_public_id_uq` (`public_id`),
  ADD KEY `org_units_company_idx` (`company_id`),
  ADD KEY `org_units_parent_idx` (`parent_id`);

--
-- Indexes for table `overtime_policies`
--
ALTER TABLE `overtime_policies`
  ADD PRIMARY KEY (`id`),
  ADD KEY `company_id` (`company_id`);

--
-- Indexes for table `overtime_requests`
--
ALTER TABLE `overtime_requests`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_public_id` (`public_id`),
  ADD KEY `company_id` (`company_id`),
  ADD KEY `employee_id` (`employee_id`),
  ADD KEY `overtime_policy_id` (`overtime_policy_id`),
  ADD KEY `approved_by` (`approved_by`);

--
-- Indexes for table `positions`
--
ALTER TABLE `positions`
  ADD PRIMARY KEY (`id`),
  ADD KEY `company_id` (`company_id`),
  ADD KEY `parent_position_id` (`parent_position_id`),
  ADD KEY `positions_org_unit_idx` (`org_unit_id`);

--
-- Indexes for table `position_approvals`
--
ALTER TABLE `position_approvals`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_approval_vote` (`position_id`,`admin_user_id`),
  ADD KEY `position_id` (`position_id`),
  ADD KEY `admin_user_id` (`admin_user_id`);

--
-- Indexes for table `position_assignments`
--
ALTER TABLE `position_assignments`
  ADD PRIMARY KEY (`id`),
  ADD KEY `employee_id` (`employee_id`),
  ADD KEY `position_id` (`position_id`);

--
-- Indexes for table `position_attribute_values`
--
ALTER TABLE `position_attribute_values`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_position_attribute` (`position_id`,`attribute_id`),
  ADD KEY `position_id` (`position_id`),
  ADD KEY `attribute_id` (`attribute_id`);

--
-- Indexes for table `tenants`
--
ALTER TABLE `tenants`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uk_tenants_slug` (`slug`);

--
-- Indexes for table `tenant_languages`
--
ALTER TABLE `tenant_languages`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_tenant_language` (`company_id`,`language_code`);

--
-- Indexes for table `tenant_user_map`
--
ALTER TABLE `tenant_user_map`
  ADD PRIMARY KEY (`admin_user_id`,`tenant_id`),
  ADD KEY `idx_tum_tenant` (`tenant_id`);

--
-- Indexes for table `translations`
--
ALTER TABLE `translations`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_translation_lookup` (`company_id`,`target_table`,`target_column`,`target_id`,`language_code`);

--
-- Indexes for table `users`
--
ALTER TABLE `users`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `email` (`email`);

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
-- AUTO_INCREMENT for table `company_holidays`
--
ALTER TABLE `company_holidays`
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
-- AUTO_INCREMENT for table `employees`
--
ALTER TABLE `employees`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `employee_attribute_values`
--
ALTER TABLE `employee_attribute_values`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `employee_milestones`
--
ALTER TABLE `employee_milestones`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `integration_settings`
--
ALTER TABLE `integration_settings`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `job_levels`
--
ALTER TABLE `job_levels`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `job_level_categories`
--
ALTER TABLE `job_level_categories`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `job_requests`
--
ALTER TABLE `job_requests`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `leave_allowance_rules`
--
ALTER TABLE `leave_allowance_rules`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `leave_balances`
--
ALTER TABLE `leave_balances`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `leave_requests`
--
ALTER TABLE `leave_requests`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `leave_types`
--
ALTER TABLE `leave_types`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `matrix_connections`
--
ALTER TABLE `matrix_connections`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `milestone_event_types`
--
ALTER TABLE `milestone_event_types`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `openproject_bug_reports`
--
ALTER TABLE `openproject_bug_reports`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `org_units`
--
ALTER TABLE `org_units`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `overtime_policies`
--
ALTER TABLE `overtime_policies`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `overtime_requests`
--
ALTER TABLE `overtime_requests`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `positions`
--
ALTER TABLE `positions`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `position_approvals`
--
ALTER TABLE `position_approvals`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `position_assignments`
--
ALTER TABLE `position_assignments`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `position_attribute_values`
--
ALTER TABLE `position_attribute_values`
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
-- AUTO_INCREMENT for table `translations`
--
ALTER TABLE `translations`
  MODIFY `id` bigint(20) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `users`
--
ALTER TABLE `users`
  MODIFY `id` bigint(20) NOT NULL AUTO_INCREMENT;

--
-- Constraints for dumped tables
--

--
-- Constraints for table `activity_logs`
--
ALTER TABLE `activity_logs`
  ADD CONSTRAINT `activity_logs_ibfk_1` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `activity_logs_ibfk_2` FOREIGN KEY (`admin_user_id`) REFERENCES `admin_users` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `companies`
--
ALTER TABLE `companies`
  ADD CONSTRAINT `fk_companies_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `company_attribute_values`
--
ALTER TABLE `company_attribute_values`
  ADD CONSTRAINT `comp_attr_val_ibfk_1` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `comp_attr_val_ibfk_2` FOREIGN KEY (`attribute_id`) REFERENCES `custom_attributes` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `company_holidays`
--
ALTER TABLE `company_holidays`
  ADD CONSTRAINT `ch_company_fk` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `company_user_map`
--
ALTER TABLE `company_user_map`
  ADD CONSTRAINT `company_user_map_ibfk_1` FOREIGN KEY (`admin_user_id`) REFERENCES `admin_users` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `company_user_map_ibfk_2` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `custom_attributes`
--
ALTER TABLE `custom_attributes`
  ADD CONSTRAINT `custom_attributes_ibfk_1` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `employees`
--
ALTER TABLE `employees`
  ADD CONSTRAINT `employees_ibfk_1` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `employees_org_unit_fk` FOREIGN KEY (`org_unit_id`) REFERENCES `org_units` (`id`) ON DELETE SET NULL;

--
-- Constraints for table `employee_attribute_values`
--
ALTER TABLE `employee_attribute_values`
  ADD CONSTRAINT `emp_attr_val_ibfk_1` FOREIGN KEY (`employee_id`) REFERENCES `employees` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `emp_attr_val_ibfk_2` FOREIGN KEY (`attribute_id`) REFERENCES `custom_attributes` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `employee_milestones`
--
ALTER TABLE `employee_milestones`
  ADD CONSTRAINT `emp_milestone_ibfk_1` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `emp_milestone_ibfk_2` FOREIGN KEY (`employee_id`) REFERENCES `employees` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `emp_milestone_ibfk_3` FOREIGN KEY (`event_type_id`) REFERENCES `milestone_event_types` (`id`);

--
-- Constraints for table `job_levels`
--
ALTER TABLE `job_levels`
  ADD CONSTRAINT `fk_job_levels_category` FOREIGN KEY (`category_id`) REFERENCES `job_level_categories` (`id`),
  ADD CONSTRAINT `fk_job_levels_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `job_level_categories`
--
ALTER TABLE `job_level_categories`
  ADD CONSTRAINT `fk_jlc_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `job_requests`
--
ALTER TABLE `job_requests`
  ADD CONSTRAINT `fk_job_requests_company` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_job_requests_employee` FOREIGN KEY (`employee_id`) REFERENCES `employees` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_job_requests_org_unit` FOREIGN KEY (`org_unit_id`) REFERENCES `org_units` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_job_requests_parent_position` FOREIGN KEY (`parent_position_id`) REFERENCES `positions` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_job_requests_position` FOREIGN KEY (`position_id`) REFERENCES `positions` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_job_requests_resolved_by` FOREIGN KEY (`resolved_by`) REFERENCES `admin_users` (`id`) ON DELETE SET NULL;

--
-- Constraints for table `leave_allowance_rules`
--
ALTER TABLE `leave_allowance_rules`
  ADD CONSTRAINT `lar_company_fk` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `lar_leave_type_fk` FOREIGN KEY (`leave_type_id`) REFERENCES `leave_types` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `lar_position_fk` FOREIGN KEY (`position_id`) REFERENCES `positions` (`id`) ON DELETE SET NULL;

--
-- Constraints for table `leave_balances`
--
ALTER TABLE `leave_balances`
  ADD CONSTRAINT `leave_bal_ibfk_1` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `leave_bal_ibfk_2` FOREIGN KEY (`employee_id`) REFERENCES `employees` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `leave_bal_ibfk_3` FOREIGN KEY (`leave_type_id`) REFERENCES `leave_types` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `leave_requests`
--
ALTER TABLE `leave_requests`
  ADD CONSTRAINT `leave_req_ibfk_1` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `leave_req_ibfk_2` FOREIGN KEY (`employee_id`) REFERENCES `employees` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `leave_req_ibfk_3` FOREIGN KEY (`leave_type_id`) REFERENCES `leave_types` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `leave_types`
--
ALTER TABLE `leave_types`
  ADD CONSTRAINT `leave_types_ibfk_1` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `matrix_connections`
--
ALTER TABLE `matrix_connections`
  ADD CONSTRAINT `matrix_conn_ibfk_1` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `matrix_conn_ibfk_2` FOREIGN KEY (`from_position_id`) REFERENCES `positions` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `matrix_conn_ibfk_3` FOREIGN KEY (`to_position_id`) REFERENCES `positions` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `milestone_event_types`
--
ALTER TABLE `milestone_event_types`
  ADD CONSTRAINT `milestone_events_ibfk_1` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `org_units`
--
ALTER TABLE `org_units`
  ADD CONSTRAINT `org_units_company_fk` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `org_units_parent_fk` FOREIGN KEY (`parent_id`) REFERENCES `org_units` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `overtime_policies`
--
ALTER TABLE `overtime_policies`
  ADD CONSTRAINT `ovt_policy_ibfk_1` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `overtime_requests`
--
ALTER TABLE `overtime_requests`
  ADD CONSTRAINT `overtime_req_ibfk_1` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `overtime_req_ibfk_2` FOREIGN KEY (`employee_id`) REFERENCES `employees` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `overtime_req_ibfk_3` FOREIGN KEY (`approved_by`) REFERENCES `admin_users` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `overtime_req_policy_fk` FOREIGN KEY (`overtime_policy_id`) REFERENCES `overtime_policies` (`id`);

--
-- Constraints for table `positions`
--
ALTER TABLE `positions`
  ADD CONSTRAINT `positions_ibfk_1` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `positions_ibfk_2` FOREIGN KEY (`parent_position_id`) REFERENCES `positions` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `positions_org_unit_fk` FOREIGN KEY (`org_unit_id`) REFERENCES `org_units` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `positions_parent_position_id_fk` FOREIGN KEY (`parent_position_id`) REFERENCES `positions` (`id`);

--
-- Constraints for table `position_approvals`
--
ALTER TABLE `position_approvals`
  ADD CONSTRAINT `pos_appr_ibfk_1` FOREIGN KEY (`position_id`) REFERENCES `positions` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `pos_appr_ibfk_2` FOREIGN KEY (`admin_user_id`) REFERENCES `admin_users` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `position_assignments`
--
ALTER TABLE `position_assignments`
  ADD CONSTRAINT `pos_assign_ibfk_1` FOREIGN KEY (`employee_id`) REFERENCES `employees` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `pos_assign_ibfk_2` FOREIGN KEY (`position_id`) REFERENCES `positions` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `position_attribute_values`
--
ALTER TABLE `position_attribute_values`
  ADD CONSTRAINT `pos_attr_val_ibfk_1` FOREIGN KEY (`position_id`) REFERENCES `positions` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `pos_attr_val_ibfk_2` FOREIGN KEY (`attribute_id`) REFERENCES `custom_attributes` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `tenant_languages`
--
ALTER TABLE `tenant_languages`
  ADD CONSTRAINT `tenant_lang_ibfk_1` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `translations`
--
ALTER TABLE `translations`
  ADD CONSTRAINT `trans_ibfk_1` FOREIGN KEY (`company_id`) REFERENCES `companies` (`id`) ON DELETE CASCADE;
--
-- Database: `notification-central`
--
CREATE DATABASE IF NOT EXISTS `notification-central` DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_uca1400_ai_ci;
USE `notification-central`;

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
  `password_hash` varchar(255) NOT NULL,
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
  ADD UNIQUE KEY `uk_tenants_slug` (`slug`);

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
  ADD UNIQUE KEY `uq_tsl_system_remote` (`system`,`remote_public_id`);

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
--
-- Database: `operations`
--
CREATE DATABASE IF NOT EXISTS `operations` DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_uca1400_ai_ci;
USE `operations`;

-- --------------------------------------------------------

--
-- Table structure for table `accounts`
--

CREATE TABLE `accounts` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `company_id` int(11) DEFAULT NULL,
  `company_name` varchar(255) NOT NULL,
  `domain` varchar(255) DEFAULT NULL,
  `custom_data` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`custom_data`)),
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `admin_users`
--

CREATE TABLE `admin_users` (
  `id` int(11) NOT NULL,
  `public_id` char(36) DEFAULT NULL,
  `tenant_id` int(11) DEFAULT NULL,
  `name` varchar(255) NOT NULL,
  `email` varchar(255) NOT NULL,
  `saml_id` varchar(255) DEFAULT NULL,
  `password_hash` varchar(255) NOT NULL,
  `set_password_token` varchar(255) DEFAULT NULL,
  `role_id` int(11) DEFAULT NULL,
  `is_active` tinyint(1) DEFAULT 1,
  `is_routeman` tinyint(1) NOT NULL DEFAULT 0,
  `last_login_at` timestamp NULL DEFAULT NULL,
  `details` text DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `admin_user_company_mappings`
--

CREATE TABLE `admin_user_company_mappings` (
  `id` int(11) NOT NULL,
  `admin_user_id` int(11) NOT NULL,
  `company_id` int(11) NOT NULL,
  `is_default` tinyint(1) NOT NULL DEFAULT 0,
  `workspace_role` varchar(100) DEFAULT NULL,
  `assigned_at` timestamp NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `audit_logs`
--

CREATE TABLE `audit_logs` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) DEFAULT NULL,
  `acting_home_tenant_id` int(11) DEFAULT NULL,
  `user_id` int(11) DEFAULT NULL,
  `action` varchar(20) NOT NULL,
  `table_affected` varchar(100) NOT NULL,
  `record_public_id` char(36) DEFAULT NULL,
  `old_value` longtext DEFAULT NULL,
  `new_value` longtext DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `companies`
--

CREATE TABLE `companies` (
  `id` int(11) NOT NULL,
  `tenant_id` int(11) DEFAULT NULL,
  `public_id` char(36) DEFAULT NULL,
  `name` varchar(255) NOT NULL,
  `address_line1` varchar(255) DEFAULT NULL,
  `address_line2` varchar(255) DEFAULT NULL,
  `city` varchar(100) DEFAULT NULL,
  `state` varchar(100) DEFAULT NULL,
  `zip_code` varchar(20) DEFAULT NULL,
  `country` varchar(100) DEFAULT NULL,
  `tax_id` varchar(100) DEFAULT NULL,
  `phone` varchar(50) DEFAULT NULL,
  `email` varchar(255) DEFAULT NULL,
  `website` varchar(255) DEFAULT NULL,
  `bank_name` varchar(255) DEFAULT NULL,
  `bank_account_name` varchar(255) DEFAULT NULL,
  `bank_account_number` varchar(100) DEFAULT NULL,
  `bank_swift_code` varchar(50) DEFAULT NULL,
  `authorized_name` varchar(255) DEFAULT NULL,
  `authorized_title` varchar(255) DEFAULT NULL,
  `logo_path` varchar(500) DEFAULT NULL,
  `status` varchar(50) DEFAULT 'active',
  `created_at` timestamp NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `custom_attributes`
--

CREATE TABLE `custom_attributes` (
  `id` int(11) NOT NULL,
  `company_id` int(11) DEFAULT NULL,
  `name` varchar(255) NOT NULL,
  `attribute_entity` varchar(50) NOT NULL DEFAULT 'company',
  `field_type` varchar(50) NOT NULL DEFAULT 'text',
  `dropdown_choices` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`dropdown_choices`)),
  `is_required` tinyint(1) DEFAULT 0,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `custom_field_schemas`
--

CREATE TABLE `custom_field_schemas` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `module` enum('lead','contact','product','quotation','call_metadata') NOT NULL,
  `field_key` varchar(100) NOT NULL,
  `field_label` varchar(255) NOT NULL,
  `input_type` enum('text','number','date','select','boolean','textarea') NOT NULL DEFAULT 'text',
  `is_required` tinyint(1) DEFAULT 0,
  `dropdown_choices` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`dropdown_choices`)),
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `dashboard_widgets`
--

CREATE TABLE `dashboard_widgets` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `report_id` int(11) DEFAULT NULL,
  `chart_type` varchar(50) NOT NULL DEFAULT 'bar',
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `engineering_bom_headers`
--

CREATE TABLE `engineering_bom_headers` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `company_id` int(11) DEFAULT NULL,
  `bom_no` varchar(50) NOT NULL,
  `name` varchar(255) NOT NULL,
  `fg_module_id` int(11) DEFAULT NULL,
  `status` enum('in_progress','released','locked') NOT NULL DEFAULT 'in_progress',
  `est_assembly_time_hours` decimal(6,2) DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `engineering_bom_items`
--

CREATE TABLE `engineering_bom_items` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `revision_id` int(11) NOT NULL,
  `parent_item_id` int(11) DEFAULT NULL,
  `depth` tinyint(3) NOT NULL DEFAULT 0,
  `item_type` enum('module','part') NOT NULL,
  `module_id` int(11) DEFAULT NULL,
  `part_id` int(11) DEFAULT NULL,
  `display_code` varchar(100) DEFAULT NULL,
  `name` varchar(255) NOT NULL,
  `qty` decimal(10,2) NOT NULL DEFAULT 1.00,
  `unit_price` decimal(15,2) NOT NULL DEFAULT 0.00,
  `supplier` varchar(255) DEFAULT NULL,
  `lead_time_label` varchar(100) DEFAULT NULL,
  `moq` int(11) DEFAULT NULL,
  `is_discontinued` tinyint(1) NOT NULL DEFAULT 0,
  `is_borrowed` tinyint(1) NOT NULL DEFAULT 0,
  `cad_attached` tinyint(1) NOT NULL DEFAULT 0,
  `sort_order` int(11) NOT NULL DEFAULT 0,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `engineering_bom_revisions`
--

CREATE TABLE `engineering_bom_revisions` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `header_id` int(11) NOT NULL,
  `revision_no` varchar(20) NOT NULL,
  `revision_index` int(11) NOT NULL DEFAULT 1,
  `status` enum('draft','released','locked') NOT NULL DEFAULT 'draft',
  `total_cost` decimal(15,2) NOT NULL DEFAULT 0.00,
  `notes` text DEFAULT NULL,
  `created_by` int(11) DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `engineering_change_requests`
--

CREATE TABLE `engineering_change_requests` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `company_id` int(11) DEFAULT NULL,
  `bom_header_id` int(11) NOT NULL,
  `bom_item_id` int(11) NOT NULL,
  `current_part_id` int(11) NOT NULL,
  `proposed_part_id` int(11) NOT NULL,
  `status` enum('pending','approved','rejected') NOT NULL DEFAULT 'pending',
  `notes` text DEFAULT NULL,
  `requested_by` int(11) DEFAULT NULL,
  `reviewed_by` int(11) DEFAULT NULL,
  `reviewed_at` timestamp NULL DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `engineering_modules`
--

CREATE TABLE `engineering_modules` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `company_id` int(11) DEFAULT NULL,
  `code` varchar(100) NOT NULL,
  `name` varchar(255) NOT NULL,
  `group_label` varchar(255) DEFAULT NULL,
  `level` tinyint(1) NOT NULL DEFAULT 1,
  `is_custom` tinyint(1) NOT NULL DEFAULT 0,
  `standard_assembly_hours` decimal(6,2) DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `engineering_module_mappings`
--

CREATE TABLE `engineering_module_mappings` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `company_id` int(11) DEFAULT NULL,
  `module_id` int(11) DEFAULT NULL,
  `eng_code` varchar(100) NOT NULL,
  `eng_name` varchar(255) NOT NULL,
  `parts_list` text DEFAULT NULL,
  `accounting_code` varchar(100) NOT NULL,
  `warehouse_code` varchar(100) NOT NULL,
  `sync_status` enum('reserved','synced') NOT NULL DEFAULT 'reserved',
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `engineering_parts`
--

CREATE TABLE `engineering_parts` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `company_id` int(11) DEFAULT NULL,
  `part_code` varchar(100) NOT NULL,
  `name` varchar(255) NOT NULL,
  `default_supplier` varchar(255) DEFAULT NULL,
  `default_unit_price` decimal(15,2) NOT NULL DEFAULT 0.00,
  `lead_time_label` varchar(100) DEFAULT NULL,
  `moq` int(11) DEFAULT NULL,
  `payment_terms` varchar(100) DEFAULT NULL,
  `is_discontinued` tinyint(1) NOT NULL DEFAULT 0,
  `cad_url` varchar(255) DEFAULT NULL,
  `alternate_for_part_id` int(11) DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `error_logs`
--

CREATE TABLE `error_logs` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(10) UNSIGNED DEFAULT NULL,
  `level` varchar(20) NOT NULL DEFAULT 'error',
  `message` text NOT NULL,
  `exception_class` varchar(255) DEFAULT NULL,
  `file` varchar(512) DEFAULT NULL,
  `line` int(10) UNSIGNED DEFAULT NULL,
  `stack_trace` mediumtext DEFAULT NULL,
  `context` mediumtext DEFAULT NULL,
  `http_method` varchar(10) DEFAULT NULL,
  `request_uri` varchar(2048) DEFAULT NULL,
  `ip_address` varchar(45) DEFAULT NULL,
  `user_agent` varchar(512) DEFAULT NULL,
  `created_at` datetime NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `field_security_matrices`
--

CREATE TABLE `field_security_matrices` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `role_id` int(11) NOT NULL,
  `restricted_fields` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`restricted_fields`)),
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `integration_settings`
--

CREATE TABLE `integration_settings` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `provider` varchar(100) NOT NULL,
  `verify_token` varchar(255) DEFAULT NULL,
  `app_id` varchar(255) DEFAULT NULL,
  `app_secret` text DEFAULT NULL,
  `webhook_confirmed` tinyint(1) NOT NULL DEFAULT 0,
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `page_id` varchar(50) DEFAULT NULL,
  `config` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`config`))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `lead_reason_settings`
--

CREATE TABLE `lead_reason_settings` (
  `id` int(11) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `allow_other` tinyint(1) NOT NULL DEFAULT 1,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `notifications`
--

CREATE TABLE `notifications` (
  `id` int(10) UNSIGNED NOT NULL,
  `public_id` varchar(36) NOT NULL,
  `tenant_id` int(10) UNSIGNED NOT NULL,
  `user_id` int(10) UNSIGNED DEFAULT NULL,
  `title` varchar(255) NOT NULL,
  `message` text NOT NULL,
  `channel` varchar(50) NOT NULL DEFAULT 'internal',
  `source` varchar(100) NOT NULL DEFAULT 'automation',
  `is_read` tinyint(1) NOT NULL DEFAULT 0,
  `is_dismissed` tinyint(1) NOT NULL DEFAULT 0,
  `created_at` datetime NOT NULL DEFAULT current_timestamp(),
  `scheduled_at` datetime DEFAULT NULL,
  `read_at` datetime DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `oauth_tokens`
--

CREATE TABLE `oauth_tokens` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `provider` varchar(100) NOT NULL,
  `page_id` varchar(100) DEFAULT NULL,
  `token_type` enum('page','permanent') NOT NULL DEFAULT 'page',
  `is_active` tinyint(1) NOT NULL DEFAULT 1,
  `access_token` text NOT NULL,
  `refresh_token` text DEFAULT NULL,
  `expires_at` timestamp NULL DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `openproject_bug_reports`
--

CREATE TABLE `openproject_bug_reports` (
  `id` bigint(20) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `reporter_user_id` int(11) DEFAULT NULL,
  `reporter_name` varchar(255) DEFAULT NULL,
  `reporter_email` varchar(255) DEFAULT NULL,
  `title` varchar(500) NOT NULL,
  `description` text DEFAULT NULL,
  `attachments` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`attachments`)),
  `status` enum('queued','processing','submitted','failed','skipped') NOT NULL DEFAULT 'queued',
  `attempts` int(11) NOT NULL DEFAULT 0,
  `work_package_id` int(11) DEFAULT NULL,
  `request_payload` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`request_payload`)),
  `response_status` int(11) DEFAULT NULL,
  `response_body` text DEFAULT NULL,
  `error_message` text DEFAULT NULL,
  `queued_at` timestamp NULL DEFAULT current_timestamp(),
  `last_attempt_at` timestamp NULL DEFAULT NULL,
  `submitted_at` timestamp NULL DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `quotations`
--

CREATE TABLE `quotations` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `company_id` int(11) DEFAULT NULL,
  `status` varchar(50) NOT NULL DEFAULT 'draft',
  `grand_total` decimal(15,2) NOT NULL DEFAULT 0.00,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `roles`
--

CREATE TABLE `roles` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `name` varchar(100) NOT NULL,
  `details` text DEFAULT NULL,
  `is_system` tinyint(1) NOT NULL DEFAULT 0,
  `permissions` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`permissions`)),
  `created_at` timestamp NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `routeman_kiosks`
--

CREATE TABLE `routeman_kiosks` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `location_id` int(11) NOT NULL,
  `machine_type_id` int(11) NOT NULL,
  `grade` enum('A','B','C','D') NOT NULL DEFAULT 'C',
  `respond` enum('ADV','AWS') NOT NULL DEFAULT 'ADV',
  `location_status` enum('onsite','warehouse') NOT NULL DEFAULT 'onsite',
  `kiosk_code` varchar(50) NOT NULL,
  `id_h` varchar(50) DEFAULT NULL,
  `customer_name` varchar(255) NOT NULL,
  `crm_account_id` int(11) DEFAULT NULL,
  `address` varchar(500) DEFAULT NULL,
  `location_name` varchar(255) DEFAULT NULL,
  `floor_detail` varchar(100) DEFAULT NULL,
  `zone` varchar(100) DEFAULT NULL,
  `route_no` varchar(50) DEFAULT NULL,
  `route_name` varchar(100) DEFAULT NULL,
  `rental_fee` decimal(10,2) NOT NULL DEFAULT 0.00,
  `installation_date` date DEFAULT NULL,
  `phone_number` varchar(30) DEFAULT NULL,
  `serial_machine` varchar(100) DEFAULT NULL,
  `serial_bill_validator` varchar(100) DEFAULT NULL,
  `serial_coin` varchar(100) DEFAULT NULL,
  `key_code` varchar(255) DEFAULT NULL,
  `latitude` decimal(10,7) DEFAULT NULL,
  `longitude` decimal(11,7) DEFAULT NULL,
  `location_details` text DEFAULT NULL,
  `assigned_routeman_id` int(11) DEFAULT NULL,
  `status` enum('active','offline','maintenance') NOT NULL DEFAULT 'active',
  `is_deleted` tinyint(1) NOT NULL DEFAULT 0,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `routeman_kiosk_location_history`
--

CREATE TABLE `routeman_kiosk_location_history` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `kiosk_id` int(11) NOT NULL,
  `location_status` enum('onsite','warehouse') NOT NULL,
  `location_name` varchar(255) DEFAULT NULL,
  `floor_detail` varchar(100) DEFAULT NULL,
  `zone` varchar(100) DEFAULT NULL,
  `route_no` varchar(50) DEFAULT NULL,
  `installation_date` date DEFAULT NULL,
  `moved_in_at` datetime NOT NULL,
  `moved_out_at` datetime DEFAULT NULL,
  `recorded_by` int(11) DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `routeman_machine_types`
--

CREATE TABLE `routeman_machine_types` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `name` varchar(100) NOT NULL,
  `code` varchar(50) DEFAULT NULL,
  `rows` tinyint(4) NOT NULL,
  `cols` tinyint(4) NOT NULL,
  `default_slot_capacity` int(11) NOT NULL DEFAULT 0,
  `image_url` varchar(255) DEFAULT NULL,
  `details` text DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `routeman_machine_type_slots`
--

CREATE TABLE `routeman_machine_type_slots` (
  `id` int(11) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `machine_type_id` int(11) NOT NULL,
  `slot_code` varchar(10) NOT NULL,
  `row_no` tinyint(4) NOT NULL,
  `col_no` tinyint(4) NOT NULL,
  `product_id` int(11) DEFAULT NULL,
  `max_capacity` int(11) NOT NULL DEFAULT 0,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `routeman_planogram_slots`
--

CREATE TABLE `routeman_planogram_slots` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `kiosk_id` int(11) NOT NULL,
  `slot_code` varchar(10) NOT NULL,
  `row_no` tinyint(4) NOT NULL,
  `col_no` tinyint(4) NOT NULL,
  `product_id` int(11) DEFAULT NULL,
  `max_capacity` int(11) NOT NULL DEFAULT 0,
  `current_estimated_stock` int(11) NOT NULL DEFAULT 0,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `routeman_planogram_versions`
--

CREATE TABLE `routeman_planogram_versions` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `kiosk_id` int(11) NOT NULL,
  `version` int(11) NOT NULL,
  `status` enum('draft','published','archived') NOT NULL DEFAULT 'draft',
  `total_slots` int(11) NOT NULL DEFAULT 0,
  `created_by` int(11) DEFAULT NULL,
  `published_at` datetime DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `routeman_planogram_version_slots`
--

CREATE TABLE `routeman_planogram_version_slots` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `version_id` int(11) NOT NULL,
  `slot_code` varchar(10) NOT NULL,
  `row_no` tinyint(4) NOT NULL,
  `col_no` tinyint(4) NOT NULL,
  `product_id` int(11) DEFAULT NULL,
  `max_capacity` int(11) DEFAULT NULL,
  `master_price` decimal(15,2) DEFAULT NULL,
  `override_price` decimal(15,2) DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `routeman_refill_transaction_slots`
--

CREATE TABLE `routeman_refill_transaction_slots` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `restock_doc_id` int(11) NOT NULL,
  `kiosk_id` int(11) NOT NULL,
  `slot_code` varchar(10) NOT NULL,
  `product_id` int(11) DEFAULT NULL,
  `item_code` varchar(24) DEFAULT NULL,
  `selling_price` decimal(15,2) DEFAULT NULL,
  `sales_qty` int(11) NOT NULL DEFAULT 0,
  `sales_amount` decimal(15,2) NOT NULL DEFAULT 0.00,
  `refill_qty` int(11) NOT NULL DEFAULT 0,
  `removed_qty` int(11) NOT NULL DEFAULT 0,
  `created_at` timestamp NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `routeman_restock_docs`
--

CREATE TABLE `routeman_restock_docs` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `doc_no` varchar(30) NOT NULL,
  `kiosk_id` int(11) NOT NULL,
  `truck_location_id` int(11) NOT NULL,
  `routeman_id` int(11) NOT NULL,
  `total_added` int(11) NOT NULL DEFAULT 0,
  `total_spoiled` int(11) NOT NULL DEFAULT 0,
  `total_returned` int(11) NOT NULL DEFAULT 0,
  `total_sales_qty` int(11) NOT NULL DEFAULT 0,
  `total_sales_amount` decimal(15,2) NOT NULL DEFAULT 0.00,
  `restocked_at` datetime NOT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `routeman_return_docs`
--

CREATE TABLE `routeman_return_docs` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `doc_no` varchar(30) NOT NULL,
  `truck_location_id` int(11) NOT NULL,
  `routeman_id` int(11) NOT NULL,
  `total_qty` int(11) NOT NULL DEFAULT 0,
  `status` enum('completed') NOT NULL DEFAULT 'completed',
  `returned_at` datetime NOT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `routeman_return_items`
--

CREATE TABLE `routeman_return_items` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `return_doc_id` int(11) NOT NULL,
  `product_id` int(11) NOT NULL,
  `return_type` enum('normal','damaged','expired') NOT NULL,
  `qty` int(11) NOT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `routeman_routing_plans`
--

CREATE TABLE `routeman_routing_plans` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `plan_no` varchar(30) NOT NULL,
  `plan_date` date NOT NULL,
  `routeman_id` int(11) NOT NULL,
  `total_machines` int(11) NOT NULL DEFAULT 0,
  `created_by` int(11) DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `routeman_service_jobs`
--

CREATE TABLE `routeman_service_jobs` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `service_date` date NOT NULL,
  `kiosk_id` int(11) NOT NULL,
  `routeman_id` int(11) NOT NULL,
  `status` enum('pending','in_progress','completed','skipped') NOT NULL DEFAULT 'pending',
  `sla_deadline` datetime DEFAULT NULL,
  `started_at` datetime DEFAULT NULL,
  `completed_at` datetime DEFAULT NULL,
  `restock_doc_id` int(11) DEFAULT NULL,
  `routing_plan_id` int(11) DEFAULT NULL,
  `sequence_no` int(11) DEFAULT NULL,
  `planogram_version` int(11) DEFAULT NULL,
  `issue_remark` text DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `schema_migrations`
--

CREATE TABLE `schema_migrations` (
  `id` int(11) NOT NULL,
  `filename` varchar(255) NOT NULL,
  `applied_at` timestamp NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `staff`
--

CREATE TABLE `staff` (
  `id` int(11) NOT NULL,
  `public_id` char(36) DEFAULT NULL,
  `name` varchar(255) NOT NULL,
  `email` varchar(255) NOT NULL,
  `password_hash` varchar(255) NOT NULL,
  `role` varchar(50) NOT NULL DEFAULT 'admin',
  `is_active` tinyint(1) DEFAULT 1,
  `last_login_at` timestamp NULL DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `tasks`
--

CREATE TABLE `tasks` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `company_id` int(11) DEFAULT NULL,
  `status` varchar(50) NOT NULL DEFAULT 'pending',
  `due_date` date DEFAULT NULL,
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
  `sso_provider_url` varchar(512) DEFAULT NULL,
  `sso_entity_id` varchar(512) DEFAULT NULL,
  `sso_x509_cert` text DEFAULT NULL,
  `billing_status` varchar(50) DEFAULT NULL,
  `subscription_tier` varchar(50) DEFAULT NULL,
  `max_active_ads_quota` int(11) NOT NULL DEFAULT 0,
  `api_calls_per_minute_limit` int(11) NOT NULL DEFAULT 60,
  `created_at` timestamp NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `ui_layouts`
--

CREATE TABLE `ui_layouts` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `role_id` int(11) DEFAULT NULL,
  `placement_type` varchar(50) NOT NULL,
  `data_source_public_id` char(36) DEFAULT NULL,
  `layout_config` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`layout_config`)),
  `menu_config` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`menu_config`)),
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `warehouse_audits`
--

CREATE TABLE `warehouse_audits` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `company_id` int(11) DEFAULT NULL,
  `doc_no` varchar(50) NOT NULL,
  `count_date` date NOT NULL,
  `counter_id` int(11) DEFAULT NULL,
  `scope` enum('all','category','location') NOT NULL DEFAULT 'all',
  `scope_value` varchar(100) DEFAULT NULL,
  `status` enum('draft','pending_review','completed') NOT NULL DEFAULT 'draft',
  `total_items` int(11) NOT NULL DEFAULT 0,
  `variance_items` int(11) NOT NULL DEFAULT 0,
  `total_variance_value` decimal(15,2) NOT NULL DEFAULT 0.00,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `warehouse_audit_items`
--

CREATE TABLE `warehouse_audit_items` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `audit_id` int(11) NOT NULL,
  `product_id` int(11) NOT NULL,
  `sku` varchar(50) NOT NULL,
  `product_name` varchar(255) NOT NULL,
  `unit` varchar(50) DEFAULT NULL,
  `location` varchar(100) DEFAULT NULL,
  `system_qty` decimal(15,2) NOT NULL DEFAULT 0.00,
  `physical_qty` decimal(15,2) NOT NULL DEFAULT 0.00,
  `unit_cost` decimal(15,2) NOT NULL DEFAULT 0.00,
  `remark` text DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `warehouse_inventory_balances`
--

CREATE TABLE `warehouse_inventory_balances` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `location_id` int(11) NOT NULL,
  `product_id` int(11) NOT NULL,
  `on_hand_qty` decimal(15,2) NOT NULL DEFAULT 0.00,
  `damaged_qty` decimal(15,2) NOT NULL DEFAULT 0.00,
  `expired_qty` decimal(15,2) NOT NULL DEFAULT 0.00,
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `warehouse_locations`
--

CREATE TABLE `warehouse_locations` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `name` varchar(100) NOT NULL,
  `location_type` enum('warehouse','truck','kiosk') NOT NULL DEFAULT 'warehouse',
  `assigned_user_id` int(11) DEFAULT NULL,
  `details` text DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `warehouse_products`
--

CREATE TABLE `warehouse_products` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `company_id` int(11) DEFAULT NULL,
  `sku` varchar(50) NOT NULL,
  `item_code` varchar(24) DEFAULT NULL,
  `item_seq` int(11) DEFAULT NULL,
  `name` varchar(255) NOT NULL,
  `brand` varchar(100) DEFAULT NULL,
  `package_type` varchar(50) DEFAULT NULL,
  `package_size` varchar(50) DEFAULT NULL,
  `barcode` varchar(64) DEFAULT NULL,
  `image_url` varchar(500) DEFAULT NULL,
  `category_id` int(11) DEFAULT NULL,
  `product_group_id` int(11) DEFAULT NULL,
  `unit_id` int(11) DEFAULT NULL,
  `stock_mode` enum('in','out') NOT NULL DEFAULT 'in',
  `product_type` enum('general','critical') NOT NULL DEFAULT 'general',
  `status` enum('active','inactive') NOT NULL DEFAULT 'active',
  `reorder_point` int(11) NOT NULL DEFAULT 0,
  `location_id` int(11) DEFAULT NULL,
  `cost_price` decimal(15,2) NOT NULL DEFAULT 0.00,
  `sell_price` decimal(15,2) NOT NULL DEFAULT 0.00,
  `current_balance` decimal(15,2) NOT NULL DEFAULT 0.00,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `warehouse_product_categories`
--

CREATE TABLE `warehouse_product_categories` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `product_group_id` int(11) DEFAULT NULL,
  `name` varchar(100) NOT NULL,
  `running_no` varchar(6) DEFAULT NULL COMMENT 'code component (digits, leading zeros kept), item_code part 2',
  `details` text DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `warehouse_product_groups`
--

CREATE TABLE `warehouse_product_groups` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `name` varchar(100) NOT NULL,
  `running_no` varchar(6) DEFAULT NULL COMMENT 'code prefix (digits 0-999999, leading zeros kept), item_code part 1',
  `details` text DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `warehouse_product_lots`
--

CREATE TABLE `warehouse_product_lots` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `product_id` int(11) NOT NULL,
  `receipt_id` int(11) DEFAULT NULL,
  `lot_number` varchar(100) DEFAULT NULL,
  `expiry_date` date NOT NULL,
  `qty_received` decimal(15,2) NOT NULL DEFAULT 0.00,
  `qty_remaining` decimal(15,2) NOT NULL DEFAULT 0.00,
  `received_date` date NOT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `warehouse_product_price_history`
--

CREATE TABLE `warehouse_product_price_history` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `product_id` int(11) NOT NULL,
  `old_price` decimal(15,2) NOT NULL,
  `new_price` decimal(15,2) NOT NULL,
  `effective_date` datetime NOT NULL,
  `changed_by` int(11) DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `warehouse_receipts`
--

CREATE TABLE `warehouse_receipts` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `company_id` int(11) DEFAULT NULL,
  `receive_no` varchar(50) NOT NULL,
  `receive_date` date NOT NULL,
  `po_no` varchar(100) DEFAULT NULL,
  `ref_no` varchar(100) DEFAULT NULL,
  `supplier_id` int(11) DEFAULT NULL,
  `receiver_id` int(11) DEFAULT NULL,
  `attachment_url` varchar(500) DEFAULT NULL,
  `status` enum('draft','completed') NOT NULL DEFAULT 'draft',
  `total_qty` decimal(15,2) NOT NULL DEFAULT 0.00,
  `total_value` decimal(15,2) NOT NULL DEFAULT 0.00,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `warehouse_receipt_items`
--

CREATE TABLE `warehouse_receipt_items` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `receipt_id` int(11) NOT NULL,
  `product_id` int(11) NOT NULL,
  `sku` varchar(50) NOT NULL,
  `product_name` varchar(255) NOT NULL DEFAULT '',
  `unit` varchar(50) NOT NULL DEFAULT '',
  `received_qty` decimal(15,2) NOT NULL DEFAULT 0.00,
  `unit_cost` decimal(15,2) NOT NULL DEFAULT 0.00,
  `lot_number` varchar(100) DEFAULT NULL,
  `expiry_date` date DEFAULT NULL,
  `line_total` decimal(15,2) NOT NULL DEFAULT 0.00,
  `created_at` timestamp NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `warehouse_requisitions`
--

CREATE TABLE `warehouse_requisitions` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `company_id` int(11) DEFAULT NULL,
  `req_no` varchar(50) NOT NULL,
  `request_date` date NOT NULL,
  `requester_id` int(11) DEFAULT NULL,
  `required_date` date DEFAULT NULL,
  `purpose` varchar(255) DEFAULT NULL,
  `customer_name` varchar(255) NOT NULL,
  `kiosk_id` varchar(100) NOT NULL,
  `remarks` text DEFAULT NULL,
  `status` enum('pending','preparing','ready','checking','completed','cancelled','rejected') NOT NULL DEFAULT 'pending',
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `warehouse_requisition_items`
--

CREATE TABLE `warehouse_requisition_items` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `requisition_id` int(11) NOT NULL,
  `product_id` int(11) NOT NULL,
  `sku` varchar(50) NOT NULL,
  `product_name` varchar(255) NOT NULL DEFAULT '',
  `unit` varchar(50) NOT NULL DEFAULT '',
  `requested_qty` decimal(15,2) NOT NULL DEFAULT 0.00,
  `actual_qty` decimal(15,2) DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `warehouse_settings`
--

CREATE TABLE `warehouse_settings` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `setting_key` varchar(100) NOT NULL,
  `setting_value` text DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `warehouse_stock_issues`
--

CREATE TABLE `warehouse_stock_issues` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `company_id` int(11) DEFAULT NULL,
  `issue_no` varchar(50) NOT NULL,
  `issue_date` date NOT NULL,
  `ref_no` varchar(100) DEFAULT NULL,
  `customer_name` varchar(255) NOT NULL,
  `kiosk_id` varchar(100) NOT NULL,
  `destination_location_id` int(11) DEFAULT NULL,
  `remarks` text DEFAULT NULL,
  `attachment_url` varchar(500) DEFAULT NULL,
  `issuer_id` int(11) DEFAULT NULL,
  `status` enum('draft','completed') NOT NULL DEFAULT 'draft',
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `warehouse_stock_issue_items`
--

CREATE TABLE `warehouse_stock_issue_items` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `issue_id` int(11) NOT NULL,
  `product_id` int(11) NOT NULL,
  `sku` varchar(50) NOT NULL,
  `product_name` varchar(255) NOT NULL DEFAULT '',
  `unit` varchar(50) NOT NULL DEFAULT '',
  `expected_qty` decimal(15,2) DEFAULT NULL,
  `actual_qty` decimal(15,2) NOT NULL DEFAULT 0.00,
  `created_at` timestamp NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `warehouse_stock_transactions`
--

CREATE TABLE `warehouse_stock_transactions` (
  `id` bigint(20) UNSIGNED NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `product_id` int(11) NOT NULL,
  `location_id` int(11) DEFAULT NULL,
  `related_location_id` int(11) DEFAULT NULL,
  `sku` varchar(50) DEFAULT NULL,
  `product_name` varchar(255) DEFAULT NULL,
  `unit` varchar(50) DEFAULT NULL,
  `transaction_type` enum('in','out','adjust') NOT NULL,
  `qty` decimal(15,2) NOT NULL,
  `ref_type` enum('receipt','requisition','stock_issue','audit','restock_transfer','spoilage','restock_return','truck_load','truck_damage_report','truck_stock_count','return_normal','return_writeoff') NOT NULL,
  `ref_id` int(11) DEFAULT NULL,
  `ref_no` varchar(50) DEFAULT NULL,
  `balance_after` decimal(15,2) NOT NULL DEFAULT 0.00,
  `transaction_date` datetime NOT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `warehouse_suppliers`
--

CREATE TABLE `warehouse_suppliers` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `supplier_code` varchar(20) DEFAULT NULL,
  `tenant_id` int(11) NOT NULL,
  `supplier_name_th` varchar(255) NOT NULL,
  `supplier_name_en` varchar(255) DEFAULT NULL,
  `contact_name` varchar(255) NOT NULL DEFAULT '',
  `contact_position` varchar(100) DEFAULT NULL,
  `contact_department` varchar(100) DEFAULT NULL,
  `contact_telephone` varchar(50) NOT NULL DEFAULT '',
  `contact_mobile` varchar(50) DEFAULT NULL,
  `contact_email` varchar(255) DEFAULT NULL,
  `supplier_type_code` char(2) NOT NULL DEFAULT '10',
  `business_type` enum('บุคคล','นิติบุคคล') NOT NULL DEFAULT 'นิติบุคคล',
  `tax_id` varchar(13) DEFAULT NULL,
  `status` enum('Active','Inactive') NOT NULL DEFAULT 'Active',
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

-- --------------------------------------------------------

--
-- Table structure for table `warehouse_suppliers_shim_backup`
--

CREATE TABLE `warehouse_suppliers_shim_backup` (
  `id` int(11) NOT NULL DEFAULT 0,
  `public_id` char(36) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `supplier_code` varchar(20) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `tenant_id` int(11) NOT NULL,
  `supplier_name_th` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL,
  `supplier_name_en` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `contact_name` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '',
  `contact_position` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `contact_department` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `contact_telephone` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '',
  `contact_mobile` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `contact_email` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `supplier_type_code` char(2) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT '10',
  `business_type` enum('บุคคล','นิติบุคคล') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'นิติบุคคล',
  `tax_id` varchar(13) CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci DEFAULT NULL,
  `status` enum('Active','Inactive') CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci NOT NULL DEFAULT 'Active',
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_uca1400_ai_ci;

-- --------------------------------------------------------

--
-- Table structure for table `warehouse_units`
--

CREATE TABLE `warehouse_units` (
  `id` int(11) NOT NULL,
  `public_id` char(36) NOT NULL,
  `tenant_id` int(11) NOT NULL,
  `product_group_id` int(11) DEFAULT NULL,
  `name` varchar(100) NOT NULL,
  `running_no` varchar(6) DEFAULT NULL COMMENT 'code component (digits, leading zeros kept), item_code part 3',
  `details` text DEFAULT NULL,
  `created_at` timestamp NULL DEFAULT current_timestamp(),
  `updated_at` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;

--
-- Indexes for dumped tables
--

--
-- Indexes for table `accounts`
--
ALTER TABLE `accounts`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_accounts_public_id` (`public_id`),
  ADD KEY `idx_accounts_tenant` (`tenant_id`),
  ADD KEY `idx_accounts_company` (`tenant_id`,`company_name`),
  ADD KEY `idx_accounts_company2` (`company_id`);

--
-- Indexes for table `admin_users`
--
ALTER TABLE `admin_users`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_admin_users_public_id` (`public_id`),
  ADD KEY `idx_admin_users_tenant` (`tenant_id`),
  ADD KEY `idx_admin_users_role` (`role_id`),
  ADD KEY `idx_admin_users_saml_id` (`saml_id`),
  ADD KEY `idx_au_tenant_routeman` (`tenant_id`,`is_routeman`);

--
-- Indexes for table `admin_user_company_mappings`
--
ALTER TABLE `admin_user_company_mappings`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_user_company` (`admin_user_id`,`company_id`),
  ADD KEY `idx_aucm_user` (`admin_user_id`),
  ADD KEY `idx_aucm_company` (`company_id`);

--
-- Indexes for table `audit_logs`
--
ALTER TABLE `audit_logs`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_audit_logs_public_id` (`public_id`),
  ADD KEY `idx_audit_logs_tenant` (`tenant_id`),
  ADD KEY `idx_audit_logs_record` (`record_public_id`),
  ADD KEY `idx_audit_logs_table` (`table_affected`);

--
-- Indexes for table `companies`
--
ALTER TABLE `companies`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_companies_public_id` (`public_id`),
  ADD KEY `fk_companies_tenant` (`tenant_id`);

--
-- Indexes for table `custom_attributes`
--
ALTER TABLE `custom_attributes`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_custom_attributes_company` (`company_id`);

--
-- Indexes for table `custom_field_schemas`
--
ALTER TABLE `custom_field_schemas`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_cfs_public_id` (`public_id`),
  ADD UNIQUE KEY `unique_cfs_module_field` (`tenant_id`,`module`,`field_key`),
  ADD KEY `idx_cfs_tenant` (`tenant_id`),
  ADD KEY `idx_cfs_module` (`module`);

--
-- Indexes for table `dashboard_widgets`
--
ALTER TABLE `dashboard_widgets`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_dashboard_widgets_public_id` (`public_id`),
  ADD KEY `idx_dashboard_widgets_tenant` (`tenant_id`),
  ADD KEY `idx_dashboard_widgets_report` (`report_id`);

--
-- Indexes for table `engineering_bom_headers`
--
ALTER TABLE `engineering_bom_headers`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_engineering_bom_headers_public_id` (`public_id`),
  ADD UNIQUE KEY `unique_engineering_bom_headers_tenant_no` (`tenant_id`,`bom_no`),
  ADD KEY `idx_engineering_bom_headers_tenant` (`tenant_id`),
  ADD KEY `idx_engineering_bom_headers_company` (`company_id`),
  ADD KEY `idx_engineering_bom_headers_fg_module` (`fg_module_id`);

--
-- Indexes for table `engineering_bom_items`
--
ALTER TABLE `engineering_bom_items`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_engineering_bom_items_public_id` (`public_id`),
  ADD KEY `idx_engineering_bom_items_tenant` (`tenant_id`),
  ADD KEY `idx_engineering_bom_items_revision` (`revision_id`),
  ADD KEY `idx_engineering_bom_items_parent` (`parent_item_id`),
  ADD KEY `idx_engineering_bom_items_module` (`module_id`),
  ADD KEY `idx_engineering_bom_items_part` (`part_id`);

--
-- Indexes for table `engineering_bom_revisions`
--
ALTER TABLE `engineering_bom_revisions`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_engineering_bom_revisions_public_id` (`public_id`),
  ADD UNIQUE KEY `unique_engineering_bom_revisions_header_no` (`header_id`,`revision_no`),
  ADD KEY `idx_engineering_bom_revisions_tenant` (`tenant_id`),
  ADD KEY `idx_engineering_bom_revisions_header` (`header_id`);

--
-- Indexes for table `engineering_change_requests`
--
ALTER TABLE `engineering_change_requests`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_engineering_change_requests_public_id` (`public_id`),
  ADD KEY `idx_engineering_change_requests_tenant` (`tenant_id`),
  ADD KEY `idx_engineering_change_requests_company` (`company_id`),
  ADD KEY `idx_engineering_change_requests_header` (`bom_header_id`),
  ADD KEY `idx_engineering_change_requests_item` (`bom_item_id`),
  ADD KEY `idx_engineering_change_requests_status` (`status`),
  ADD KEY `fk_engineering_change_requests_current_part` (`current_part_id`),
  ADD KEY `fk_engineering_change_requests_proposed_part` (`proposed_part_id`);

--
-- Indexes for table `engineering_modules`
--
ALTER TABLE `engineering_modules`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_engineering_modules_public_id` (`public_id`),
  ADD UNIQUE KEY `unique_engineering_modules_tenant_code` (`tenant_id`,`code`),
  ADD KEY `idx_engineering_modules_tenant` (`tenant_id`),
  ADD KEY `idx_engineering_modules_company` (`company_id`);

--
-- Indexes for table `engineering_module_mappings`
--
ALTER TABLE `engineering_module_mappings`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_engineering_module_mappings_public_id` (`public_id`),
  ADD UNIQUE KEY `unique_engineering_module_mappings_tenant_code` (`tenant_id`,`eng_code`),
  ADD KEY `idx_engineering_module_mappings_tenant` (`tenant_id`),
  ADD KEY `idx_engineering_module_mappings_company` (`company_id`),
  ADD KEY `idx_engineering_module_mappings_module` (`module_id`);

--
-- Indexes for table `engineering_parts`
--
ALTER TABLE `engineering_parts`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_engineering_parts_public_id` (`public_id`),
  ADD UNIQUE KEY `unique_engineering_parts_tenant_code` (`tenant_id`,`part_code`),
  ADD KEY `idx_engineering_parts_tenant` (`tenant_id`),
  ADD KEY `idx_engineering_parts_company` (`company_id`),
  ADD KEY `idx_engineering_parts_alternate_for` (`alternate_for_part_id`);

--
-- Indexes for table `error_logs`
--
ALTER TABLE `error_logs`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_error_logs_tenant` (`tenant_id`),
  ADD KEY `idx_error_logs_level` (`level`),
  ADD KEY `idx_error_logs_created` (`created_at`);

--
-- Indexes for table `field_security_matrices`
--
ALTER TABLE `field_security_matrices`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_fsm_public_id` (`public_id`),
  ADD UNIQUE KEY `unique_fsm_tenant_role` (`tenant_id`,`role_id`),
  ADD KEY `idx_fsm_tenant` (`tenant_id`),
  ADD KEY `idx_fsm_role` (`role_id`);

--
-- Indexes for table `integration_settings`
--
ALTER TABLE `integration_settings`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_public_id` (`public_id`),
  ADD UNIQUE KEY `unique_tenant_provider` (`tenant_id`,`provider`);

--
-- Indexes for table `lead_reason_settings`
--
ALTER TABLE `lead_reason_settings`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_lead_reason_settings_tenant` (`tenant_id`);

--
-- Indexes for table `notifications`
--
ALTER TABLE `notifications`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `public_id` (`public_id`),
  ADD KEY `idx_notifications_tenant` (`tenant_id`),
  ADD KEY `idx_notifications_user` (`user_id`),
  ADD KEY `idx_notifications_unread` (`tenant_id`,`user_id`,`is_read`),
  ADD KEY `idx_notifications_dismissed` (`tenant_id`,`user_id`,`is_dismissed`),
  ADD KEY `idx_notifications_scheduled` (`tenant_id`,`user_id`,`scheduled_at`);

--
-- Indexes for table `oauth_tokens`
--
ALTER TABLE `oauth_tokens`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_oauth_tokens_public_id` (`public_id`),
  ADD KEY `idx_oauth_tokens_tenant` (`tenant_id`),
  ADD KEY `idx_oauth_tokens_is_active` (`is_active`),
  ADD KEY `idx_oauth_tokens_page_id` (`page_id`);

--
-- Indexes for table `openproject_bug_reports`
--
ALTER TABLE `openproject_bug_reports`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_public_id` (`public_id`),
  ADD KEY `idx_tenant_status` (`tenant_id`,`status`),
  ADD KEY `idx_status_attempts` (`status`,`attempts`);

--
-- Indexes for table `quotations`
--
ALTER TABLE `quotations`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_quotations_public_id` (`public_id`),
  ADD KEY `idx_quotations_tenant` (`tenant_id`),
  ADD KEY `idx_quotations_company` (`company_id`);

--
-- Indexes for table `roles`
--
ALTER TABLE `roles`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_roles_public_id` (`public_id`),
  ADD KEY `idx_roles_tenant` (`tenant_id`);

--
-- Indexes for table `routeman_kiosks`
--
ALTER TABLE `routeman_kiosks`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_routeman_kiosks_public_id` (`public_id`),
  ADD UNIQUE KEY `unique_rk_tenant_code` (`tenant_id`,`kiosk_code`),
  ADD KEY `idx_kiosks_routeman` (`assigned_routeman_id`,`status`),
  ADD KEY `idx_kiosks_location` (`location_id`),
  ADD KEY `idx_kiosks_type` (`machine_type_id`),
  ADD KEY `idx_kiosks_tenant` (`tenant_id`),
  ADD KEY `idx_rk_crm_account` (`crm_account_id`),
  ADD KEY `idx_rk_location_status` (`tenant_id`,`location_status`),
  ADD KEY `idx_rk_zone` (`tenant_id`,`zone`),
  ADD KEY `idx_rk_route_no` (`tenant_id`,`route_no`),
  ADD KEY `idx_rk_deleted` (`tenant_id`,`is_deleted`);

--
-- Indexes for table `routeman_kiosk_location_history`
--
ALTER TABLE `routeman_kiosk_location_history`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_rklh_public_id` (`public_id`),
  ADD KEY `idx_rklh_kiosk` (`kiosk_id`,`moved_out_at`),
  ADD KEY `idx_rklh_tenant` (`tenant_id`),
  ADD KEY `fk_rklh_recorded_by` (`recorded_by`);

--
-- Indexes for table `routeman_machine_types`
--
ALTER TABLE `routeman_machine_types`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_routeman_machine_types_public_id` (`public_id`),
  ADD UNIQUE KEY `unique_rmt_tenant_name` (`tenant_id`,`name`),
  ADD KEY `idx_rmt_tenant` (`tenant_id`);

--
-- Indexes for table `routeman_machine_type_slots`
--
ALTER TABLE `routeman_machine_type_slots`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_mts_type_slot` (`machine_type_id`,`slot_code`),
  ADD UNIQUE KEY `uq_mts_type_pos` (`machine_type_id`,`row_no`,`col_no`),
  ADD KEY `idx_mts_tenant` (`tenant_id`),
  ADD KEY `idx_mts_product` (`product_id`);

--
-- Indexes for table `routeman_planogram_slots`
--
ALTER TABLE `routeman_planogram_slots`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_routeman_planogram_slots_public_id` (`public_id`),
  ADD UNIQUE KEY `uq_rps_kiosk_slot` (`kiosk_id`,`slot_code`),
  ADD UNIQUE KEY `uq_rps_kiosk_pos` (`kiosk_id`,`row_no`,`col_no`),
  ADD KEY `idx_rps_tenant` (`tenant_id`),
  ADD KEY `idx_slots_product` (`product_id`);

--
-- Indexes for table `routeman_planogram_versions`
--
ALTER TABLE `routeman_planogram_versions`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_rpv_public_id` (`public_id`),
  ADD UNIQUE KEY `unique_rpv_kiosk_version` (`kiosk_id`,`version`),
  ADD KEY `idx_rpv_kiosk_status` (`kiosk_id`,`status`),
  ADD KEY `idx_rpv_tenant` (`tenant_id`),
  ADD KEY `fk_rpv_created_by` (`created_by`);

--
-- Indexes for table `routeman_planogram_version_slots`
--
ALTER TABLE `routeman_planogram_version_slots`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_rpvs_public_id` (`public_id`),
  ADD UNIQUE KEY `unique_rpvs_version_slot` (`version_id`,`slot_code`),
  ADD UNIQUE KEY `unique_rpvs_version_pos` (`version_id`,`row_no`,`col_no`),
  ADD KEY `idx_rpvs_tenant` (`tenant_id`),
  ADD KEY `idx_rpvs_product` (`product_id`);

--
-- Indexes for table `routeman_refill_transaction_slots`
--
ALTER TABLE `routeman_refill_transaction_slots`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_rrts_public_id` (`public_id`),
  ADD KEY `idx_rrts_doc` (`restock_doc_id`),
  ADD KEY `idx_rrts_kiosk_product` (`kiosk_id`,`product_id`,`created_at`),
  ADD KEY `idx_rrts_tenant` (`tenant_id`),
  ADD KEY `fk_rrts_product` (`product_id`);

--
-- Indexes for table `routeman_restock_docs`
--
ALTER TABLE `routeman_restock_docs`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_routeman_restock_docs_public_id` (`public_id`),
  ADD UNIQUE KEY `unique_rrd_tenant_doc` (`tenant_id`,`doc_no`),
  ADD KEY `idx_docs_kiosk` (`kiosk_id`),
  ADD KEY `idx_docs_truck` (`truck_location_id`),
  ADD KEY `idx_rrd_tenant` (`tenant_id`),
  ADD KEY `fk_rrd_routeman` (`routeman_id`);

--
-- Indexes for table `routeman_return_docs`
--
ALTER TABLE `routeman_return_docs`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_routeman_return_docs_public_id` (`public_id`),
  ADD UNIQUE KEY `unique_rtd_tenant_doc` (`tenant_id`,`doc_no`),
  ADD KEY `idx_rtd_truck` (`truck_location_id`),
  ADD KEY `idx_rtd_tenant` (`tenant_id`);

--
-- Indexes for table `routeman_return_items`
--
ALTER TABLE `routeman_return_items`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_routeman_return_items_public_id` (`public_id`),
  ADD KEY `idx_rti_doc` (`return_doc_id`),
  ADD KEY `idx_rti_product` (`product_id`),
  ADD KEY `idx_rti_tenant` (`tenant_id`);

--
-- Indexes for table `routeman_routing_plans`
--
ALTER TABLE `routeman_routing_plans`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_rrp_public_id` (`public_id`),
  ADD UNIQUE KEY `unique_rrp_tenant_plan_no` (`tenant_id`,`plan_no`),
  ADD UNIQUE KEY `unique_rrp_tenant_date_routeman` (`tenant_id`,`plan_date`,`routeman_id`),
  ADD KEY `idx_rrp_tenant` (`tenant_id`),
  ADD KEY `fk_rrp_routeman` (`routeman_id`),
  ADD KEY `fk_rrp_created_by` (`created_by`);

--
-- Indexes for table `routeman_service_jobs`
--
ALTER TABLE `routeman_service_jobs`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_routeman_service_jobs_public_id` (`public_id`),
  ADD UNIQUE KEY `uq_rsj_tenant_date_kiosk` (`tenant_id`,`service_date`,`kiosk_id`),
  ADD KEY `idx_jobs_route` (`routeman_id`,`service_date`,`status`),
  ADD KEY `idx_jobs_doc` (`restock_doc_id`),
  ADD KEY `idx_rsj_tenant` (`tenant_id`),
  ADD KEY `fk_rsj_kiosk` (`kiosk_id`),
  ADD KEY `idx_rsj_plan` (`routing_plan_id`);

--
-- Indexes for table `schema_migrations`
--
ALTER TABLE `schema_migrations`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_schema_migrations_filename` (`filename`);

--
-- Indexes for table `staff`
--
ALTER TABLE `staff`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_staff_email` (`email`),
  ADD UNIQUE KEY `unique_staff_public_id` (`public_id`);

--
-- Indexes for table `tasks`
--
ALTER TABLE `tasks`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_tasks_public_id` (`public_id`),
  ADD KEY `idx_tasks_tenant` (`tenant_id`),
  ADD KEY `idx_tasks_company` (`company_id`);

--
-- Indexes for table `tenants`
--
ALTER TABLE `tenants`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_tenants_public_id` (`public_id`);

--
-- Indexes for table `ui_layouts`
--
ALTER TABLE `ui_layouts`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_ui_layouts_public_id` (`public_id`),
  ADD KEY `idx_ui_layouts_tenant` (`tenant_id`),
  ADD KEY `idx_ui_layouts_role` (`role_id`),
  ADD KEY `idx_ui_layouts_placement` (`placement_type`);

--
-- Indexes for table `warehouse_audits`
--
ALTER TABLE `warehouse_audits`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_warehouse_audits_public_id` (`public_id`),
  ADD UNIQUE KEY `unique_warehouse_audits_tenant_no` (`tenant_id`,`doc_no`),
  ADD KEY `idx_warehouse_audits_tenant` (`tenant_id`),
  ADD KEY `idx_warehouse_audits_company` (`company_id`),
  ADD KEY `idx_warehouse_audits_counter` (`counter_id`),
  ADD KEY `idx_warehouse_audits_status` (`status`),
  ADD KEY `idx_warehouse_audits_date` (`count_date`);

--
-- Indexes for table `warehouse_audit_items`
--
ALTER TABLE `warehouse_audit_items`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_warehouse_audit_items_public_id` (`public_id`),
  ADD KEY `idx_warehouse_audit_items_audit` (`audit_id`),
  ADD KEY `idx_warehouse_audit_items_product` (`product_id`),
  ADD KEY `idx_warehouse_audit_items_tenant` (`tenant_id`);

--
-- Indexes for table `warehouse_inventory_balances`
--
ALTER TABLE `warehouse_inventory_balances`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_wib_loc_product` (`location_id`,`product_id`),
  ADD KEY `idx_wib_tenant` (`tenant_id`),
  ADD KEY `idx_wib_product` (`product_id`);

--
-- Indexes for table `warehouse_locations`
--
ALTER TABLE `warehouse_locations`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_warehouse_locations_public_id` (`public_id`),
  ADD UNIQUE KEY `unique_warehouse_locations_tenant_name` (`tenant_id`,`name`),
  ADD UNIQUE KEY `uq_wl_tenant_user` (`tenant_id`,`assigned_user_id`),
  ADD KEY `idx_warehouse_locations_tenant` (`tenant_id`),
  ADD KEY `idx_wl_type_user` (`tenant_id`,`location_type`,`assigned_user_id`),
  ADD KEY `fk_wl_assigned_user` (`assigned_user_id`);

--
-- Indexes for table `warehouse_products`
--
ALTER TABLE `warehouse_products`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_warehouse_products_public_id` (`public_id`),
  ADD UNIQUE KEY `unique_warehouse_products_tenant_sku` (`tenant_id`,`sku`),
  ADD UNIQUE KEY `unique_warehouse_products_tenant_item_code` (`tenant_id`,`item_code`),
  ADD KEY `idx_warehouse_products_tenant` (`tenant_id`),
  ADD KEY `idx_warehouse_products_company` (`company_id`),
  ADD KEY `idx_warehouse_products_category_id` (`category_id`),
  ADD KEY `idx_warehouse_products_unit_id` (`unit_id`),
  ADD KEY `idx_warehouse_products_location_id` (`location_id`),
  ADD KEY `idx_warehouse_products_product_group` (`product_group_id`),
  ADD KEY `idx_wp_status` (`tenant_id`,`status`),
  ADD KEY `idx_wp_barcode` (`tenant_id`,`barcode`);

--
-- Indexes for table `warehouse_product_categories`
--
ALTER TABLE `warehouse_product_categories`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_warehouse_product_categories_public_id` (`public_id`),
  ADD UNIQUE KEY `unique_wpc_tenant_group_name` (`tenant_id`,`product_group_id`,`name`),
  ADD UNIQUE KEY `unique_wpc_tenant_group_running` (`tenant_id`,`product_group_id`,`running_no`),
  ADD KEY `idx_warehouse_product_categories_tenant` (`tenant_id`),
  ADD KEY `idx_wpc_product_group` (`product_group_id`);

--
-- Indexes for table `warehouse_product_groups`
--
ALTER TABLE `warehouse_product_groups`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_warehouse_product_groups_public_id` (`public_id`),
  ADD UNIQUE KEY `unique_warehouse_product_groups_tenant_name` (`tenant_id`,`name`),
  ADD UNIQUE KEY `unique_warehouse_product_groups_tenant_running` (`tenant_id`,`running_no`),
  ADD KEY `idx_warehouse_product_groups_tenant` (`tenant_id`);

--
-- Indexes for table `warehouse_product_lots`
--
ALTER TABLE `warehouse_product_lots`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_warehouse_product_lots_public_id` (`public_id`),
  ADD KEY `idx_warehouse_product_lots_tenant` (`tenant_id`),
  ADD KEY `idx_warehouse_product_lots_expiry` (`product_id`,`expiry_date`);

--
-- Indexes for table `warehouse_product_price_history`
--
ALTER TABLE `warehouse_product_price_history`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_wpph_public_id` (`public_id`),
  ADD KEY `idx_wpph_product` (`product_id`,`effective_date`),
  ADD KEY `idx_wpph_tenant` (`tenant_id`),
  ADD KEY `fk_wpph_changed_by` (`changed_by`);

--
-- Indexes for table `warehouse_receipts`
--
ALTER TABLE `warehouse_receipts`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_warehouse_receipts_public_id` (`public_id`),
  ADD UNIQUE KEY `unique_warehouse_receipts_tenant_no` (`tenant_id`,`receive_no`),
  ADD KEY `idx_warehouse_receipts_tenant` (`tenant_id`),
  ADD KEY `idx_warehouse_receipts_company` (`company_id`),
  ADD KEY `idx_warehouse_receipts_supplier` (`supplier_id`),
  ADD KEY `idx_warehouse_receipts_status` (`status`),
  ADD KEY `idx_warehouse_receipts_date` (`receive_date`);

--
-- Indexes for table `warehouse_receipt_items`
--
ALTER TABLE `warehouse_receipt_items`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_warehouse_receipt_items_public_id` (`public_id`),
  ADD KEY `idx_warehouse_receipt_items_receipt` (`receipt_id`),
  ADD KEY `idx_warehouse_receipt_items_product` (`product_id`),
  ADD KEY `idx_warehouse_receipt_items_tenant` (`tenant_id`);

--
-- Indexes for table `warehouse_requisitions`
--
ALTER TABLE `warehouse_requisitions`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_warehouse_requisitions_public_id` (`public_id`),
  ADD UNIQUE KEY `unique_warehouse_requisitions_tenant_no` (`tenant_id`,`req_no`),
  ADD KEY `idx_warehouse_requisitions_tenant` (`tenant_id`),
  ADD KEY `idx_warehouse_requisitions_company` (`company_id`),
  ADD KEY `idx_warehouse_requisitions_requester` (`requester_id`),
  ADD KEY `idx_warehouse_requisitions_status` (`status`),
  ADD KEY `idx_warehouse_requisitions_date` (`request_date`);

--
-- Indexes for table `warehouse_requisition_items`
--
ALTER TABLE `warehouse_requisition_items`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_warehouse_requisition_items_public_id` (`public_id`),
  ADD KEY `idx_warehouse_requisition_items_requisition` (`requisition_id`),
  ADD KEY `idx_warehouse_requisition_items_product` (`product_id`),
  ADD KEY `idx_warehouse_requisition_items_tenant` (`tenant_id`);

--
-- Indexes for table `warehouse_settings`
--
ALTER TABLE `warehouse_settings`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `uq_warehouse_settings_tenant_key` (`tenant_id`,`setting_key`),
  ADD KEY `idx_tenant` (`tenant_id`);

--
-- Indexes for table `warehouse_stock_issues`
--
ALTER TABLE `warehouse_stock_issues`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_warehouse_stock_issues_public_id` (`public_id`),
  ADD UNIQUE KEY `unique_warehouse_stock_issues_tenant_no` (`tenant_id`,`issue_no`),
  ADD KEY `idx_warehouse_stock_issues_tenant` (`tenant_id`),
  ADD KEY `idx_warehouse_stock_issues_company` (`company_id`),
  ADD KEY `idx_warehouse_stock_issues_status` (`status`),
  ADD KEY `idx_warehouse_stock_issues_date` (`issue_date`),
  ADD KEY `idx_wsi_destination` (`destination_location_id`);

--
-- Indexes for table `warehouse_stock_issue_items`
--
ALTER TABLE `warehouse_stock_issue_items`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_warehouse_stock_issue_items_public_id` (`public_id`),
  ADD KEY `idx_warehouse_stock_issue_items_issue` (`issue_id`),
  ADD KEY `idx_warehouse_stock_issue_items_product` (`product_id`),
  ADD KEY `idx_warehouse_stock_issue_items_tenant` (`tenant_id`);

--
-- Indexes for table `warehouse_stock_transactions`
--
ALTER TABLE `warehouse_stock_transactions`
  ADD PRIMARY KEY (`id`),
  ADD KEY `idx_warehouse_stock_transactions_tenant` (`tenant_id`),
  ADD KEY `idx_warehouse_stock_transactions_product` (`product_id`),
  ADD KEY `idx_warehouse_stock_transactions_product_date` (`product_id`,`transaction_date`),
  ADD KEY `idx_warehouse_stock_transactions_ref` (`ref_type`,`ref_id`),
  ADD KEY `idx_wst_location` (`location_id`),
  ADD KEY `idx_wst_tenant_type_date` (`tenant_id`,`transaction_type`,`transaction_date`);

--
-- Indexes for table `warehouse_suppliers`
--
ALTER TABLE `warehouse_suppliers`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_warehouse_suppliers_public_id` (`public_id`),
  ADD UNIQUE KEY `unique_warehouse_suppliers_tenant_code` (`tenant_id`,`supplier_code`),
  ADD KEY `idx_warehouse_suppliers_tenant` (`tenant_id`);

--
-- Indexes for table `warehouse_units`
--
ALTER TABLE `warehouse_units`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `unique_warehouse_units_public_id` (`public_id`),
  ADD UNIQUE KEY `unique_wu_tenant_group_name` (`tenant_id`,`product_group_id`,`name`),
  ADD UNIQUE KEY `unique_wu_tenant_group_running` (`tenant_id`,`product_group_id`,`running_no`),
  ADD KEY `idx_warehouse_units_tenant` (`tenant_id`),
  ADD KEY `idx_wu_product_group` (`product_group_id`);

--
-- AUTO_INCREMENT for dumped tables
--

--
-- AUTO_INCREMENT for table `accounts`
--
ALTER TABLE `accounts`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `admin_users`
--
ALTER TABLE `admin_users`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `admin_user_company_mappings`
--
ALTER TABLE `admin_user_company_mappings`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `audit_logs`
--
ALTER TABLE `audit_logs`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `companies`
--
ALTER TABLE `companies`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `custom_attributes`
--
ALTER TABLE `custom_attributes`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `custom_field_schemas`
--
ALTER TABLE `custom_field_schemas`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `dashboard_widgets`
--
ALTER TABLE `dashboard_widgets`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `engineering_bom_headers`
--
ALTER TABLE `engineering_bom_headers`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `engineering_bom_items`
--
ALTER TABLE `engineering_bom_items`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `engineering_bom_revisions`
--
ALTER TABLE `engineering_bom_revisions`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `engineering_change_requests`
--
ALTER TABLE `engineering_change_requests`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `engineering_modules`
--
ALTER TABLE `engineering_modules`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `engineering_module_mappings`
--
ALTER TABLE `engineering_module_mappings`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `engineering_parts`
--
ALTER TABLE `engineering_parts`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `error_logs`
--
ALTER TABLE `error_logs`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `field_security_matrices`
--
ALTER TABLE `field_security_matrices`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `integration_settings`
--
ALTER TABLE `integration_settings`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `lead_reason_settings`
--
ALTER TABLE `lead_reason_settings`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `notifications`
--
ALTER TABLE `notifications`
  MODIFY `id` int(10) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `oauth_tokens`
--
ALTER TABLE `oauth_tokens`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `openproject_bug_reports`
--
ALTER TABLE `openproject_bug_reports`
  MODIFY `id` bigint(20) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `quotations`
--
ALTER TABLE `quotations`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `roles`
--
ALTER TABLE `roles`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `routeman_kiosks`
--
ALTER TABLE `routeman_kiosks`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `routeman_kiosk_location_history`
--
ALTER TABLE `routeman_kiosk_location_history`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `routeman_machine_types`
--
ALTER TABLE `routeman_machine_types`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `routeman_machine_type_slots`
--
ALTER TABLE `routeman_machine_type_slots`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `routeman_planogram_slots`
--
ALTER TABLE `routeman_planogram_slots`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `routeman_planogram_versions`
--
ALTER TABLE `routeman_planogram_versions`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `routeman_planogram_version_slots`
--
ALTER TABLE `routeman_planogram_version_slots`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `routeman_refill_transaction_slots`
--
ALTER TABLE `routeman_refill_transaction_slots`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `routeman_restock_docs`
--
ALTER TABLE `routeman_restock_docs`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `routeman_return_docs`
--
ALTER TABLE `routeman_return_docs`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `routeman_return_items`
--
ALTER TABLE `routeman_return_items`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `routeman_routing_plans`
--
ALTER TABLE `routeman_routing_plans`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `routeman_service_jobs`
--
ALTER TABLE `routeman_service_jobs`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `schema_migrations`
--
ALTER TABLE `schema_migrations`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `staff`
--
ALTER TABLE `staff`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `tasks`
--
ALTER TABLE `tasks`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `tenants`
--
ALTER TABLE `tenants`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `ui_layouts`
--
ALTER TABLE `ui_layouts`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `warehouse_audits`
--
ALTER TABLE `warehouse_audits`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `warehouse_audit_items`
--
ALTER TABLE `warehouse_audit_items`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `warehouse_inventory_balances`
--
ALTER TABLE `warehouse_inventory_balances`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `warehouse_locations`
--
ALTER TABLE `warehouse_locations`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `warehouse_products`
--
ALTER TABLE `warehouse_products`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `warehouse_product_categories`
--
ALTER TABLE `warehouse_product_categories`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `warehouse_product_groups`
--
ALTER TABLE `warehouse_product_groups`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `warehouse_product_lots`
--
ALTER TABLE `warehouse_product_lots`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `warehouse_product_price_history`
--
ALTER TABLE `warehouse_product_price_history`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `warehouse_receipts`
--
ALTER TABLE `warehouse_receipts`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `warehouse_receipt_items`
--
ALTER TABLE `warehouse_receipt_items`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `warehouse_requisitions`
--
ALTER TABLE `warehouse_requisitions`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `warehouse_requisition_items`
--
ALTER TABLE `warehouse_requisition_items`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `warehouse_settings`
--
ALTER TABLE `warehouse_settings`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `warehouse_stock_issues`
--
ALTER TABLE `warehouse_stock_issues`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `warehouse_stock_issue_items`
--
ALTER TABLE `warehouse_stock_issue_items`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `warehouse_stock_transactions`
--
ALTER TABLE `warehouse_stock_transactions`
  MODIFY `id` bigint(20) UNSIGNED NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `warehouse_suppliers`
--
ALTER TABLE `warehouse_suppliers`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- AUTO_INCREMENT for table `warehouse_units`
--
ALTER TABLE `warehouse_units`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT;

--
-- Constraints for dumped tables
--

--
-- Constraints for table `companies`
--
ALTER TABLE `companies`
  ADD CONSTRAINT `fk_companies_tenant` FOREIGN KEY (`tenant_id`) REFERENCES `tenants` (`id`);

--
-- Constraints for table `engineering_bom_headers`
--
ALTER TABLE `engineering_bom_headers`
  ADD CONSTRAINT `fk_engineering_bom_headers_fg_module` FOREIGN KEY (`fg_module_id`) REFERENCES `engineering_modules` (`id`) ON DELETE SET NULL;

--
-- Constraints for table `engineering_bom_items`
--
ALTER TABLE `engineering_bom_items`
  ADD CONSTRAINT `fk_engineering_bom_items_module` FOREIGN KEY (`module_id`) REFERENCES `engineering_modules` (`id`),
  ADD CONSTRAINT `fk_engineering_bom_items_parent` FOREIGN KEY (`parent_item_id`) REFERENCES `engineering_bom_items` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_engineering_bom_items_part` FOREIGN KEY (`part_id`) REFERENCES `engineering_parts` (`id`),
  ADD CONSTRAINT `fk_engineering_bom_items_revision` FOREIGN KEY (`revision_id`) REFERENCES `engineering_bom_revisions` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `engineering_bom_revisions`
--
ALTER TABLE `engineering_bom_revisions`
  ADD CONSTRAINT `fk_engineering_bom_revisions_header` FOREIGN KEY (`header_id`) REFERENCES `engineering_bom_headers` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `engineering_change_requests`
--
ALTER TABLE `engineering_change_requests`
  ADD CONSTRAINT `fk_engineering_change_requests_current_part` FOREIGN KEY (`current_part_id`) REFERENCES `engineering_parts` (`id`),
  ADD CONSTRAINT `fk_engineering_change_requests_header` FOREIGN KEY (`bom_header_id`) REFERENCES `engineering_bom_headers` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_engineering_change_requests_item` FOREIGN KEY (`bom_item_id`) REFERENCES `engineering_bom_items` (`id`),
  ADD CONSTRAINT `fk_engineering_change_requests_proposed_part` FOREIGN KEY (`proposed_part_id`) REFERENCES `engineering_parts` (`id`);

--
-- Constraints for table `engineering_module_mappings`
--
ALTER TABLE `engineering_module_mappings`
  ADD CONSTRAINT `fk_engineering_module_mappings_module` FOREIGN KEY (`module_id`) REFERENCES `engineering_modules` (`id`) ON DELETE SET NULL;

--
-- Constraints for table `engineering_parts`
--
ALTER TABLE `engineering_parts`
  ADD CONSTRAINT `fk_engineering_parts_alternate_for` FOREIGN KEY (`alternate_for_part_id`) REFERENCES `engineering_parts` (`id`) ON DELETE SET NULL;

--
-- Constraints for table `routeman_kiosks`
--
ALTER TABLE `routeman_kiosks`
  ADD CONSTRAINT `fk_rk_location` FOREIGN KEY (`location_id`) REFERENCES `warehouse_locations` (`id`),
  ADD CONSTRAINT `fk_rk_mtype` FOREIGN KEY (`machine_type_id`) REFERENCES `routeman_machine_types` (`id`),
  ADD CONSTRAINT `fk_rk_routeman` FOREIGN KEY (`assigned_routeman_id`) REFERENCES `admin_users` (`id`) ON DELETE SET NULL;

--
-- Constraints for table `routeman_kiosk_location_history`
--
ALTER TABLE `routeman_kiosk_location_history`
  ADD CONSTRAINT `fk_rklh_kiosk` FOREIGN KEY (`kiosk_id`) REFERENCES `routeman_kiosks` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_rklh_recorded_by` FOREIGN KEY (`recorded_by`) REFERENCES `admin_users` (`id`) ON DELETE SET NULL;

--
-- Constraints for table `routeman_machine_type_slots`
--
ALTER TABLE `routeman_machine_type_slots`
  ADD CONSTRAINT `fk_mts_product` FOREIGN KEY (`product_id`) REFERENCES `warehouse_products` (`id`),
  ADD CONSTRAINT `fk_mts_type` FOREIGN KEY (`machine_type_id`) REFERENCES `routeman_machine_types` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `routeman_planogram_slots`
--
ALTER TABLE `routeman_planogram_slots`
  ADD CONSTRAINT `fk_rps_kiosk` FOREIGN KEY (`kiosk_id`) REFERENCES `routeman_kiosks` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_rps_product` FOREIGN KEY (`product_id`) REFERENCES `warehouse_products` (`id`);

--
-- Constraints for table `routeman_planogram_versions`
--
ALTER TABLE `routeman_planogram_versions`
  ADD CONSTRAINT `fk_rpv_created_by` FOREIGN KEY (`created_by`) REFERENCES `admin_users` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_rpv_kiosk` FOREIGN KEY (`kiosk_id`) REFERENCES `routeman_kiosks` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `routeman_planogram_version_slots`
--
ALTER TABLE `routeman_planogram_version_slots`
  ADD CONSTRAINT `fk_rpvs_product` FOREIGN KEY (`product_id`) REFERENCES `warehouse_products` (`id`),
  ADD CONSTRAINT `fk_rpvs_version` FOREIGN KEY (`version_id`) REFERENCES `routeman_planogram_versions` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `routeman_refill_transaction_slots`
--
ALTER TABLE `routeman_refill_transaction_slots`
  ADD CONSTRAINT `fk_rrts_doc` FOREIGN KEY (`restock_doc_id`) REFERENCES `routeman_restock_docs` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_rrts_kiosk` FOREIGN KEY (`kiosk_id`) REFERENCES `routeman_kiosks` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_rrts_product` FOREIGN KEY (`product_id`) REFERENCES `warehouse_products` (`id`) ON DELETE SET NULL;

--
-- Constraints for table `routeman_restock_docs`
--
ALTER TABLE `routeman_restock_docs`
  ADD CONSTRAINT `fk_rrd_kiosk` FOREIGN KEY (`kiosk_id`) REFERENCES `routeman_kiosks` (`id`),
  ADD CONSTRAINT `fk_rrd_routeman` FOREIGN KEY (`routeman_id`) REFERENCES `admin_users` (`id`),
  ADD CONSTRAINT `fk_rrd_truck` FOREIGN KEY (`truck_location_id`) REFERENCES `warehouse_locations` (`id`);

--
-- Constraints for table `routeman_routing_plans`
--
ALTER TABLE `routeman_routing_plans`
  ADD CONSTRAINT `fk_rrp_created_by` FOREIGN KEY (`created_by`) REFERENCES `admin_users` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_rrp_routeman` FOREIGN KEY (`routeman_id`) REFERENCES `admin_users` (`id`);

--
-- Constraints for table `routeman_service_jobs`
--
ALTER TABLE `routeman_service_jobs`
  ADD CONSTRAINT `fk_rsj_doc` FOREIGN KEY (`restock_doc_id`) REFERENCES `routeman_restock_docs` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_rsj_kiosk` FOREIGN KEY (`kiosk_id`) REFERENCES `routeman_kiosks` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_rsj_plan` FOREIGN KEY (`routing_plan_id`) REFERENCES `routeman_routing_plans` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_rsj_routeman` FOREIGN KEY (`routeman_id`) REFERENCES `admin_users` (`id`);

--
-- Constraints for table `warehouse_audit_items`
--
ALTER TABLE `warehouse_audit_items`
  ADD CONSTRAINT `fk_warehouse_audit_items_audit` FOREIGN KEY (`audit_id`) REFERENCES `warehouse_audits` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_warehouse_audit_items_product` FOREIGN KEY (`product_id`) REFERENCES `warehouse_products` (`id`);

--
-- Constraints for table `warehouse_inventory_balances`
--
ALTER TABLE `warehouse_inventory_balances`
  ADD CONSTRAINT `fk_wib_location` FOREIGN KEY (`location_id`) REFERENCES `warehouse_locations` (`id`),
  ADD CONSTRAINT `fk_wib_product` FOREIGN KEY (`product_id`) REFERENCES `warehouse_products` (`id`);

--
-- Constraints for table `warehouse_locations`
--
ALTER TABLE `warehouse_locations`
  ADD CONSTRAINT `fk_wl_assigned_user` FOREIGN KEY (`assigned_user_id`) REFERENCES `admin_users` (`id`) ON DELETE SET NULL;

--
-- Constraints for table `warehouse_products`
--
ALTER TABLE `warehouse_products`
  ADD CONSTRAINT `fk_warehouse_products_category` FOREIGN KEY (`category_id`) REFERENCES `warehouse_product_categories` (`id`),
  ADD CONSTRAINT `fk_warehouse_products_location` FOREIGN KEY (`location_id`) REFERENCES `warehouse_locations` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_warehouse_products_product_group` FOREIGN KEY (`product_group_id`) REFERENCES `warehouse_product_groups` (`id`),
  ADD CONSTRAINT `fk_warehouse_products_unit` FOREIGN KEY (`unit_id`) REFERENCES `warehouse_units` (`id`);

--
-- Constraints for table `warehouse_product_categories`
--
ALTER TABLE `warehouse_product_categories`
  ADD CONSTRAINT `fk_wpc_product_group` FOREIGN KEY (`product_group_id`) REFERENCES `warehouse_product_groups` (`id`);

--
-- Constraints for table `warehouse_product_lots`
--
ALTER TABLE `warehouse_product_lots`
  ADD CONSTRAINT `fk_wpl_product` FOREIGN KEY (`product_id`) REFERENCES `warehouse_products` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `warehouse_product_price_history`
--
ALTER TABLE `warehouse_product_price_history`
  ADD CONSTRAINT `fk_wpph_changed_by` FOREIGN KEY (`changed_by`) REFERENCES `admin_users` (`id`) ON DELETE SET NULL,
  ADD CONSTRAINT `fk_wpph_product` FOREIGN KEY (`product_id`) REFERENCES `warehouse_products` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `warehouse_receipts`
--
ALTER TABLE `warehouse_receipts`
  ADD CONSTRAINT `fk_warehouse_receipts_supplier` FOREIGN KEY (`supplier_id`) REFERENCES `warehouse_suppliers` (`id`) ON DELETE SET NULL;

--
-- Constraints for table `warehouse_receipt_items`
--
ALTER TABLE `warehouse_receipt_items`
  ADD CONSTRAINT `fk_warehouse_receipt_items_product` FOREIGN KEY (`product_id`) REFERENCES `warehouse_products` (`id`),
  ADD CONSTRAINT `fk_warehouse_receipt_items_receipt` FOREIGN KEY (`receipt_id`) REFERENCES `warehouse_receipts` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `warehouse_requisition_items`
--
ALTER TABLE `warehouse_requisition_items`
  ADD CONSTRAINT `fk_warehouse_requisition_items_product` FOREIGN KEY (`product_id`) REFERENCES `warehouse_products` (`id`),
  ADD CONSTRAINT `fk_warehouse_requisition_items_requisition` FOREIGN KEY (`requisition_id`) REFERENCES `warehouse_requisitions` (`id`) ON DELETE CASCADE;

--
-- Constraints for table `warehouse_stock_issues`
--
ALTER TABLE `warehouse_stock_issues`
  ADD CONSTRAINT `fk_wsi_destination` FOREIGN KEY (`destination_location_id`) REFERENCES `warehouse_locations` (`id`);

--
-- Constraints for table `warehouse_stock_issue_items`
--
ALTER TABLE `warehouse_stock_issue_items`
  ADD CONSTRAINT `fk_warehouse_stock_issue_items_issue` FOREIGN KEY (`issue_id`) REFERENCES `warehouse_stock_issues` (`id`) ON DELETE CASCADE,
  ADD CONSTRAINT `fk_warehouse_stock_issue_items_product` FOREIGN KEY (`product_id`) REFERENCES `warehouse_products` (`id`);

--
-- Constraints for table `warehouse_stock_transactions`
--
ALTER TABLE `warehouse_stock_transactions`
  ADD CONSTRAINT `fk_warehouse_stock_transactions_product` FOREIGN KEY (`product_id`) REFERENCES `warehouse_products` (`id`);

--
-- Constraints for table `warehouse_units`
--
ALTER TABLE `warehouse_units`
  ADD CONSTRAINT `fk_wu_product_group` FOREIGN KEY (`product_group_id`) REFERENCES `warehouse_product_groups` (`id`);
--
-- Database: `platform-central`
--
CREATE DATABASE IF NOT EXISTS `platform-central` DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_uca1400_ai_ci;
USE `platform-central`;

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
  `password_hash` varchar(255) NOT NULL,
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
  ADD UNIQUE KEY `uk_tenants_slug` (`slug`);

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
  ADD UNIQUE KEY `uq_tsl_system_remote` (`system`,`remote_public_id`);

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
