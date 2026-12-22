<?php
/**
 * Gmina IT Monitor - API Endpoint: Agent Diagnostic Logs
 * Zwraca ostatnie zgłoszenia diagnostyczne z instalatorów, bootstrapa i agentów
 */

require_once __DIR__ . '/../includes/db.php';
require_once __DIR__ . '/../includes/functions.php';

$method = $_SERVER['REQUEST_METHOD'] ?? 'GET';
if ($method !== 'GET') {
    jsonError('Dozwolona jest wyłącznie metoda GET.', 405);
}

try {
    $pdo = getDb();
    $limit = max(10, min(200, (int)($_GET['limit'] ?? 100)));

    $stmt = $pdo->prepare("
        SELECT id, hostname, username, ip_address, is_admin, stage, status, message, created_at
        FROM agent_logs
        ORDER BY id DESC
        LIMIT :lim
    ");
    $stmt->bindValue(':lim', $limit, PDO::PARAM_INT);
    $stmt->execute();
    $logs = $stmt->fetchAll();

    jsonResponse([
        'success' => true,
        'logs' => $logs
    ], 200);
} catch (Throwable $e) {
    error_log("Błąd w agent_logs.php: " . $e->getMessage());
    jsonError('Nie udało się pobrać logów agentów.', 500);
}
