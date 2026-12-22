<?php
declare(strict_types=1);
require_once __DIR__ . '/bootstrap.php';

$adminId = require_user_id();
$pdo = database();
require_admin($pdo, $adminId);

if (($_SERVER['REQUEST_METHOD'] ?? '') === 'GET') {
    try {
        $points = $pdo->query(
            'SELECT id, name, address, latitude, longitude, is_active, created_at
             FROM collection_points ORDER BY is_active DESC, name, id'
        )->fetchAll();
        respond(200, ['collection_points' => $points, 'csrf_token' => app_csrf_token()]);
    } catch (PDOException $error) {
        error_log('SampahKu collection point list failed: ' . $error->getMessage());
        respond(500, ['error' => 'Titik pengumpulan tidak dapat dimuat.']);
    }
}

require_method('POST');
require_csrf();
$input = request_json();
$action = $input['action'] ?? 'save';

if ($action === 'deactivate') {
    $pointId = filter_var($input['id'] ?? null, FILTER_VALIDATE_INT);
    if ($pointId === false || $pointId === null || $pointId < 1) {
        respond(422, ['error' => 'ID titik pengumpulan tidak valid.']);
    }
    try {
        $deactivate = $pdo->prepare('UPDATE collection_points SET is_active = 0 WHERE id = :id');
        $deactivate->execute(['id' => $pointId]);
        if ($deactivate->rowCount() === 0) {
            $exists = $pdo->prepare('SELECT id FROM collection_points WHERE id = :id');
            $exists->execute(['id' => $pointId]);
            if ($exists->fetchColumn() === false) {
                respond(404, ['error' => 'Titik pengumpulan tidak ditemukan.']);
            }
        }
        respond(200, ['id' => $pointId, 'is_active' => false]);
    } catch (PDOException $error) {
        error_log('SampahKu collection point deactivation failed: ' . $error->getMessage());
        respond(500, ['error' => 'Titik pengumpulan tidak dapat dinonaktifkan.']);
    }
}

if ($action !== 'save') {
    respond(422, ['error' => 'Aksi titik pengumpulan tidak valid.']);
}

$pointId = null;
if (isset($input['id'])) {
    $pointId = filter_var($input['id'], FILTER_VALIDATE_INT);
    if ($pointId === false || $pointId === null || $pointId < 1) {
        respond(422, ['error' => 'ID titik pengumpulan tidak valid.']);
    }
}
$name = is_string($input['name'] ?? null) ? trim($input['name']) : '';
$address = is_string($input['address'] ?? null) ? trim($input['address']) : '';
$latitude = api_coordinate($input['latitude'] ?? null, -90, 90);
$longitude = api_coordinate($input['longitude'] ?? null, -180, 180);
$activeValue = $input['is_active'] ?? true;
$validActiveValue = in_array($activeValue, [true, false, 0, 1, '0', '1'], true);
$active = $activeValue === true || $activeValue === 1 || $activeValue === '1';

if ($name === '' || app_text_length($name) > 120 || $address === '' ||
    app_text_length($address) > 1000 || $latitude === null || $longitude === null ||
    !$validActiveValue) {
    respond(422, ['error' => 'Nama, alamat, dan koordinat titik pengumpulan wajib diisi dengan benar.']);
}

try {
    if ($pointId === null) {
        $save = $pdo->prepare(
            'INSERT INTO collection_points (name, address, latitude, longitude, is_active, created_by)
             VALUES (:name, :address, :latitude, :longitude, :is_active, :admin_id)'
        );
        $save->execute([
            'name' => $name,
            'address' => $address,
            'latitude' => $latitude,
            'longitude' => $longitude,
            'is_active' => $active ? 1 : 0,
            'admin_id' => $adminId,
        ]);
        $pointId = (int) $pdo->lastInsertId();
    } else {
        $save = $pdo->prepare(
            'UPDATE collection_points
             SET name = :name, address = :address, latitude = :latitude,
                 longitude = :longitude, is_active = :is_active
             WHERE id = :id'
        );
        $save->execute([
            'name' => $name,
            'address' => $address,
            'latitude' => $latitude,
            'longitude' => $longitude,
            'is_active' => $active ? 1 : 0,
            'id' => $pointId,
        ]);
        if ($save->rowCount() === 0) {
            $exists = $pdo->prepare('SELECT id FROM collection_points WHERE id = :id');
            $exists->execute(['id' => $pointId]);
            if ($exists->fetchColumn() === false) {
                respond(404, ['error' => 'Titik pengumpulan tidak ditemukan.']);
            }
        }
    }
    respond(200, ['id' => $pointId, 'is_active' => $active]);
} catch (PDOException $error) {
    error_log('SampahKu collection point save failed: ' . $error->getMessage());
    respond(500, ['error' => 'Titik pengumpulan tidak dapat disimpan.']);
}
