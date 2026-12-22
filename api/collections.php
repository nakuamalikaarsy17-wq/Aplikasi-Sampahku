<?php
declare(strict_types=1);
require_once __DIR__ . '/bootstrap.php';

$userId = require_user_id();
$pdo = database();
require_masyarakat($pdo, $userId);

if (($_SERVER['REQUEST_METHOD'] ?? '') === 'GET') {
    try {
        $types = $pdo->query(
            'SELECT id, name, description, price_per_kg
             FROM waste_types WHERE is_active = 1 ORDER BY name'
        )->fetchAll();
        $points = $pdo->query(
            'SELECT id, name, address, latitude, longitude
             FROM collection_points WHERE is_active = 1 ORDER BY name, id'
        )->fetchAll();
        $history = $pdo->prepare(
            'SELECT t.id, t.transaction_code, t.method, t.weight_kg, t.price_per_kg,
                    t.total_amount, t.status, t.location_name, t.address, t.latitude,
                    t.longitude, t.scheduled_at, t.notes, t.created_at, wt.name AS waste_name
             FROM transactions t
             INNER JOIN waste_types wt ON wt.id = t.waste_type_id
             WHERE t.user_id = :user_id
             ORDER BY t.created_at DESC, t.id DESC
             LIMIT 100'
        );
        $history->execute(['user_id' => $userId]);

        respond(200, [
            'waste_types' => $types,
            'collection_points' => $points,
            'collections' => $history->fetchAll(),
            'csrf_token' => app_csrf_token(),
        ]);
    } catch (PDOException $error) {
        error_log('SampahKu collection list failed: ' . $error->getMessage());
        respond(500, ['error' => 'Harga, lokasi, atau riwayat setoran tidak dapat dimuat.']);
    }
}

require_method('POST');
require_csrf();
$input = request_json();

$wasteTypeId = filter_var($input['waste_type_id'] ?? null, FILTER_VALIDATE_INT);
$method = $input['method'] ?? '';
$weight = api_positive_decimal($input['weight_kg'] ?? null);
$notesInput = $input['notes'] ?? '';
if (!is_string($notesInput)) {
    respond(422, ['error' => 'Catatan setoran tidak valid.']);
}
$notes = trim($notesInput);
$scheduleInput = $input['scheduled_at'] ?? null;
$scheduledAt = null;
if ($scheduleInput !== null && $scheduleInput !== '') {
    if (!is_string($scheduleInput)) {
        respond(422, ['error' => 'Jadwal penjemputan tidak valid.']);
    }
    $schedule = DateTime::createFromFormat('!Y-m-d H:i:s', $scheduleInput);
    if ($schedule === false || $schedule->format('Y-m-d H:i:s') !== $scheduleInput) {
        respond(422, ['error' => 'Jadwal penjemputan tidak valid.']);
    }
    $scheduledAt = $scheduleInput;
}

if ($wasteTypeId === false || $wasteTypeId === null || $wasteTypeId < 1 ||
    !in_array($method, ['antar', 'jemput'], true) || $weight === null ||
    app_text_length($notes) > 2000) {
    respond(422, ['error' => 'Jenis, metode, berat, atau catatan setoran tidak valid.']);
}

$collectionPointId = null;
$locationName = null;
$address = null;
$latitude = null;
$longitude = null;

if ($method === 'antar') {
    $collectionPointId = filter_var($input['collection_point_id'] ?? null, FILTER_VALIDATE_INT);
    if ($collectionPointId === false || $collectionPointId === null || $collectionPointId < 1) {
        respond(422, ['error' => 'Pilih titik pengumpulan yang tersedia.']);
    }
} else {
    $address = is_string($input['address'] ?? null) ? trim($input['address']) : '';
    $latitude = api_coordinate($input['latitude'] ?? null, -90, 90);
    $longitude = api_coordinate($input['longitude'] ?? null, -180, 180);
    if ($address === '' || app_text_length($address) > 1000 ||
        $latitude === null || $longitude === null) {
        respond(422, ['error' => 'Alamat dan koordinat penjemputan yang valid wajib diisi.']);
    }
}

try {
    $pdo->beginTransaction();

    $typeQuery = $pdo->prepare(
        'SELECT id, price_per_kg FROM waste_types
         WHERE id = :id AND is_active = 1 FOR UPDATE'
    );
    $typeQuery->execute(['id' => $wasteTypeId]);
    $type = $typeQuery->fetch();
    if (!$type) {
        $pdo->rollBack();
        respond(422, ['error' => 'Jenis sampah sudah tidak tersedia. Muat ulang pilihan harga.']);
    }

    if ($method === 'antar') {
        $pointQuery = $pdo->prepare(
            'SELECT id, name, address, latitude, longitude
             FROM collection_points WHERE id = :id AND is_active = 1 FOR UPDATE'
        );
        $pointQuery->execute(['id' => $collectionPointId]);
        $point = $pointQuery->fetch();
        if (!$point) {
            $pdo->rollBack();
            respond(422, ['error' => 'Titik pengumpulan sudah tidak tersedia. Muat ulang lokasi.']);
        }
        $locationName = $point['name'];
        $address = $point['address'];
        $latitude = $point['latitude'];
        $longitude = $point['longitude'];
    }

    $code = 'SK-' . strtoupper(bin2hex(random_bytes(6)));
    $create = $pdo->prepare(
        "INSERT INTO transactions (
            transaction_code, user_id, waste_type_id, method, collection_point_id,
            location_name, address, latitude, longitude, scheduled_at, weight_kg,
            price_per_kg, total_amount, status, notes
         ) VALUES (
            :code, :user_id, :waste_type_id, :method, :collection_point_id,
            :location_name, :address, :latitude, :longitude, :scheduled_at, :weight,
            :price, ROUND(CAST(:total_weight AS DECIMAL(10,2)) * CAST(:total_price AS DECIMAL(12,2)), 2),
            'menunggu', :notes
         )"
    );
    $create->execute([
        'code' => $code,
        'user_id' => $userId,
        'waste_type_id' => $wasteTypeId,
        'method' => $method,
        'collection_point_id' => $collectionPointId,
        'location_name' => $locationName,
        'address' => $address,
        'latitude' => $latitude,
        'longitude' => $longitude,
        'scheduled_at' => $method === 'jemput' ? $scheduledAt : null,
        'weight' => $weight,
        'price' => $type['price_per_kg'],
        'total_weight' => $weight,
        'total_price' => $type['price_per_kg'],
        'notes' => $notes !== '' ? $notes : null,
    ]);

    $transactionId = (int) $pdo->lastInsertId();
    $totalQuery = $pdo->prepare('SELECT total_amount FROM transactions WHERE id = :id');
    $totalQuery->execute(['id' => $transactionId]);
    $estimatedTotal = $totalQuery->fetchColumn();
    $pdo->commit();
    respond(201, [
        'id' => $transactionId,
        'transaction_code' => $code,
        'status' => 'menunggu',
        'estimated_total' => (string) $estimatedTotal,
    ]);
} catch (PDOException $error) {
    if ($pdo->inTransaction()) {
        $pdo->rollBack();
    }
    error_log('SampahKu collection creation failed: ' . $error->getMessage());
    respond(500, ['error' => 'Permintaan setoran tidak dapat disimpan.']);
}
