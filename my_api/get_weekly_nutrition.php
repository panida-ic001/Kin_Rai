<?php
header("Content-Type: application/json; charset=UTF-8");
header("Access-Control-Allow-Origin: *");

include 'db_config.php';

$user_id = $_REQUEST['user_id'] ?? '';

if (empty($user_id)) {
    echo json_encode(["status" => "error", "message" => "Missing user_id"]);
    exit();
}

// ดึงเป้าหมายแคลอรี่จาก user_health_profile 
$target_cal = 2000;
$sql_target = "SELECT target_cal FROM user_health_profile WHERE user_id = ?";
if ($stmt_target = $conn->prepare($sql_target)) {
    $stmt_target->bind_param("i", $user_id);
    $stmt_target->execute();
    $res = $stmt_target->get_result()->fetch_assoc();
    if ($res && isset($res['target_cal']) && $res['target_cal'] > 0) {
        $target_cal = $res['target_cal'];
    }
    $stmt_target->close();
}

// หาวันที่ของ วันจันทร์ และ วันอาทิตย์ ในสัปดาห์ปัจจุบัน
$monday = date('Y-m-d', strtotime('monday this week'));
$sunday = date('Y-m-d', strtotime('sunday this week'));

// รวมยอดแคลอรี่จาก food_history และ menus แบบแบ่งตามวัน
$sql = "SELECT 
            DATE(d.created_at) as log_date, 
            IFNULL(SUM(m.calories), 0) as total_cal
        FROM food_history d
        JOIN menus m ON d.menu_id = m.menu_id
        WHERE d.user_id = ? AND DATE(d.created_at) BETWEEN ? AND ?
        GROUP BY DATE(d.created_at)";

$stmt = $conn->prepare($sql);
$stmt->bind_param("iss", $user_id, $monday, $sunday);
$stmt->execute();
$result = $stmt->get_result();

// เตรียม Array สำหรับ 7 วัน (0 = จันทร์, ..., 6 = อาทิตย์) 
$daily_cals = array_fill(0, 7, 0);

$total_weekly_cal = 0;
$days_with_data = 0;
$over_days = 0;

// วนลูปข้อมูลที่หาได้จาก Database
while ($row = $result->fetch_assoc()) {
    $cal = (int)$row['total_cal'];
    $log_date = $row['log_date'];

    // หาว่า log_date ตรงกับวันอะไรในสัปดาห์ (1 = จันทร์, 7 = อาทิตย์)
    $day_index = date('N', strtotime($log_date)) - 1;
    // เติมแคลอรี่ในช่อง index นั้นๆ
    $daily_cals[$day_index] = $cal;
    $total_weekly_cal += $cal;
    $days_with_data++;

    // เช็คว่าแคลอรี่ที่กินวันนี้ เกินเป้าหมายหรือไม่
    if ($cal > $target_cal) {
        $over_days++;
    }
}

// คำนวณค่าเฉลี่ยแคลอรี่ (หารเฉพาะวันที่มีการกินจริง)
$avg_cal = $days_with_data > 0 ? round($total_weekly_cal / $days_with_data) : 0;

echo json_encode([
    "status" => "success",
    "avg_cal" => $avg_cal,
    "over_days" => $over_days,
    "daily_cals" => $daily_cals // คืนเป็น Array
]);

$stmt->close();
$conn->close();
