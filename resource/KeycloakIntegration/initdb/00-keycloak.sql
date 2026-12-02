-- Dedicated schema + user for the Keycloak container (Phase 2).
-- Runs on MariaDB first boot only (empty datadir).

CREATE DATABASE IF NOT EXISTS `keycloak`
  DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;

CREATE USER IF NOT EXISTS 'keycloak'@'%' IDENTIFIED BY 'keycloak';
GRANT ALL PRIVILEGES ON `keycloak`.* TO 'keycloak'@'%';

-- App user (matches docker-compose DB_USERNAME/DB_PASSWORD defaults).
-- Global grant so direct-write tenant sync can reach every satellite schema.
CREATE USER IF NOT EXISTS 'platform-central'@'%' IDENTIFIED BY 'platform-central';
GRANT ALL PRIVILEGES ON *.* TO 'platform-central'@'%';

FLUSH PRIVILEGES;
