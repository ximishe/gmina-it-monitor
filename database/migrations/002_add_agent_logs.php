<?php
/**
 * Migracja 002: Tabela `agent_logs` do zdalnej diagnostyki bootstrap/instalatora/agenta
 */
return function (PDO $pdo, string $driver): void {
    if ($driver === 'sqlite') {
        $pdo->exec("
            CREATE TABLE IF NOT EXISTS agent_logs (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                hostname TEXT NOT NULL,
                username TEXT DEFAULT NULL,
                ip_address TEXT DEFAULT NULL,
                is_admin INTEGER DEFAULT 0,
                stage TEXT NOT NULL,
                status TEXT NOT NULL,
                message TEXT,
                created_at DATETIME DEFAULT CURRENT_TIMESTAMP
            )
        ");
    } else {
        $pdo->exec("
            CREATE TABLE IF NOT EXISTS `agent_logs` (
                `id` INT AUTO_INCREMENT PRIMARY KEY,
                `hostname` VARCHAR(128) NOT NULL,
                `username` VARCHAR(128) DEFAULT NULL,
                `ip_address` VARCHAR(64) DEFAULT NULL,
                `is_admin` TINYINT(1) DEFAULT 0,
                `stage` VARCHAR(32) NOT NULL,
                `status` VARCHAR(16) NOT NULL,
                `message` TEXT,
                `created_at` DATETIME DEFAULT CURRENT_TIMESTAMP
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
        ");
    }
};
