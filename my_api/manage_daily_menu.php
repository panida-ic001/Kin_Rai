<?php
// date_default_timezone_set('Asia/Bangkok');
include 'db_config.php';

$action = $_POST['action'];
$user_id = $_POST['user_id'];
$menu_id = $_POST['menu_id'];

if ($user_id === '' || $menu_id === '') {
    echo json_encode(["status" => "error", "message" => "ข้อมูลไม่ครบ: user_id=$user_id, menu_id=$menu_id"]);
    exit;
}

if ($action == 'add') {
    $sql = "INSERT INTO food_history (user_id, menu_id, created_at) VALUES (?, ?, NOW())";
    $stmt = $conn->prepare($sql);
    $stmt->bind_param("ii", $user_id, $menu_id);
} else if ($action == 'remove') {
    // ลบเฉพาะรายการล่าสุดของเมนูนั้นๆ สำหรับ user นั้น  DATE(created_at) = CURDATE() LIMIT 1
    $sql = "DELETE FROM food_history WHERE user_id = ? AND menu_id = ? AND DATE(created_at) = CURDATE() LIMIT 1";
    $stmt = $conn->prepare($sql);
    $stmt->bind_param("ii", $user_id, $menu_id);
}


if (isset($stmt) && $stmt->execute()) {
    $stmt->close();
    $warnings = [];
    $remaining_quota = [];



    // ดึงน้ำหนัก (เพื่อคำนวณโปรตีน)
    $stmt_u = $conn->prepare("SELECT weight FROM users WHERE user_id = ?");
    $stmt_u->bind_param("i", $user_id);
    $stmt_u->execute();
    $user_data = $stmt_u->get_result()->fetch_assoc();
    $weight = floatval($user_data['weight'] ?? 60);
    $stmt_u->close();

    // ดึงข้อมูลสุขภาพ (โรค)
    $sql_health = "SELECT * FROM health_records WHERE user_id = ? ORDER BY created_at DESC LIMIT 1";
    $stmt_h = $conn->prepare($sql_health);
    $stmt_h->bind_param("i", $user_id);
    $stmt_h->execute();
    $health = $stmt_h->get_result()->fetch_assoc();
    $stmt_h->close();

    // ดึงโควตาเป้าหมาย
    $stmt_profile = $conn->prepare("SELECT target_cal, target_protein, target_fat, target_carb FROM user_health_profile WHERE user_id = ?");
    $stmt_profile->bind_param("i", $user_id);
    $stmt_profile->execute();
    $profile_data = $stmt_profile->get_result()->fetch_assoc();
    $stmt_profile->close();

    // ตั้งค่า Limit พื้นฐาน
    $limit_sodium = 2000;
    $limit_sugar = 24;
    $limit_cholesterol = 300;
    $limit_potassium = 3500;
    $limit_phosphorus = 1000;
    $limit_fat = floatval($profile_data['target_fat'] ?? 65);
    $limit_protein = floatval($profile_data['target_protein'] ?? ($weight * 1.0));

    // ปรับลด Limit ให้เป็นตาม "โรคที่เป็น"
    if ($health) {
        if ($health['blood_glucose'] >= 126 || $health['hba1c'] >= 6.5 || $health['ldl'] >= 130 || $health['triglycer'] >= 150) {
            $limit_cholesterol = min($limit_cholesterol, 200);
        }
        if ($health['sys'] >= 130 || $health['dias'] >= 80 || $health['ldl'] >= 130 || $health['triglycer'] >= 150) {
            $limit_fat = min($limit_fat, 60);
        }
        if ($health['egfr'] > 0 && $health['egfr'] < 90) { // โรคไต
            $limit_potassium = min($limit_potassium, 2100);
            $limit_phosphorus = min($limit_phosphorus, 800);
            if ($health['egfr'] >= 30) {
                $limit_protein = min($limit_protein, $weight * 0.6); // ระยะ 1-3
            } else {
                $limit_protein = $weight * 1.1; // ฟอกไต
            }
        }
    }

    // รวมยอดสารอาหารที่กินไปทั้งหมดของวันนี้ (รวมเมนูที่เพิ่งกดเพิ่มด้วย)
    $sql_sum = "SELECT 
                    IFNULL(SUM(m.calories), 0) as total_cal,
                    IFNULL(SUM(m.protein), 0) as sum_protein,
                    IFNULL(SUM(m.fat), 0) as sum_fat,
                    IFNULL(SUM(m.sodium), 0) as sum_sodium,
                    IFNULL(SUM(m.sugar), 0) as sum_sugar,
                    IFNULL(SUM(m.cholesterol), 0) as sum_cholesterol,
                    IFNULL(SUM(m.potassium), 0) as sum_potassium,
                    IFNULL(SUM(m.phosphorus), 0) as sum_phosphorus
                    FROM food_history fh
                    JOIN menus m ON fh.menu_id = m.menu_id
                    WHERE fh.user_id = ? AND DATE(fh.created_at) = CURDATE()";
    $stmt_sum = $conn->prepare($sql_sum);
    $stmt_sum->bind_param("i", $user_id);
    $stmt_sum->execute();
    $consumed = $stmt_sum->get_result()->fetch_assoc();
    $stmt_sum->close();

    // ตรวจสอบว่ามีค่าไหนเกิน 70% หรือ 100% หรือไม่
    $check_limits = [
        ['name' => 'แคลอรี่', 'consumed' => $consumed['total_cal'], 'limit' => $profile_data['target_cal'], 'unit' => 'kcal'],
        ['name' => 'โซเดียม', 'consumed' => $consumed['sum_sodium'], 'limit' => $limit_sodium, 'unit' => 'mg'],
        ['name' => 'น้ำตาล', 'consumed' => $consumed['sum_sugar'], 'limit' => $limit_sugar, 'unit' => 'g'],
        ['name' => 'ไขมัน', 'consumed' => $consumed['sum_fat'], 'limit' => $limit_fat, 'unit' => 'g'],
        ['name' => 'คอเลสเตอรอล', 'consumed' => $consumed['sum_cholesterol'], 'limit' => $limit_cholesterol, 'unit' => 'mg'],
        ['name' => 'โปรตีน', 'consumed' => $consumed['sum_protein'], 'limit' => $limit_protein, 'unit' => 'g'],
        ['name' => 'โพแทสเซียม', 'consumed' => $consumed['sum_potassium'], 'limit' => $limit_potassium, 'unit' => 'mg'],
        ['name' => 'ฟอสฟอรัส', 'consumed' => $consumed['sum_phosphorus'], 'limit' => $limit_phosphorus, 'unit' => 'mg']
    ];

    foreach ($check_limits as $item) {
        if ($item['limit'] > 0) {
            // สร้างตัวเลขโควตาที่เหลือ
            $rem = $item['limit'] - $item['consumed'];
            $rem = $rem < 0 ? 0 : round($rem, 2); // ติดลบให้โชว์เป็น 0
            $remaining_quota[$item['name']] = $rem . " " . $item['unit'];

            // สร้างแจ้งเตือนเฉพาะตอน Add
            if ($action == 'add') {
                // ทะลุ 100%
                if ($item['consumed'] >= $item['limit']) {
                    $warnings[] = ["nutrient" => $item['name'], "level" => "danger", "message" => "อันตราย! คุณกิน " . $item['name'] . " ทะลุเกณฑ์ที่ปลอดภัยกับโรคของคุณแล้ว (" . round($item['consumed']) . "/" . round($item['limit']) . " " . $item['unit'] . ")"];
                } else if ($item['consumed'] >= $item['limit'] * 0.7) { //กินถึง 70%
                    $warnings[] = ["nutrient" => $item['name'], "level" => "warning", "message" => "ระวัง! " . $item['name'] . " ใกล้จะเกินเกณฑ์ที่ปลอดภัยแล้ว (" . round($item['consumed']) . "/" . round($item['limit']) . " " . $item['unit'] . ")"];
                }
            }
        }
    }

    // ส่งสถานะกลับไปพร้อมกับคำเตือน
    echo json_encode([
        "status" => "success",
        "warnings" => $warnings,
        "remaining_quota" => $remaining_quota
    ]);
} else {
    echo json_encode(["status" => "error", "message" => $conn->error]);
}
