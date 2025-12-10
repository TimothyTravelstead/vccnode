/*M!999999\- enable the sandbox mode */ 
-- MariaDB dump 10.19  Distrib 10.5.29-MariaDB, for debian-linux-gnu (x86_64)
--
-- Host: localhost    Database: dgqtkqjasj
-- ------------------------------------------------------
-- Server version	10.5.29-MariaDB-deb11-log

/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;
/*!40103 SET @OLD_TIME_ZONE=@@TIME_ZONE */;
/*!40103 SET TIME_ZONE='+00:00' */;
/*!40014 SET @OLD_UNIQUE_CHECKS=@@UNIQUE_CHECKS, UNIQUE_CHECKS=0 */;
/*!40014 SET @OLD_FOREIGN_KEY_CHECKS=@@FOREIGN_KEY_CHECKS, FOREIGN_KEY_CHECKS=0 */;
/*!40101 SET @OLD_SQL_MODE=@@SQL_MODE, SQL_MODE='NO_AUTO_VALUE_ON_ZERO' */;
/*!40111 SET @OLD_SQL_NOTES=@@SQL_NOTES, SQL_NOTES=0 */;

--
-- Temporary table structure for view `active_training_sessions`
--

DROP TABLE IF EXISTS `active_training_sessions`;
/*!50001 DROP VIEW IF EXISTS `active_training_sessions`*/;
SET @saved_cs_client     = @@character_set_client;
SET character_set_client = utf8mb4;
/*!50001 CREATE VIEW `active_training_sessions` AS SELECT
 1 AS `session_id`,
  1 AS `user_name`,
  1 AS `role_type`,
  1 AS `training_room_id`,
  1 AS `trainer_id`,
  1 AS `trainee_list`,
  1 AS `socket_id`,
  1 AS `connection_status`,
  1 AS `last_activity`,
  1 AS `FirstName`,
  1 AS `LastName`,
  1 AS `volunteer_logged_on` */;
SET character_set_client = @saved_cs_client;

--
-- Table structure for table `active_users`
--

DROP TABLE IF EXISTS `active_users`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `active_users` (
  `user_id` int(11) NOT NULL,
  `status` varchar(20) NOT NULL DEFAULT 'online',
  `last_activity` timestamp NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`user_id`),
  KEY `idx_last_activity` (`last_activity`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Temporary table structure for view `active_volunteer_sessions`
--

DROP TABLE IF EXISTS `active_volunteer_sessions`;
/*!50001 DROP VIEW IF EXISTS `active_volunteer_sessions`*/;
SET @saved_cs_client     = @@character_set_client;
SET character_set_client = utf8mb4;
/*!50001 CREATE VIEW `active_volunteer_sessions` AS SELECT
 1 AS `session_id`,
  1 AS `user_name`,
  1 AS `role_type`,
  1 AS `socket_id`,
  1 AS `connection_status`,
  1 AS `last_activity`,
  1 AS `created_at`,
  1 AS `FirstName`,
  1 AS `LastName`,
  1 AS `volunteer_logged_on`,
  1 AS `session_status` */;
SET character_set_client = @saved_cs_client;

--
-- Table structure for table `areacodes`
--

DROP TABLE IF EXISTS `areacodes`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `areacodes` (
  `npa` varchar(3) NOT NULL,
  `nxx` varchar(3) NOT NULL,
  `x` varchar(20) NOT NULL,
  `exch` varchar(10) NOT NULL,
  `rc` varchar(40) NOT NULL,
  `region` char(2) NOT NULL,
  `switch` varchar(12) NOT NULL,
  `switchname` varchar(20) NOT NULL,
  `switchtype` varchar(10) NOT NULL,
  `ocn` varchar(8) NOT NULL,
  `company-name` varchar(30) NOT NULL,
  `company-type` char(1) NOT NULL,
  `ilec-ocn` varchar(8) NOT NULL,
  `ilec-name` varchar(20) NOT NULL,
  `lata` varchar(6) NOT NULL,
  `rc-v` int(11) NOT NULL,
  `rc-h` int(11) NOT NULL,
  `lat` decimal(20,16) NOT NULL,
  `lon` decimal(20,16) NOT NULL,
  `effdate` datetime NOT NULL,
  `discdate` datetime NOT NULL,
  `udate` datetime NOT NULL,
  `Location` varchar(50) NOT NULL,
  KEY `npa` (`npa`),
  KEY `nxx` (`nxx`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `blockedcallers`
--

DROP TABLE IF EXISTS `blockedcallers`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `blockedcallers` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `UniqueCallerID` varchar(80) DEFAULT NULL,
  `blocked` int(11) DEFAULT NULL COMMENT '1 = blocked',
  `addedTime` timestamp NOT NULL DEFAULT current_timestamp(),
  `modifiedTime` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `blockStartTime` timestamp NOT NULL DEFAULT current_timestamp(),
  `blockEndTime` timestamp NOT NULL DEFAULT current_timestamp(),
  `blockedBy` varchar(45) NOT NULL DEFAULT '',
  `name` varchar(30) DEFAULT NULL,
  `userID` varchar(20) DEFAULT NULL,
  `message` text DEFAULT NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=170 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `blocklist`
--

DROP TABLE IF EXISTS `blocklist`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `blocklist` (
  `IDNum` int(11) NOT NULL AUTO_INCREMENT,
  `Date` timestamp NOT NULL DEFAULT current_timestamp(),
  `PhoneNumber` char(12) NOT NULL DEFAULT '',
  `Type` char(5) NOT NULL COMMENT 'Admin or User',
  `Message` text NOT NULL,
  `UserName` varchar(45) NOT NULL COMMENT 'UserID of Person Entering the Block',
  `InternetNumber` tinyint(4) DEFAULT 0,
  PRIMARY KEY (`PhoneNumber`),
  UNIQUE KEY `IDNum` (`IDNum`),
  KEY `Date` (`Date`,`Type`,`UserName`)
) ENGINE=InnoDB AUTO_INCREMENT=4875 DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `bulklog`
--

DROP TABLE IF EXISTS `bulklog`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `bulklog` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `UserName` varchar(45) DEFAULT NULL,
  `Date` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `bulkSetID` int(11) DEFAULT NULL,
  `ResourceID` int(11) DEFAULT NULL,
  `Status` varchar(245) DEFAULT NULL,
  `emailAddress` varchar(200) NOT NULL,
  PRIMARY KEY (`id`),
  KEY `UserName` (`UserName`),
  KEY `Date` (`Date`),
  KEY `bulkSetID` (`bulkSetID`),
  KEY `ResourceID` (`ResourceID`)
) ENGINE=InnoDB AUTO_INCREMENT=64689 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `bulksets`
--

DROP TABLE IF EXISTS `bulksets`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `bulksets` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `UserName` varchar(45) DEFAULT NULL,
  `Date` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `ResourcesIncluded` int(11) DEFAULT NULL,
  `ResourcesEmailed` int(11) DEFAULT NULL,
  `ResourcesErrors` int(11) DEFAULT NULL,
  `Status` varchar(10) DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `UserName` (`UserName`),
  KEY `Date` (`Date`)
) ENGINE=InnoDB AUTO_INCREMENT=735 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `callconflictlog`
--

DROP TABLE IF EXISTS `callconflictlog`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `callconflictlog` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `CallSid` varchar(80) DEFAULT NULL,
  `AnsweringVolunteer` varchar(20) DEFAULT NULL,
  `Volunteer` varchar(20) DEFAULT NULL,
  `TimeStamp` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=389 DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `callcontrol`
--

DROP TABLE IF EXISTS `callcontrol`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `callcontrol` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `user_id` varchar(50) NOT NULL,
  `logged_on_status` int(11) NOT NULL,
  `can_receive_calls` tinyint(1) DEFAULT 1,
  `can_receive_chats` tinyint(1) DEFAULT 1,
  `added_at` timestamp NOT NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `user_id` (`user_id`),
  KEY `idx_user_id` (`user_id`),
  KEY `idx_calls` (`can_receive_calls`),
  KEY `idx_chats` (`can_receive_chats`)
) ENGINE=InnoDB AUTO_INCREMENT=216 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='Controls which users can receive calls and chats';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `callerhistory`
--

DROP TABLE IF EXISTS `callerhistory`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `callerhistory` (
  `CallerID` char(14) NOT NULL,
  `Location` varchar(40) NOT NULL,
  `Date` date NOT NULL,
  `Time` time NOT NULL,
  `Hotline` varchar(30) NOT NULL,
  `Length` time NOT NULL,
  `Category` varchar(255) DEFAULT NULL,
  `Blocked` int(11) NOT NULL,
  `VolunteerID` varchar(45) NOT NULL,
  `Message` text NOT NULL,
  `CALLSID` varchar(40) NOT NULL,
  `callStart` timestamp NULL DEFAULT NULL,
  `callEnd` timestamp NULL DEFAULT NULL,
  `intoQueue` timestamp NULL DEFAULT NULL,
  `outOfQueue` timestamp NULL DEFAULT NULL,
  `queueMessages` int(11) DEFAULT NULL,
  PRIMARY KEY (`CALLSID`),
  KEY `idx_callerid_date` (`CallerID`,`Date`),
  KEY `idx_date_time` (`Date`,`Time`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `callerhistory2`
--

DROP TABLE IF EXISTS `callerhistory2`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `callerhistory2` (
  `CallerID` char(14) NOT NULL,
  `Location` varchar(40) NOT NULL,
  `Date` date NOT NULL,
  `Time` time NOT NULL,
  `Hotline` varchar(30) NOT NULL,
  `Length` time NOT NULL,
  `Category` varchar(255) DEFAULT NULL,
  `Blocked` int(11) NOT NULL,
  `VolunteerID` varchar(45) NOT NULL,
  `Message` text NOT NULL,
  `CALLSID` varchar(40) NOT NULL,
  `callStart` timestamp NULL DEFAULT NULL,
  `callEnd` timestamp NULL DEFAULT NULL,
  `intoQueue` timestamp NULL DEFAULT NULL,
  `outOfQueue` timestamp NULL DEFAULT NULL,
  `queueMessages` int(11) DEFAULT NULL,
  PRIMARY KEY (`CALLSID`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `callerhistorybackup`
--

DROP TABLE IF EXISTS `callerhistorybackup`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `callerhistorybackup` (
  `CallerID` char(14) NOT NULL,
  `Location` varchar(40) NOT NULL,
  `Date` date NOT NULL,
  `Time` time NOT NULL,
  `Hotline` varchar(30) NOT NULL,
  `Length` time NOT NULL,
  `Category` varchar(255) DEFAULT NULL,
  `Blocked` int(11) NOT NULL,
  `VolunteerID` varchar(45) NOT NULL,
  `Message` text NOT NULL,
  `CALLSID` varchar(40) NOT NULL,
  `callStart` timestamp NULL DEFAULT NULL,
  `callEnd` timestamp NULL DEFAULT NULL,
  `intoQueue` timestamp NULL DEFAULT NULL,
  `outOfQueue` timestamp NULL DEFAULT NULL,
  `queueMessages` int(11) DEFAULT NULL,
  PRIMARY KEY (`CALLSID`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `callers`
--

DROP TABLE IF EXISTS `callers`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `callers` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `userID` char(20) DEFAULT NULL,
  `name` varchar(30) CHARACTER SET latin1 COLLATE latin1_swedish_ci DEFAULT NULL,
  `avatarID` text DEFAULT NULL,
  `chatRoomID` int(11) DEFAULT NULL,
  `ipAddress` varchar(20) DEFAULT NULL,
  `status` int(11) DEFAULT NULL COMMENT '0 is logged off, 1 is loggedon',
  `modified` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `moderator` int(11) DEFAULT NULL COMMENT '1 = Moderator, 2 = SuperModerator (not on user list in the room)',
  `lastPullTime` timestamp NULL DEFAULT NULL,
  `sendToChat` blob DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `userRoom` (`userID`,`chatRoomID`),
  KEY `idx_callers_modified_status` (`modified`,`status`,`chatRoomID`)
) ENGINE=InnoDB AUTO_INCREMENT=1636199 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `calllog`
--

DROP TABLE IF EXISTS `calllog`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `calllog` (
  `RecordID` int(11) NOT NULL AUTO_INCREMENT,
  `Desk` char(2) DEFAULT NULL,
  `FirstName` varchar(40) DEFAULT NULL,
  `LastName` varchar(40) DEFAULT NULL,
  `VOLUNTEER` varchar(120) DEFAULT NULL,
  `DATE` date DEFAULT NULL,
  `StartTime` datetime DEFAULT NULL,
  `EndTime` datetime DEFAULT NULL,
  `TIME` time DEFAULT NULL,
  `GENDER` char(20) DEFAULT NULL,
  `AGE` varchar(20) DEFAULT NULL,
  `VolunteerRating` char(8) DEFAULT NULL,
  `INFO` text DEFAULT NULL,
  `HOTLINE` char(1) DEFAULT NULL,
  `BISEXUAL` char(1) DEFAULT NULL,
  `COMMUNITY` char(1) DEFAULT NULL,
  `SUPPORT` char(1) DEFAULT NULL,
  `SOCIAL` char(1) DEFAULT NULL,
  `YOUTH` char(1) DEFAULT NULL,
  `BUSINESS` char(1) DEFAULT NULL,
  `RELIGION` char(1) DEFAULT NULL,
  `HEALTH` char(1) DEFAULT NULL,
  `AIDS` char(1) DEFAULT NULL,
  `MEDIA` char(1) DEFAULT NULL,
  `BOOKSTORE` char(1) DEFAULT NULL,
  `CRISIS` char(1) DEFAULT NULL,
  `LEGAL` char(1) DEFAULT NULL,
  `RECOVERY` char(1) DEFAULT NULL,
  `SPORTS` char(1) DEFAULT NULL,
  `STUDENT` char(1) DEFAULT NULL,
  `BARS` char(1) DEFAULT NULL,
  `RESTAURANT` char(1) DEFAULT NULL,
  `ALUMNI` char(1) DEFAULT NULL,
  `CULTURAL` char(1) DEFAULT NULL,
  `COUNSELING` char(1) DEFAULT NULL,
  `PROFESSIONAL` char(1) DEFAULT NULL,
  `POLITICAL` char(1) DEFAULT NULL,
  `FUNDRAISE` char(1) DEFAULT NULL,
  `HOTEL` char(1) DEFAULT NULL,
  `TERMINATE` char(15) DEFAULT NULL,
  `GOT_NUMBER` char(20) DEFAULT NULL,
  `NOTE` text DEFAULT NULL,
  `AREA` varchar(30) DEFAULT NULL,
  `STATE` char(2) DEFAULT NULL,
  `CITY` varchar(120) DEFAULT NULL,
  `Zip` char(10) DEFAULT NULL,
  `COMEOUT` char(1) DEFAULT NULL,
  `RELATION` char(1) DEFAULT NULL,
  `SUICIDE` char(1) DEFAULT NULL,
  `RUNAWAY` char(1) DEFAULT NULL,
  `VIOLENCE` char(1) DEFAULT NULL,
  `PARENT` char(1) DEFAULT NULL,
  `AIDS_HIV` char(1) DEFAULT NULL,
  `SELF_EST` char(1) DEFAULT NULL,
  `SYSTIME` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `OTHER` char(1) DEFAULT NULL,
  `GLBTNHC_Program` char(20) DEFAULT NULL,
  `TRANSGENDER` char(1) DEFAULT NULL,
  `SEXINFO` char(1) DEFAULT NULL,
  `TGENDER` char(1) DEFAULT NULL,
  `LESBIAN` char(1) DEFAULT NULL,
  `endStatus` int(11) DEFAULT NULL,
  `callHistoryCountry` varchar(30) DEFAULT NULL,
  `CallLogNotes` varchar(500) DEFAULT NULL,
  `CallSid` varchar(40) DEFAULT NULL,
  `Ethnicity` varchar(40) DEFAULT NULL,
  `Senior_Housing` int(11) DEFAULT NULL,
  `Senior_Meals` int(11) DEFAULT NULL,
  `Senior_Medical` int(11) DEFAULT NULL,
  `Senior_Legal` int(11) DEFAULT NULL,
  `Senior_Transportation` int(11) DEFAULT NULL,
  `Senior_Social` int(11) DEFAULT NULL,
  `Senior_Support` int(11) DEFAULT NULL,
  `SENIOR` char(1) DEFAULT NULL,
  `Senior_None` int(11) DEFAULT NULL,
  `Internet_Google` int(11) DEFAULT NULL,
  `Internet_Facebook` int(11) DEFAULT NULL,
  `Internet_Twitter` int(11) DEFAULT NULL,
  `Internet_Instagram` int(11) DEFAULT NULL,
  `Internet_Other` int(11) DEFAULT NULL,
  `Internet_Unknown` int(11) DEFAULT NULL,
  PRIMARY KEY (`RecordID`),
  KEY `CallSid` (`CallSid`)
) ENGINE=InnoDB AUTO_INCREMENT=180288 DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `callrouting`
--

DROP TABLE IF EXISTS `callrouting`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `callrouting` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `CallSid` varchar(80) NOT NULL DEFAULT '',
  `Volunteer` varchar(20) DEFAULT '',
  `Date` timestamp NOT NULL DEFAULT current_timestamp(),
  `callObject` blob DEFAULT NULL,
  `callStatus` varchar(20) DEFAULT NULL,
  `translatorCallSid` varchar(80) DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `CallSid` (`CallSid`),
  KEY `Volunteer` (`Volunteer`),
  KEY `Date` (`Date`),
  KEY `idx_callsid_id` (`CallSid`,`id`)
) ENGINE=InnoDB AUTO_INCREMENT=1112315 DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `chat`
--

DROP TABLE IF EXISTS `chat`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `chat` (
  `ChatTime` timestamp NOT NULL DEFAULT current_timestamp(),
  `CallerID` char(20) NOT NULL,
  `Status` int(11) NOT NULL,
  `Name` text NOT NULL,
  `Text` text NOT NULL,
  `MessageNumber` int(11) NOT NULL AUTO_INCREMENT,
  `callerDelivered` int(11) DEFAULT NULL,
  `volunteerDelivered` int(11) DEFAULT NULL,
  PRIMARY KEY (`MessageNumber`),
  KEY `idx_callerid` (`CallerID`),
  KEY `idx_callerid_delivered` (`CallerID`,`volunteerDelivered`,`callerDelivered`)
) ENGINE=InnoDB AUTO_INCREMENT=221102 DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `chat_cleanup_log`
--

DROP TABLE IF EXISTS `chat_cleanup_log`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `chat_cleanup_log` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `chatRoomID` varchar(255) NOT NULL,
  `messages_deleted` int(11) DEFAULT 0,
  `cleanup_time` timestamp NOT NULL DEFAULT current_timestamp(),
  `cleanup_reason` varchar(255) DEFAULT 'Inactive room cleanup',
  PRIMARY KEY (`id`),
  KEY `idx_chatroom_cleanup` (`chatRoomID`),
  KEY `idx_cleanup_time` (`cleanup_time`)
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `chatstatus`
--

DROP TABLE IF EXISTS `chatstatus`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `chatstatus` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `Date` timestamp NULL DEFAULT current_timestamp(),
  `callerID` varchar(40) NOT NULL DEFAULT '',
  `callerTyping` int(11) DEFAULT NULL,
  `volunteerTyping` int(11) DEFAULT NULL,
  `callerBrowser` varchar(20) DEFAULT NULL,
  `callerBrowserVersion` varchar(20) DEFAULT NULL,
  `callerComputerType` varchar(20) DEFAULT NULL,
  `callerOS` varchar(20) DEFAULT NULL,
  `allBrowserData` longtext DEFAULT NULL,
  `chatStatus` varchar(20) DEFAULT NULL,
  `browserStatus` varchar(20) DEFAULT NULL,
  `UniqueCallerID` varchar(80) DEFAULT NULL,
  `ReferringSite` varchar(200) DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `idx_callerid` (`callerID`)
) ENGINE=InnoDB AUTO_INCREMENT=610371 DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `chattext`
--

DROP TABLE IF EXISTS `chattext`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `chattext` (
  `Menu` char(60) NOT NULL,
  `Text` text NOT NULL,
  `OrderNumber` int(11) DEFAULT NULL,
  UNIQUE KEY `Menu` (`Menu`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `errorlog`
--

DROP TABLE IF EXISTS `errorlog`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `errorlog` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `Date` timestamp NULL DEFAULT current_timestamp(),
  `Routine` text DEFAULT NULL,
  `CallSid` varchar(80) DEFAULT '',
  `Volunteer` varchar(80) DEFAULT NULL,
  `ErrorMessage` blob DEFAULT NULL,
  `SessionVariables` blob DEFAULT NULL,
  `RequestVariables` blob DEFAULT NULL,
  `query` blob DEFAULT NULL,
  `result` blob DEFAULT NULL,
  `Type` varchar(20) DEFAULT NULL COMMENT 'OK or ERROR',
  PRIMARY KEY (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=130468 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `groupchat`
--

DROP TABLE IF EXISTS `groupchat`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `groupchat` (
  `MessageNumber` bigint(20) NOT NULL AUTO_INCREMENT,
  `ChatTime` timestamp NOT NULL DEFAULT current_timestamp(),
  `userID` char(20) NOT NULL DEFAULT '',
  `Status` int(11) NOT NULL,
  `Name` text DEFAULT NULL,
  `Text` text DEFAULT NULL,
  `callerDelivered` int(11) DEFAULT NULL,
  `volunteerDelivered` int(11) DEFAULT NULL,
  `chatRoomID` int(11) DEFAULT NULL,
  `highlightMessage` int(11) DEFAULT NULL,
  `deleteMessage` int(11) DEFAULT NULL,
  `Modified` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`MessageNumber`),
  KEY `idx_groupchat_chatroom` (`chatRoomID`),
  KEY `idx_groupchat_chatroom_msgnum` (`chatRoomID`,`MessageNumber`)
) ENGINE=InnoDB AUTO_INCREMENT=644282 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `groupchat_auth_tokens`
--

DROP TABLE IF EXISTS `groupchat_auth_tokens`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `groupchat_auth_tokens` (
  `token` varchar(64) NOT NULL,
  `user_id` varchar(50) NOT NULL,
  `is_moderator` tinyint(1) NOT NULL,
  `user_name` varchar(100) DEFAULT NULL,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `expires_at` timestamp NOT NULL DEFAULT '0000-00-00 00:00:00',
  `used` tinyint(1) DEFAULT 0,
  `ip_address` varchar(45) DEFAULT NULL,
  PRIMARY KEY (`token`),
  KEY `idx_expires` (`expires_at`),
  KEY `idx_user` (`user_id`),
  KEY `idx_used` (`used`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `groupchatim`
--

DROP TABLE IF EXISTS `groupchatim`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `groupchatim` (
  `ChatTime` timestamp NOT NULL DEFAULT current_timestamp(),
  `imTo` varchar(45) NOT NULL DEFAULT '',
  `imFrom` varchar(45) NOT NULL DEFAULT '',
  `Text` text NOT NULL,
  `MessageNumber` int(11) NOT NULL AUTO_INCREMENT,
  `ToDelivered` int(11) DEFAULT NULL,
  `FromDelivered` int(11) DEFAULT NULL,
  PRIMARY KEY (`MessageNumber`)
) ENGINE=InnoDB AUTO_INCREMENT=66855 DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `groupchatrooms`
--

DROP TABLE IF EXISTS `groupchatrooms`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `groupchatrooms` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `Name` varchar(40) DEFAULT NULL,
  `URL` varchar(120) DEFAULT NULL,
  `Open` int(11) DEFAULT NULL,
  `URL2` varchar(120) DEFAULT NULL,
  `URL3` varchar(120) DEFAULT NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=5 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `groupchatstatus`
--

DROP TABLE IF EXISTS `groupchatstatus`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `groupchatstatus` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `Date` timestamp NULL DEFAULT current_timestamp(),
  `userID` varchar(40) CHARACTER SET utf8 COLLATE utf8_general_ci NOT NULL DEFAULT '',
  `callerBrowser` varchar(20) CHARACTER SET utf8 COLLATE utf8_general_ci DEFAULT NULL,
  `callerBrowserVersion` varchar(20) CHARACTER SET utf8 COLLATE utf8_general_ci DEFAULT NULL,
  `callerComputerType` varchar(20) CHARACTER SET utf8 COLLATE utf8_general_ci DEFAULT NULL,
  `callerOS` varchar(20) CHARACTER SET utf8 COLLATE utf8_general_ci DEFAULT NULL,
  `sendToChat` blob DEFAULT NULL,
  `UniqueCallerID` varchar(80) CHARACTER SET utf8 COLLATE utf8_general_ci DEFAULT NULL,
  `ReferringSite` varchar(200) CHARACTER SET utf8 COLLATE utf8_general_ci DEFAULT NULL,
  `chatRoomID` int(11) DEFAULT NULL,
  `lastPullTime` timestamp NULL DEFAULT NULL,
  `lastMessagePullTime` int(11) DEFAULT NULL,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=80793 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `groupchattimeouts`
--

DROP TABLE IF EXISTS `groupchattimeouts`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `groupchattimeouts` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `Date` timestamp NULL DEFAULT current_timestamp(),
  `userID` varchar(40) NOT NULL,
  `UniqueCallerID` varchar(80) DEFAULT NULL,
  `chatRoomID` int(11) DEFAULT NULL,
  `timeoutMinutes` int(2) DEFAULT NULL,
  `EndTimeout` timestamp GENERATED ALWAYS AS (`Date` + interval `timeoutMinutes` minute) STORED,
  PRIMARY KEY (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci COMMENT='Table to store User Timeouts';
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `hotlines`
--

DROP TABLE IF EXISTS `hotlines`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `hotlines` (
  `idnum` int(11) NOT NULL,
  `Name` varchar(45) NOT NULL,
  KEY `idx_idnum` (`idnum`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `hours`
--

DROP TABLE IF EXISTS `hours`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `hours` (
  `DayofWeek` int(11) NOT NULL,
  `Shift` int(11) NOT NULL,
  `Start` time NOT NULL,
  `End` time NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `logfile`
--

DROP TABLE IF EXISTS `logfile`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `logfile` (
  `idLogFile` int(11) NOT NULL,
  `userID` char(20) DEFAULT NULL,
  `chatRoomID` int(11) DEFAULT NULL,
  `Statement` blob DEFAULT NULL,
  `session` blob DEFAULT NULL,
  `request` blob DEFAULT NULL,
  `created` datetime DEFAULT current_timestamp(),
  PRIMARY KEY (`idLogFile`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `regions`
--

DROP TABLE IF EXISTS `regions`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `regions` (
  `State` varchar(20) NOT NULL,
  `Abbreviation` char(2) NOT NULL,
  `Region` varchar(20) NOT NULL,
  PRIMARY KEY (`Abbreviation`),
  UNIQUE KEY `State` (`State`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `resource`
--

DROP TABLE IF EXISTS `resource`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `resource` (
  `COUNTER` int(11) NOT NULL AUTO_INCREMENT,
  `NAME` char(50) NOT NULL DEFAULT '',
  `NAME2` char(50) NOT NULL DEFAULT '',
  `CONTACT` char(100) NOT NULL DEFAULT '',
  `ADDRESS1` char(35) NOT NULL DEFAULT '',
  `ADDRESS2` char(35) NOT NULL DEFAULT '',
  `CITY` char(25) NOT NULL DEFAULT '',
  `STATE` char(2) NOT NULL DEFAULT '',
  `ZIP` char(10) NOT NULL DEFAULT '',
  `POSTNET` char(11) DEFAULT '',
  `REGION` char(20) DEFAULT 'Unknown',
  `TYPE1` char(35) NOT NULL DEFAULT '',
  `TYPE2` char(35) NOT NULL DEFAULT '',
  `TYPE3` char(35) NOT NULL DEFAULT '',
  `TYPE4` char(35) NOT NULL DEFAULT '',
  `EDATE` date NOT NULL,
  `GENDER` char(2) DEFAULT NULL,
  `PHONE` char(12) DEFAULT NULL,
  `EXT` char(12) DEFAULT NULL,
  `HOTLINE` char(12) DEFAULT NULL,
  `FAX` char(12) DEFAULT NULL,
  `INTERNET` char(50) DEFAULT NULL,
  `SHOWMAIL` char(1) DEFAULT NULL,
  `DESCRIPT` char(200) DEFAULT NULL,
  `WWWEB` char(100) DEFAULT NULL,
  `GIVE_ADDR` char(1) DEFAULT NULL,
  `SENT_FORM` char(1) DEFAULT NULL,
  `CNATIONAL` char(1) DEFAULT NULL,
  `CLOSED` char(1) DEFAULT NULL,
  `MAILPAGE` char(110) DEFAULT NULL,
  `STATEWIDE` char(1) DEFAULT NULL,
  `SEMAIL` char(1) DEFAULT NULL,
  `WEBSITE` char(1) DEFAULT NULL,
  `AREACODE` char(3) DEFAULT NULL,
  `LATITUDE` decimal(12,9) DEFAULT NULL,
  `LONGITUDE` decimal(14,9) DEFAULT NULL,
  `NOTE` longtext DEFAULT NULL,
  `VERIFIED` char(1) DEFAULT NULL,
  `REMINDER` longtext DEFAULT NULL,
  `IDNUM` int(11) DEFAULT NULL,
  `LinkableZip` varchar(10) DEFAULT NULL,
  `GeoAccuracy` varchar(20) DEFAULT NULL,
  `x` decimal(20,18) DEFAULT NULL,
  `y` decimal(20,18) DEFAULT NULL,
  `z` decimal(20,18) DEFAULT NULL,
  `dotproduct` decimal(20,19) DEFAULT NULL,
  `distancex` decimal(20,17) DEFAULT NULL,
  `distance` decimal(7,2) DEFAULT NULL,
  `TrigDistance` double(8,2) DEFAULT NULL,
  `volunteer` decimal(20,12) DEFAULT NULL,
  `ListOrder` int(11) DEFAULT NULL,
  `SearchList` int(11) DEFAULT NULL,
  `local` char(1) DEFAULT NULL,
  `Country` char(40) DEFAULT NULL,
  `WWWEB2` char(100) DEFAULT NULL,
  `WWWEB3` char(100) DEFAULT NULL,
  `NONLGBT` char(1) DEFAULT NULL,
  `TYPE5` char(35) NOT NULL DEFAULT '',
  `TYPE6` char(35) NOT NULL DEFAULT '',
  `TYPE7` char(35) NOT NULL DEFAULT '',
  `TYPE8` char(35) NOT NULL DEFAULT '',
  PRIMARY KEY (`COUNTER`),
  KEY `IDNUM` (`IDNUM`),
  KEY `EDATE` (`EDATE`),
  KEY `DotProduct` (`dotproduct`),
  KEY `Type1` (`TYPE1`),
  KEY `Type2` (`TYPE2`),
  KEY `Type3` (`TYPE3`),
  KEY `Type4` (`TYPE4`),
  KEY `Type5` (`TYPE5`),
  KEY `Type6` (`TYPE6`),
  KEY `Type7` (`TYPE7`),
  KEY `Type8` (`TYPE8`),
  KEY `Latitude` (`LATITUDE`),
  KEY `Longitude` (`LONGITUDE`),
  KEY `Country` (`Country`),
  FULLTEXT KEY `NoteIndex` (`NOTE`)
) ENGINE=InnoDB AUTO_INCREMENT=47299 DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `resourceeditlog`
--

DROP TABLE IF EXISTS `resourceeditlog`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `resourceeditlog` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `UserName` varchar(45) DEFAULT NULL,
  `resourceIDNUM` int(11) DEFAULT NULL,
  `Action` varchar(20) DEFAULT NULL,
  `actionDate` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `UserName` (`UserName`),
  KEY `resourceIDNUM` (`resourceIDNUM`)
) ENGINE=InnoDB AUTO_INCREMENT=142781 DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `resourcereview`
--

DROP TABLE IF EXISTS `resourcereview`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `resourcereview` (
  `COUNTER` int(11) NOT NULL AUTO_INCREMENT,
  `NAME` char(50) NOT NULL DEFAULT '',
  `NAME2` char(50) NOT NULL DEFAULT '',
  `CONTACT` char(25) NOT NULL DEFAULT '',
  `ADDRESS1` char(35) NOT NULL DEFAULT '',
  `ADDRESS2` char(35) NOT NULL DEFAULT '',
  `CITY` char(25) NOT NULL DEFAULT '',
  `STATE` char(2) NOT NULL DEFAULT '',
  `ZIP` char(10) NOT NULL DEFAULT '',
  `POSTNET` char(11) DEFAULT '',
  `REGION` char(20) DEFAULT 'Unknown',
  `TYPE1` char(25) NOT NULL DEFAULT '',
  `TYPE2` char(25) NOT NULL DEFAULT '',
  `TYPE3` char(25) NOT NULL DEFAULT '',
  `TYPE4` char(25) NOT NULL DEFAULT '',
  `EDATE` date NOT NULL DEFAULT '1900-01-01',
  `GENDER` char(2) DEFAULT NULL,
  `PHONE` char(12) DEFAULT NULL,
  `EXT` char(4) DEFAULT NULL,
  `HOTLINE` char(12) DEFAULT NULL,
  `FAX` char(12) DEFAULT NULL,
  `INTERNET` char(50) DEFAULT NULL,
  `SHOWMAIL` char(1) DEFAULT NULL,
  `DESCRIPT` char(200) DEFAULT NULL,
  `WWWEB` char(100) DEFAULT NULL,
  `GIVE_ADDR` char(1) DEFAULT NULL,
  `SENT_FORM` char(1) DEFAULT NULL,
  `CNATIONAL` char(1) DEFAULT NULL,
  `CLOSED` char(1) DEFAULT NULL,
  `MAILPAGE` char(110) DEFAULT NULL,
  `STATEWIDE` char(1) DEFAULT NULL,
  `SEMAIL` char(1) DEFAULT NULL,
  `WEBSITE` char(1) DEFAULT NULL,
  `AREACODE` char(3) DEFAULT NULL,
  `LATITUDE` decimal(12,9) DEFAULT NULL,
  `LONGITUDE` decimal(14,9) DEFAULT NULL,
  `NOTE` longtext DEFAULT NULL,
  `VERIFIED` char(1) DEFAULT NULL,
  `REMINDER` longtext DEFAULT NULL,
  `IDNUM` int(11) DEFAULT NULL,
  `LinkableZip` varchar(10) DEFAULT NULL,
  `GeoAccuracy` varchar(20) DEFAULT NULL,
  `x` decimal(20,18) DEFAULT NULL,
  `y` decimal(20,18) DEFAULT NULL,
  `z` decimal(20,18) DEFAULT NULL,
  `dotproduct` decimal(20,19) DEFAULT NULL,
  `distancex` decimal(20,17) DEFAULT NULL,
  `distance` decimal(7,2) DEFAULT NULL,
  `TrigDistance` double(8,2) DEFAULT NULL,
  `volunteer` decimal(20,12) DEFAULT NULL,
  `ListOrder` int(11) DEFAULT NULL,
  `SearchList` int(11) DEFAULT NULL,
  `local` char(1) DEFAULT NULL,
  `Country` char(40) DEFAULT NULL,
  `WWWEB2` char(100) DEFAULT NULL,
  `WWWEB3` char(100) DEFAULT NULL,
  `NONLGBT` char(1) DEFAULT NULL,
  `TYPE5` char(25) NOT NULL DEFAULT '',
  `TYPE6` char(25) NOT NULL DEFAULT '',
  `TYPE7` char(25) NOT NULL DEFAULT '',
  `TYPE8` char(25) NOT NULL DEFAULT '',
  `UserID` int(11) DEFAULT NULL,
  `AddedTime` timestamp NULL DEFAULT NULL,
  `ModifiedTime` timestamp NULL DEFAULT NULL ON UPDATE current_timestamp(),
  `webSiteUpdateDate` date DEFAULT NULL,
  `webSiteUpdateType` varchar(40) DEFAULT NULL,
  `notesToAaron` longtext DEFAULT NULL,
  `UpdateData` longtext DEFAULT NULL,
  PRIMARY KEY (`COUNTER`),
  FULLTEXT KEY `NoteIndex` (`NOTE`)
) ENGINE=InnoDB AUTO_INCREMENT=44372 DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `stats`
--

DROP TABLE IF EXISTS `stats`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `stats` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `Date` timestamp NULL DEFAULT current_timestamp(),
  `modified` timestamp NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `userID` varchar(40) NOT NULL DEFAULT '',
  `callerBrowser` varchar(20) DEFAULT NULL,
  `callerBrowserVersion` varchar(20) DEFAULT NULL,
  `callerComputerType` varchar(20) DEFAULT NULL,
  `callerOS` varchar(20) DEFAULT NULL,
  `sendToChat` blob DEFAULT NULL,
  `UniqueCallerID` varchar(80) DEFAULT NULL,
  `IPAddress` varchar(20) DEFAULT NULL,
  `ReferringSite` varchar(200) DEFAULT NULL,
  `chatRoomID` int(11) DEFAULT NULL,
  `SignedIn` int(11) DEFAULT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `Stat_Index` (`Date`,`callerBrowser`,`callerBrowserVersion`,`callerComputerType`,`callerOS`,`IPAddress`,`chatRoomID`)
) ENGINE=InnoDB AUTO_INCREMENT=104255 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `systemmessages`
--

DROP TABLE IF EXISTS `systemmessages`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `systemmessages` (
  `Status` int(11) NOT NULL,
  `Message` char(20) NOT NULL,
  `Description` varchar(120) NOT NULL,
  `Text` text NOT NULL,
  UNIQUE KEY `Message` (`Message`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `training_session_control`
--

DROP TABLE IF EXISTS `training_session_control`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `training_session_control` (
  `id` int(11) NOT NULL AUTO_INCREMENT,
  `trainer_id` varchar(50) NOT NULL,
  `active_controller` varchar(50) NOT NULL,
  `controller_role` varchar(20) NOT NULL DEFAULT 'trainer',
  `last_updated` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  PRIMARY KEY (`id`),
  UNIQUE KEY `trainer_id` (`trainer_id`)
) ENGINE=InnoDB AUTO_INCREMENT=551 DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `transactions`
--

DROP TABLE IF EXISTS `transactions`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `transactions` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `type` char(10) DEFAULT NULL,
  `action` char(20) DEFAULT NULL,
  `UserID` char(20) DEFAULT NULL,
  `chatRoomID` int(11) DEFAULT NULL,
  `MessageNumber` int(11) DEFAULT NULL,
  `Message` text DEFAULT NULL,
  `highlightMessage` int(11) DEFAULT NULL,
  `deleteMessage` int(11) DEFAULT NULL,
  `created` timestamp NOT NULL DEFAULT current_timestamp(),
  `modified` timestamp NULL DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `idx_transactions_chatroom` (`chatRoomID`),
  KEY `idx_transactions_chatroom_id` (`chatRoomID`,`id`)
) ENGINE=InnoDB AUTO_INCREMENT=644425 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `twilioerrors`
--

DROP TABLE IF EXISTS `twilioerrors`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `twilioerrors` (
  `Created` datetime NOT NULL DEFAULT current_timestamp(),
  `Modified` datetime DEFAULT '0000-00-00 00:00:00' ON UPDATE current_timestamp(),
  `ErrorJSON` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`ErrorJSON`)),
  PRIMARY KEY (`Created`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `types`
--

DROP TABLE IF EXISTS `types`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `types` (
  `SortOrder` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `newNumber` int(11) DEFAULT NULL,
  `mytype` char(30) DEFAULT NULL,
  `Color` char(1) NOT NULL,
  PRIMARY KEY (`SortOrder`),
  KEY `MyType` (`mytype`)
) ENGINE=InnoDB AUTO_INCREMENT=631 DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `unknowncalls`
--

DROP TABLE IF EXISTS `unknowncalls`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `unknowncalls` (
  `idunknownCalls` int(11) NOT NULL AUTO_INCREMENT,
  `CallSID` varchar(145) DEFAULT NULL,
  `CallObject` blob DEFAULT NULL,
  PRIMARY KEY (`idunknownCalls`),
  KEY `CallSID` (`CallSID`)
) ENGINE=InnoDB AUTO_INCREMENT=347 DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `uszips`
--

DROP TABLE IF EXISTS `uszips`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `uszips` (
  `zip` varchar(5) DEFAULT NULL,
  `lat` varchar(20) DEFAULT NULL,
  `lng` varchar(20) DEFAULT NULL,
  `city` varchar(120) DEFAULT NULL,
  `state_id` varchar(2) DEFAULT NULL,
  `state_name` varchar(50) DEFAULT NULL,
  `zcta` tinyint(1) DEFAULT NULL,
  `parent_zcta` varchar(5) DEFAULT NULL,
  `population` float DEFAULT NULL,
  `density` float DEFAULT NULL,
  `county_fips` varchar(5) DEFAULT NULL,
  `county_name` varchar(45) DEFAULT NULL,
  `county_weights` varchar(100) DEFAULT NULL,
  `county_names_all` varchar(500) DEFAULT NULL,
  `county_fips_all` varchar(100) DEFAULT NULL,
  `imprecise` tinyint(1) DEFAULT NULL,
  `military` tinyint(1) DEFAULT NULL,
  `timezone` varchar(120) DEFAULT NULL,
  `age_median` float DEFAULT NULL,
  `age_under_10` float DEFAULT NULL,
  `age_10_to_19` float DEFAULT NULL,
  `age_20s` float DEFAULT NULL,
  `age_30s` float DEFAULT NULL,
  `age_40s` float DEFAULT NULL,
  `age_50s` float DEFAULT NULL,
  `age_60s` float DEFAULT NULL,
  `age_70s` float DEFAULT NULL,
  `age_over_80` float DEFAULT NULL,
  `age_over_65` float DEFAULT NULL,
  `age_18_to_24` float DEFAULT NULL,
  `age_over_18` float DEFAULT NULL,
  `male` float DEFAULT NULL,
  `female` float DEFAULT NULL,
  `married` float DEFAULT NULL,
  `divorced` float DEFAULT NULL,
  `never_married` float DEFAULT NULL,
  `widowed` float DEFAULT NULL,
  `family_size` float DEFAULT NULL,
  `family_dual_income` float DEFAULT NULL,
  `income_household_median` float DEFAULT NULL,
  `income_household_under_5` float DEFAULT NULL,
  `income_household_5_to_10` float DEFAULT NULL,
  `income_household_10_to_15` float DEFAULT NULL,
  `income_household_15_to_20` float DEFAULT NULL,
  `income_household_20_to_25` float DEFAULT NULL,
  `income_household_25_to_35` float DEFAULT NULL,
  `income_household_35_to_50` float DEFAULT NULL,
  `income_household_50_to_75` float DEFAULT NULL,
  `income_household_75_to_100` float DEFAULT NULL,
  `income_household_100_to_150` float DEFAULT NULL,
  `income_household_150_over` float DEFAULT NULL,
  `income_household_six_figure` float DEFAULT NULL,
  `income_individual_median` float DEFAULT NULL,
  `home_ownership` float DEFAULT NULL,
  `housing_units` float DEFAULT NULL,
  `home_value` float DEFAULT NULL,
  `rent_median` float DEFAULT NULL,
  `rent_burden` float DEFAULT NULL,
  `education_less_highschool` float DEFAULT NULL,
  `education_highschool` float DEFAULT NULL,
  `education_some_college` float DEFAULT NULL,
  `education_bachelors` float DEFAULT NULL,
  `education_graduate` float DEFAULT NULL,
  `education_college_or_above` float DEFAULT NULL,
  `education_stem_degree` float DEFAULT NULL,
  `labor_force_participation` float DEFAULT NULL,
  `unemployment_rate` float DEFAULT NULL,
  `self_employed` float DEFAULT NULL,
  `farmer` float DEFAULT NULL,
  `race_white` float DEFAULT NULL,
  `race_black` float DEFAULT NULL,
  `race_asian` float DEFAULT NULL,
  `race_native` float DEFAULT NULL,
  `race_pacific` float DEFAULT NULL,
  `race_other` float DEFAULT NULL,
  `race_multiple` float DEFAULT NULL,
  `hispanic` float DEFAULT NULL,
  `disabled` float DEFAULT NULL,
  `poverty` float DEFAULT NULL,
  `limited_english` float DEFAULT NULL,
  `commute_time` float DEFAULT NULL,
  `health_uninsured` float DEFAULT NULL,
  `veteran` float DEFAULT NULL,
  `charitable_givers` float DEFAULT NULL,
  `cbsa_fips` varchar(5) DEFAULT NULL,
  `cbsa_name` varchar(100) DEFAULT NULL,
  `cbsa_metro` tinyint(1) DEFAULT NULL,
  `csa_fips` varchar(5) DEFAULT NULL,
  `csa_name` varchar(100) DEFAULT NULL,
  `metdiv_fips` varchar(5) DEFAULT NULL,
  `metdiv_name` varchar(100) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `volunteer_sessions`
--

DROP TABLE IF EXISTS `volunteer_sessions`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `volunteer_sessions` (
  `session_id` varchar(128) NOT NULL,
  `volunteer_id` int(11) NOT NULL,
  `user_name` varchar(50) NOT NULL,
  `php_session_id` varchar(128) NOT NULL,
  `created_at` timestamp NOT NULL DEFAULT current_timestamp(),
  `last_activity` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `expires_at` timestamp NOT NULL DEFAULT '0000-00-00 00:00:00',
  `role_type` enum('volunteer','trainer','trainee','admin','monitor','resources_only','admin_mini','group_chat_monitor','resource_admin') NOT NULL,
  `permissions` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`permissions`)),
  `training_room_id` varchar(100) DEFAULT NULL,
  `trainer_id` varchar(50) DEFAULT NULL,
  `trainee_list` text DEFAULT NULL,
  `socket_id` varchar(100) DEFAULT NULL,
  `connection_status` enum('disconnected','connected','idle') DEFAULT 'disconnected',
  `last_socket_activity` timestamp NOT NULL DEFAULT '0000-00-00 00:00:00',
  `session_data` longtext CHARACTER SET utf8mb4 COLLATE utf8mb4_bin DEFAULT NULL CHECK (json_valid(`session_data`)),
  `is_active` tinyint(1) DEFAULT 1,
  `logout_reason` varchar(100) DEFAULT NULL,
  PRIMARY KEY (`session_id`),
  KEY `idx_volunteer_id` (`volunteer_id`),
  KEY `idx_user_name` (`user_name`),
  KEY `idx_php_session` (`php_session_id`),
  KEY `idx_socket_id` (`socket_id`),
  KEY `idx_training_room` (`training_room_id`),
  KEY `idx_active_sessions` (`is_active`,`expires_at`),
  KEY `idx_last_activity` (`last_activity`),
  KEY `idx_session_lookup` (`user_name`,`is_active`,`expires_at`),
  KEY `idx_training_sessions` (`role_type`,`training_room_id`,`is_active`),
  KEY `idx_socket_connections` (`socket_id`,`connection_status`),
  CONSTRAINT `volunteer_sessions_ibfk_1` FOREIGN KEY (`volunteer_id`) REFERENCES `volunteers` (`UserId`) ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=latin1 COLLATE=latin1_swedish_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `volunteerim`
--

DROP TABLE IF EXISTS `volunteerim`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `volunteerim` (
  `ChatTime` timestamp NOT NULL DEFAULT current_timestamp(),
  `imTo` varchar(45) NOT NULL DEFAULT '',
  `imFrom` varchar(45) NOT NULL DEFAULT '',
  `Text` text NOT NULL,
  `MessageNumber` int(11) NOT NULL AUTO_INCREMENT,
  `ToDelivered` int(11) DEFAULT NULL,
  `FromDelivered` int(11) DEFAULT NULL,
  PRIMARY KEY (`MessageNumber`),
  KEY `idx_imto_delivered` (`imTo`,`ToDelivered`,`FromDelivered`),
  KEY `idx_imfrom_delivered` (`imFrom`,`ToDelivered`,`FromDelivered`)
) ENGINE=InnoDB AUTO_INCREMENT=40827 DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `volunteerlog`
--

DROP TABLE IF EXISTS `volunteerlog`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `volunteerlog` (
  `IDNum` int(11) NOT NULL AUTO_INCREMENT,
  `UserID` varchar(20) NOT NULL,
  `EventTime` timestamp NOT NULL DEFAULT current_timestamp() ON UPDATE current_timestamp(),
  `LoggedOnStatus` int(11) NOT NULL,
  `ChatOnly` tinyint(4) DEFAULT NULL,
  PRIMARY KEY (`IDNum`),
  KEY `EventTime` (`EventTime`),
  KEY `UserID` (`UserID`)
) ENGINE=InnoDB AUTO_INCREMENT=349623 DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `volunteers`
--

DROP TABLE IF EXISTS `volunteers`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `volunteers` (
  `UserId` int(11) NOT NULL AUTO_INCREMENT,
  `Type` int(11) NOT NULL,
  `FirstName` varchar(100) NOT NULL,
  `LastName` varchar(100) NOT NULL,
  `UserName` varchar(45) NOT NULL,
  `Password` varchar(100) NOT NULL,
  `LoggedOn` int(11) NOT NULL,
  `Office` char(2) NOT NULL,
  `Desk` char(6) DEFAULT NULL COMMENT 'Used for CallerType',
  `Shift` int(11) DEFAULT NULL,
  `Hotline` int(11) NOT NULL,
  `Ringing` char(30) DEFAULT NULL,
  `OnCall` int(11) NOT NULL,
  `Active1` char(20) DEFAULT NULL,
  `Active2` char(20) DEFAULT NULL,
  `ChatInvite` char(20) DEFAULT NULL,
  `IMSender` varchar(45) NOT NULL DEFAULT 'System',
  `InstantMessage` text DEFAULT NULL COMMENT 'Used for the message accompanying callers transfered to chat from Group Chat',
  `ChatOnly` int(11) NOT NULL,
  `oneChatOnly` int(11) DEFAULT NULL,
  `HotlineName` char(8) DEFAULT NULL,
  `CallCity` char(40) DEFAULT NULL,
  `CallState` varchar(20) DEFAULT NULL,
  `CallZip` char(7) DEFAULT NULL,
  `IncomingCallSid` char(40) DEFAULT NULL,
  `Trainer` tinyint(1) DEFAULT NULL,
  `Monitor` tinyint(1) DEFAULT NULL,
  `ResourceOnly` tinyint(1) DEFAULT NULL,
  `AdminUser` tinyint(1) DEFAULT NULL,
  `Volunteer` tinyint(1) DEFAULT NULL,
  `Trainee` tinyint(1) DEFAULT NULL,
  `TraineeID` varchar(45) DEFAULT NULL,
  `Muted` tinyint(1) DEFAULT NULL,
  `skypeID` varchar(40) DEFAULT NULL,
  `PreferredHotline` varchar(5) DEFAULT NULL,
  `AdminResources` tinyint(1) DEFAULT NULL,
  `groupChatMonitor` tinyint(1) DEFAULT NULL,
  `resourceAdmin` tinyint(1) DEFAULT NULL,
  PRIMARY KEY (`UserId`),
  UNIQUE KEY `UserID` (`UserName`),
  KEY `UserName` (`UserName`),
  KEY `idx_loggedon_shift` (`LoggedOn`,`Shift`,`LastName`),
  KEY `idx_hotline` (`Hotline`)
) ENGINE=InnoDB AUTO_INCREMENT=624 DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `volunteerschedule`
--

DROP TABLE IF EXISTS `volunteerschedule`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `volunteerschedule` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `Day` int(11) NOT NULL,
  `Block` int(11) NOT NULL,
  `UserName` varchar(40) NOT NULL DEFAULT '',
  `ShiftType` varchar(15) DEFAULT NULL,
  `ShiftLocation` varchar(6) DEFAULT NULL,
  `StartDate` date DEFAULT NULL,
  `EndDate` date DEFAULT NULL,
  `timeStamp` timestamp NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=3882 DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `volunteerschedulechanges`
--

DROP TABLE IF EXISTS `volunteerschedulechanges`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `volunteerschedulechanges` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `Date` date NOT NULL,
  `Block` int(11) NOT NULL,
  `Type` char(6) NOT NULL DEFAULT '',
  `UserName` varchar(40) NOT NULL DEFAULT '',
  `ShiftType` varchar(15) DEFAULT NULL,
  `ShiftLocation` varchar(6) DEFAULT NULL,
  `transactionTime` timestamp NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`),
  KEY `idx_username` (`UserName`),
  KEY `idx_date` (`Date`)
) ENGINE=InnoDB AUTO_INCREMENT=15476694 DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `volunteerschedulehistory`
--

DROP TABLE IF EXISTS `volunteerschedulehistory`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `volunteerschedulehistory` (
  `id` int(10) unsigned NOT NULL AUTO_INCREMENT,
  `Date` date NOT NULL,
  `Block` int(11) NOT NULL,
  `UserName` varchar(40) NOT NULL DEFAULT '',
  `ShiftType` varchar(15) DEFAULT NULL,
  `ShiftLocation` varchar(6) DEFAULT NULL,
  `LoggedOnForBlock` int(11) DEFAULT NULL,
  `transactionTime` timestamp NULL DEFAULT current_timestamp(),
  PRIMARY KEY (`id`)
) ENGINE=InnoDB AUTO_INCREMENT=86996 DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Table structure for table `zipcodespostal`
--

DROP TABLE IF EXISTS `zipcodespostal`;
/*!40101 SET @saved_cs_client     = @@character_set_client */;
/*!40101 SET character_set_client = utf8mb4 */;
CREATE TABLE `zipcodespostal` (
  `RecordNumber` int(11) NOT NULL AUTO_INCREMENT,
  `Zip` varchar(7) NOT NULL,
  `ZipCodeType` varchar(8) DEFAULT NULL,
  `City` varchar(40) DEFAULT NULL,
  `State` varchar(2) DEFAULT NULL,
  `LocationType` varchar(14) DEFAULT NULL,
  `Latitude` decimal(20,17) DEFAULT NULL,
  `Longitude` decimal(20,17) DEFAULT NULL,
  `X` decimal(20,17) DEFAULT NULL,
  `Y` decimal(20,17) DEFAULT NULL,
  `Z` decimal(20,17) DEFAULT NULL,
  `WorldRegion` varchar(2) DEFAULT NULL,
  `Country` varchar(2) DEFAULT NULL,
  `LocationText` varchar(255) DEFAULT NULL,
  `Location` varchar(255) DEFAULT NULL,
  `Decommisioned` varchar(5) DEFAULT NULL,
  `TaxReturnsFiled` varchar(10) DEFAULT NULL,
  `EstimatedPopulation` varchar(10) DEFAULT NULL,
  `TotalWages` varchar(10) DEFAULT NULL,
  `Notes` varchar(40) DEFAULT NULL,
  PRIMARY KEY (`RecordNumber`),
  KEY `Zip` (`Zip`),
  KEY `City` (`City`,`State`),
  KEY `ZipCodeType` (`ZipCodeType`)
) ENGINE=InnoDB AUTO_INCREMENT=999290 DEFAULT CHARSET=utf8 COLLATE=utf8_general_ci;
/*!40101 SET character_set_client = @saved_cs_client */;

--
-- Final view structure for view `active_training_sessions`
--

/*!50001 DROP VIEW IF EXISTS `active_training_sessions`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = utf8 */;
/*!50001 SET character_set_results     = utf8 */;
/*!50001 SET collation_connection      = utf8_general_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 DEFINER=`dgqtkqjasj`@`%` SQL SECURITY DEFINER */
/*!50001 VIEW `active_training_sessions` AS select `vs`.`session_id` AS `session_id`,`vs`.`user_name` AS `user_name`,`vs`.`role_type` AS `role_type`,`vs`.`training_room_id` AS `training_room_id`,`vs`.`trainer_id` AS `trainer_id`,`vs`.`trainee_list` AS `trainee_list`,`vs`.`socket_id` AS `socket_id`,`vs`.`connection_status` AS `connection_status`,`vs`.`last_activity` AS `last_activity`,`v`.`FirstName` AS `FirstName`,`v`.`LastName` AS `LastName`,`v`.`LoggedOn` AS `volunteer_logged_on` from (`volunteer_sessions` `vs` join `volunteers` `v` on(`vs`.`volunteer_id` = `v`.`UserId`)) where `vs`.`is_active` = 1 and `vs`.`expires_at` > current_timestamp() and `vs`.`role_type` in ('trainer','trainee') and `vs`.`training_room_id` is not null */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;

--
-- Final view structure for view `active_volunteer_sessions`
--

/*!50001 DROP VIEW IF EXISTS `active_volunteer_sessions`*/;
/*!50001 SET @saved_cs_client          = @@character_set_client */;
/*!50001 SET @saved_cs_results         = @@character_set_results */;
/*!50001 SET @saved_col_connection     = @@collation_connection */;
/*!50001 SET character_set_client      = utf8 */;
/*!50001 SET character_set_results     = utf8 */;
/*!50001 SET collation_connection      = utf8_general_ci */;
/*!50001 CREATE ALGORITHM=UNDEFINED */
/*!50013 DEFINER=`dgqtkqjasj`@`%` SQL SECURITY DEFINER */
/*!50001 VIEW `active_volunteer_sessions` AS select `vs`.`session_id` AS `session_id`,`vs`.`user_name` AS `user_name`,`vs`.`role_type` AS `role_type`,`vs`.`socket_id` AS `socket_id`,`vs`.`connection_status` AS `connection_status`,`vs`.`last_activity` AS `last_activity`,`vs`.`created_at` AS `created_at`,`v`.`FirstName` AS `FirstName`,`v`.`LastName` AS `LastName`,`v`.`LoggedOn` AS `volunteer_logged_on`,case when `vs`.`expires_at` < current_timestamp() then 'expired' when `vs`.`last_activity` < current_timestamp() - interval 30 minute then 'idle' when `vs`.`connection_status` = 'connected' then 'active' else 'inactive' end AS `session_status` from (`volunteer_sessions` `vs` join `volunteers` `v` on(`vs`.`volunteer_id` = `v`.`UserId`)) where `vs`.`is_active` = 1 */;
/*!50001 SET character_set_client      = @saved_cs_client */;
/*!50001 SET character_set_results     = @saved_cs_results */;
/*!50001 SET collation_connection      = @saved_col_connection */;
/*!40103 SET TIME_ZONE=@OLD_TIME_ZONE */;

/*!40101 SET SQL_MODE=@OLD_SQL_MODE */;
/*!40014 SET FOREIGN_KEY_CHECKS=@OLD_FOREIGN_KEY_CHECKS */;
/*!40014 SET UNIQUE_CHECKS=@OLD_UNIQUE_CHECKS */;
/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
/*!40111 SET SQL_NOTES=@OLD_SQL_NOTES */;

-- Dump completed on 2025-12-02  5:50:25
