<?php
header('Content-Type: application/json; charset=utf-8');
include 'db_config.php';

//  รับค่าจากแอป
$user_id = $_REQUEST['user_id'] ?? null;

// ค่า Smartwatch ที่ส่งมา
$heart_rate  = floatval($_REQUEST['heart_rate'] ?? 0);
$sleep       = floatval($_REQUEST['sleep'] ?? 8);
$hrv         = floatval($_REQUEST['hrv'] ?? 50);
$burned_cals = floatval($_REQUEST['burned_cals'] ?? 0);

if (!$user_id) {
    echo json_encode(["status" => "error", "message" => "Missing User ID"]);
    exit;
}

// ดึงน้ำหนักจาก users เพื่อคำนวณโปรตีน
$stmt_u = $conn->prepare("SELECT weight FROM users WHERE user_id = ?");
$stmt_u->bind_param("i", $user_id);
$stmt_u->execute();
$user_data = $stmt_u->get_result()->fetch_assoc();
$weight = floatval($user_data['weight'] ?? 60);
$stmt_u->close();

// ดึงข้อมูลโรค
$sql_health = "SELECT * FROM health_records WHERE user_id = ? ORDER BY created_at DESC LIMIT 1";
$stmt_h = $conn->prepare($sql_health);
$stmt_h->bind_param("i", $user_id);
$stmt_h->execute();
$health = $stmt_h->get_result()->fetch_assoc();
$stmt_h->close();

// รวมสารอาหารทั้งหมดที่กินวันนี้
$sql_sum = "SELECT 
            SUM(m.protein) as sum_protein,
            SUM(m.carbs) as sum_carbs,
            SUM(m.fat) as sum_fat,
            SUM(m.sodium) as sum_sodium,
            SUM(m.sugar) as sum_sugar,
            SUM(m.cholesterol) as sum_cholesterol,
            SUM(m.potassium) as sum_potassium,
            SUM(m.phosphorus) as sum_phosphorus
            FROM food_history fh
            JOIN menus m ON fh.menu_id = m.menu_id
            WHERE fh.user_id = ? AND DATE(fh.created_at) = CURDATE()";
$stmt_sum = $conn->prepare($sql_sum);
$stmt_sum->bind_param("i", $user_id);
$stmt_sum->execute();
$consumed = $stmt_sum->get_result()->fetch_assoc();
$stmt_sum->close();

// ดึงค่า limit_target
$stmt_profile = $conn->prepare("SELECT target_protein, target_fat, target_carb FROM user_health_profile WHERE user_id = ?");
$stmt_profile->bind_param("i", $user_id);
$stmt_profile->execute();
$profile_data = $stmt_profile->get_result()->fetch_assoc();
$stmt_profile->close();

//กำหนดค่า Limit รายวันพื้นฐาน
$limit_daily_sodium = 2000;
$limit_daily_sugar = 24;
$limit_daily_cholesterol = 300;
$limit_daily_potassium = 3500;
$limit_daily_phosphorus = 1000;

// ใช้ค่าจาก DB ถ้าไม่มีให้ใช้ Default
$limit_daily_fat = floatval($profile_data['target_fat'] ?? 65);
$limit_daily_protein = floatval($profile_data['target_protein'] ?? ($weight * 1.0));
$limit_daily_carbs = floatval($profile_data['target_carbs'] ?? 250);

$detected_diseases = [];
$advice_messages = [];
$kidney_risk = false;

$advice_messages[] = "ควรจำกัดโซเดียมที่รับประทานให้ไม่เกิน 2000 มิลลิกรัมต่อวัน หรือประมาณ 666 มิลลิกรัมต่อมื้อ";
$advice_messages[] = "ควรจำกัดน้ำตาลที่รับประทานให้ไม่เกิน 24 กรัมต่อวัน หรือประมาณ 8 กรัมต่อมื้อ";

// ปรับ Limit ตามโรค
if ($health) {
    // เบาหวาน ไขมัน
    if ($health['blood_glucose'] >= 126 || $health['hba1c'] >= 6.5 || $health['ldl'] >= 130 || $health['triglycer'] >= 150) {
        $limit_daily_cholesterol = min($limit_daily_cholesterol, 200);
        if ($health['blood_glucose'] >= 126 || $health['hba1c'] >= 6.5) $detected_diseases[] = "โรคเบาหวาน";
        if ($health['ldl'] >= 130 || $health['triglycer'] >= 150) $detected_diseases[] = "โรคไขมันในเลือดสูง";
        $advice_messages[] = "ควรจำกัดคอเลสเตอรอลที่รับประทานให้ไม่เกิน 200 มิลลิกรัมต่อวัน";
    }
    // ความดัน ไขมัน
    if ($health['sys'] >= 130 || $health['dias'] >= 80 || $health['ldl'] >= 130 || $health['triglycer'] >= 150) {
        $limit_daily_fat = min($limit_daily_fat, 60);
        if ($health['sys'] >= 130 || $health['dias'] >= 80) $detected_diseases[] = "โรคความดันสูง";
        $advice_messages[] = "ควรจำกัดไขมันที่รับประทานให้ไม่เกิน 60 กรัมต่อวัน";
    }
    // ไต
    if ($health['egfr'] > 0 && $health['egfr'] < 90) {
        $kidney_risk = true;
        $limit_daily_potassium = min($limit_daily_potassium, 2100);
        $advice_messages[] = "ควรจำกัดโพแทสเซียมที่รับประทานให้ไม่เกิน 2100 มิลลิกรัมต่อวัน หรือประมาณ 700 มิลลิกรัมต่อมื้อ";
        $limit_daily_phosphorus = min($limit_daily_phosphorus, 800);
        $advice_messages[] = "ควรจำกัดฟอสฟอรัสที่รับประทานให้ไม่เกิน 800 มิลลิกรัมต่อวัน หรือประมาณ 266 มิลลิกรัมต่อมื้อ";
        if ($health['egfr'] >= 30) {
            $limit_daily_protein = min($limit_daily_protein, $weight * 0.6);
            $detected_diseases[] = "โรคไต (ระยะ 1-3)";
            $advice_messages[] = "ควรจำกัดโปรตีน 0.6 กรัม/น้ำหนักตัว 1 กก.";
        } else {
            $limit_daily_protein = $weight * 1.1;
            $detected_diseases[] = "โรคไต (ระยะ 4-5)";
            $advice_messages[] = "ควรจำกัดโปรตีน 1.1 กรัม/น้ำหนักตัว 1 กก. (กรณีฟอกไต)";
        }
    }
} else {
    $detected_diseases[] = "ไม่พบข้อมูลสุขภาพ";
}

// คำนวณโควตาที่เหลือสำหรับมื้อนี้
$rem_sodium = max(0, $limit_daily_sodium - ($consumed['sum_sodium'] ?? 0));
$rem_sugar = max(0, $limit_daily_sugar - ($consumed['sum_sugar'] ?? 0));
$rem_fat = max(0, $limit_daily_fat - ($consumed['sum_fat'] ?? 0));
$rem_carbs = max(0, $limit_daily_carbs - ($consumed['sum_carbs'] ?? 0));
$rem_cholesterol = max(0, $limit_daily_cholesterol - ($consumed['sum_cholesterol'] ?? 0));
$rem_protein = max(0, $limit_daily_protein - ($consumed['sum_protein'] ?? 0));
$rem_potassium = max(0, $limit_daily_potassium - ($consumed['sum_potassium'] ?? 0));
$rem_phosphorus = max(0, $limit_daily_phosphorus - ($consumed['sum_phosphorus'] ?? 0));

// เช็คค่า max สุดของสารอาหารที่ได้
$max_sodium = min($limit_daily_sodium / 3, $rem_sodium);
$max_sugar = min($limit_daily_sugar / 3, $rem_sugar);
$max_fat = min($limit_daily_fat / 3, $rem_fat);
$max_cholesterol = min($limit_daily_cholesterol / 3, $rem_cholesterol);
$max_protein = min($limit_daily_protein / 3, $rem_protein);
$max_carbs = min($limit_daily_carbs / 3, $rem_carbs);

$disease_conditions = [];
$disease_conditions[] = "status = 'approved'";
$disease_conditions[] = "sodium <= $max_sodium";
$disease_conditions[] = "sugar <= $max_sugar";
$disease_conditions[] = "fat <= $max_fat";
$disease_conditions[] = "cholesterol <= $max_cholesterol";

if ($kidney_risk) {
    $max_potassium = min(700, $rem_potassium);
    $max_phosphorus = min(300, $rem_phosphorus);
    $disease_conditions[] = "phosphorus <= $max_phosphorus";
    $disease_conditions[] = "potassium <= $max_potassium";
    $disease_conditions[] = "protein <= $max_protein";
}

// แนะนำตาม Smartwatch
$smartwatch_conditions = [];
if ($heart_rate > 100) {
    $smartwatch_conditions[] = "(magnesium >= 30 OR omega3 >= 0.2)";
    $advice_messages[] = "หัวใจเต้นเร็ว: แนะนำแมกนีเซียมและไขมันดี";
}
if ($sleep < 6) {
    $smartwatch_conditions[] = "magnesium >= 30 OR omega3 >= 0.2";
    $advice_messages[] = "พักผ่อนน้อย: แนะนำอาหารช่วยผ่อนคลาย";
}
if ($hrv < 40 && $hrv > 0) {
    $smartwatch_conditions[] = "(omega3 >= 0.2 OR magnesium >= 30)";
    $advice_messages[] = "ความเครียดสูง: แนะนำโอเมก้า 3";
}
if ($burned_cals < 300 && $burned_cals > 0) {
    $smartwatch_conditions[] = "sugar <= 5";
    $smartwatch_conditions[] = "fibre >= 2";
    $advice_messages[] = "กิจกรรมน้อย: คุมน้ำตาลและเน้นใยอาหาร";
} elseif ($burned_cals > 500) {
    $smartwatch_conditions[] = "protein >= 15";
    $advice_messages[] = "เผาผลาญสูง: แนะนำโปรตีนซ่อมแซมร่างกาย";
}

// SQL ดึงข้อมูล
$recommended_menus = [];
$search_level = 0;
$used_menu_ids = [];

// ฟังก์ชันสำหรับดึงข้อมูลและเติมใส่ $recommended_menus
function fetchAndAppendMenus($conn, $sql, &$recommended_menus, &$used_menu_ids, $limit, $level)
{
    if ($limit <= 0) return 0;

    $sql .= " LIMIT $limit";
    $result = $conn->query($sql);
    $added_count = 0;

    if ($result && $result->num_rows > 0) {
        while ($row = $result->fetch_assoc()) {
            $row['image_url'] = convertUrl($row['image_url']);
            $row['recommend_level'] = $level;
            $recommended_menus[] = $row;

            $menu_id_key = isset($row['menu_id']) ? 'menu_id' : 'id';
            $used_menu_ids[] = $row[$menu_id_key];

            $added_count++;
        }
    }
    return $added_count;
}

function getNotInCondition($used_menu_ids, $key_name = 'menu_id')
{
    if (empty($used_menu_ids)) return "";
    $ids_str = implode(",", $used_menu_ids);
    return "$key_name NOT IN ($ids_str)";
}

// เริ่มการคัดกรอง

// ระดับที่ 1: ดีที่สุด (โรค + นาฬิกา + โควตาที่เหลือ)
$all_conditions = array_merge($disease_conditions, $smartwatch_conditions);
$sql_level_1 = "SELECT *, image_url as imageUrl FROM menus";
if (!empty($all_conditions)) {
    $sql_level_1 .= " WHERE " . implode(" AND ", $all_conditions);
}
$sql_level_1 .= " ORDER BY RAND()";

$added = fetchAndAppendMenus($conn, $sql_level_1, $recommended_menus, $used_menu_ids, 5, 1);

if ($added > 0) {
    $search_level = 1;
    $advice_messages[] = "แสดงเมนูที่เหมาะสมที่สุดตามปริมาณสารอาหารที่รับประทานได้ ข้อมูลโรค และนาฬิกาของคุณ";
}

// ระดับที่ 2: รองลงมา (โควตาและโรคา)
if (count($recommended_menus) < 5) {
    $needed = 5 - count($recommended_menus);
    $conditions_level_2 = $disease_conditions;

    $not_in_cond = getNotInCondition($used_menu_ids);
    if (!empty($not_in_cond)) {
        $conditions_level_2[] = $not_in_cond;
    }

    $sql_level_2 = "SELECT *, image_url as imageUrl FROM menus";
    if (!empty($conditions_level_2)) {
        $sql_level_2 .= " WHERE " . implode(" AND ", $conditions_level_2);
    }
    $sql_level_2 .= " ORDER BY RAND()";

    $added = fetchAndAppendMenus($conn, $sql_level_2, $recommended_menus, $used_menu_ids, $needed, 2);

    if ($search_level == 0 && $added > 0) {
        $search_level = 2;
        $advice_messages[] = "แสดงเมนูที่ปลอดภัยกับโรคของคุณและปริมาณสารอาหารที่รับประทานได้";
    } elseif ($added > 0) {
        $advice_messages[] = "พร้อมเมนูทางเลือกที่ปลอดภัยกับโรคของคุณและปริมาณสารอาหารที่รับประทานได้";
    }
}

// ระดับที่ 3: โควตาหมดหาอะไรไม่เจอ แนะนำให้ปลอดภัยกับโรค
if (count($recommended_menus) < 5) {
    $needed = 5 - count($recommended_menus);

    $safe_conditions = [
        "sodium <= 500",
        "sugar <= 5",
        "fat <= 10",
    ];

    if (in_array("โรคไขมันในเลือดสูง", $detected_diseases) || in_array("โรคเบาหวาน", $detected_diseases)) {
        $safe_conditions[] = "cholesterol <= 50";
    }

    if ($kidney_risk) {
        $safe_conditions[] = "potassium <= 700";
        $safe_conditions[] = "phosphorus <= 300";
        $safe_conditions[] = "protein <= 15";
    }

    $not_in_cond = getNotInCondition($used_menu_ids);
    if (!empty($not_in_cond)) {
        $safe_conditions[] = $not_in_cond;
    }

    $safe_where_clause = implode(" AND ", $safe_conditions);
    $sql_level_3 = "SELECT *, image_url as imageUrl FROM menus WHERE status = 'approved' && $safe_where_clause ORDER BY RAND()";

    $added = fetchAndAppendMenus($conn, $sql_level_3, $recommended_menus, $used_menu_ids, $needed, 3);

    if ($search_level == 0 && $added > 0) {
        $search_level = 3;
        $advice_messages[] = "ปริมาณสารอาหารที่รับประทานได้วันนี้ของคุณหมดแล้ว! ระบบจึงแสดงเมนูพื้นฐานที่ปลอดภัยกับโรคของคุณแทน";
    }
}

// ฟังก์ชันแปลงลิงก์
function convertUrl($raw_url)
{
    // เพิ่ม Base URL ของ Server
    $base_url = "http://10.0.2.2/my_api/uploads/menus/";

    // ชื่อไฟล์ว่างเปล่า ให้คืนค่าว่างกลับไป
    if (empty($raw_url)) {
        return "";
    }

    // ชื่อไฟล์ไม่ได้ขึ้นต้นด้วย http เอา Base URL มาต่อ
    if (strpos($raw_url, 'http') === false) {
        return $base_url . $raw_url;
    }

    // เป็น URL เต็มแล้วก็คืนค่าเดิมกลับไป
    return $raw_url;
}

echo json_encode([
    "status" => "success",
    "debug_level" => $search_level,
    "health_summary" => [
        "diseases" => array_unique($detected_diseases),
        "advice" => array_unique($advice_messages)
    ],
    "remaining_quota" => [
        "sodium" => round($rem_sodium, 2),
        "sugar" => round($rem_sugar, 2),
        "fat" => round($rem_fat, 2),
        "carbs" => round($rem_carbs, 2),
        "cholesterol" => round($rem_cholesterol, 2),
        "protein" => round($rem_protein, 2),
        "potassium" => round($rem_potassium, 2),
        "phosphorus" => round($rem_phosphorus, 2)
    ],
    "data" => $recommended_menus
], JSON_UNESCAPED_UNICODE);

$conn->close();
