<?php
/**
 * Migracja 001: Dodanie kolumny `domain` do tabeli `devices`
 * Pozwala rozróżnić komputery w domenie Active Directory od stacji poza AD (WORKGROUP).
 */
return function (PDO $pdo, string $driver): void {
    if (!dbColumnExists($pdo, 'devices', 'domain', $driver)) {
        if ($driver === 'sqlite') {
            $pdo->exec("ALTER TABLE devices ADD COLUMN domain TEXT DEFAULT NULL");
        } else {
            $pdo->exec("ALTER TABLE `devices` ADD COLUMN `domain` VARCHAR(128) DEFAULT NULL AFTER `hostname`");
        }
    }
};
