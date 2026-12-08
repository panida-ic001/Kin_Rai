<?php
header('Content-Type: application/json; charset=utf-8');
include 'db_config.php';

date_default_timezone_set('Asia/Bangkok');

$user_id = $_POST['user_id'] ?? '';
$date = $_POST['date'] ?? date('Y-m-d');

if (empty($user_id)) {
    echo json_encode(["status" => "error", "message" => "Missing User ID"]);
    exit;
}


// ดึงค่าเป้าหมาย (Target) จาก Profile
$target_cal = 2000;
$target_protein = 0;
$target_carb = 0;
$target_fat = 0;

$sql_target = "SELECT target_cal, target_protein, target_carb, target_fat FROM user_health_profile WHERE user_id = ?";
if ($stmt = $conn->prepare($sql_target)) {
    $stmt->bind_param("i", $user_id);
    $stmt->execute();
    $res = $stmt->get_result()->fetch_assoc();

    if ($res) {
        $target_cal = $res['target_cal'] > 0 ? $res['target_cal'] : 2000;
        $target_protein = $res['target_protein'];
        $target_carb = $res['target_carb'];
        $target_fat = $res['target_fat'];
    }
    $stmt->close();
}

// รวมยอดสารอาหารจากตาราง 'food_history'
$sql_sum = "SELECT 
                IFNULL(SUM(m.calories), 0) as total_cal,
                IFNULL(SUM(m.protein), 0) as total_protein,
                IFNULL(SUM(m.carbs), 0) as total_carbs,
                IFNULL(SUM(m.fat), 0) as total_fat,
                IFNULL(SUM(m.fibre), 0) as total_fibre,
                IFNULL(SUM(m.sugar), 0) as total_sugar,
                IFNULL(SUM(m.sodium), 0) as total_sodium
            FROM food_history f 
            JOIN menus m ON f.menu_id = m.menu_id 
            WHERE f.user_id = ? AND DATE(f.created_at) = ?";

if ($stmt_sum = $conn->prepare($sql_sum)) {
    $stmt_sum->bind_param("is", $user_id, $date);
    $stmt_sum->execute();
    $result = $stmt_sum->get_result()->fetch_assoc();
    $stmt_sum->close();
} else {
    echo json_encode(["status" => "error", "message" => "SQL Error: " . $conn->error]);
    exit;
}

// ส่งผลลัพธ์
echo json_encode([
    "status" => "success",
    "data" => [
        "target_cal" => (int)$target_cal,
        "target_protein" => (float)$target_protein,
        "target_carbs" => (float)$target_carb,
        "target_fat" => (float)$target_fat,

        "consumed_cal" => (int)$result['total_cal'],
        "protein" => (float)$result['total_protein'],
        "carbs" => (float)$result['total_carbs'],
        "fat" => (float)$result['total_fat'],
        "fibre" => (float)$result['total_fibre'],
        "sugar" => (float)$result['total_sugar'],
        "sodium" => (float)$result['total_sodium'],
    ]
]);
