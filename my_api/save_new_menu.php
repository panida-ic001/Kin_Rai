<?php
include 'db_config.php';

// รับค่าจากหน้า add_custom_menu
$user_id = $_POST['user_id'] ?? '';

$nameMenu = $_POST['nameMenu'] ?? '';
$calories = (int)($_POST['calories'] ?? 0);
$protein  = (float)($_POST['protein'] ?? 0);
$carbs    = (float)($_POST['carbs'] ?? 0);
$fat      = (float)($_POST['fat'] ?? 0);
$fibre    = (float)($_POST['fibre'] ?? 0);
$sugar    = (float)($_POST['sugar'] ?? 0);
$sodium   = (float)($_POST['sodium'] ?? 0);
$calcium  = (float)($_POST['calcium'] ?? 0);
$phos     = (float)($_POST['phos'] ?? 0);
$magnesium = (float)($_POST['magne'] ?? 0);
$potassium = (float)($_POST['potas'] ?? 0);
$iron      = (float)($_POST['iron'] ?? 0);
$omega3    = (float)($_POST['omega3'] ?? 0);

$status = 'pending';

if (empty($user_id)) {
    echo json_encode(["status" => "error", "message" => "ไม่มีรหัสผู้ใช้มา"]);
    exit;
}

if (empty($nameMenu)) {
    echo json_encode(["status" => "error", "message" => "กรุณาระบุชื่อเมนู"]);
    exit;
}

// คำสั่ง SQL (ตรวจสอบชื่อ Column ให้ตรงกับ Table ในฐานข้อมูล)
$sql = "INSERT INTO menus (`menu_name`, 
    `calories`, 
    `protein`, 
    `carbs`, 
    `fat`, 
    `fibre`, 
    `sugar`, 
    `sodium`, 
    `calcium`, 
    `phosphorus`, 
    `magnesium`, 
    `potassium`, 
    `iron`, 
    `omega3`,
    `status`,
    `created_by`) 
        VALUES ('$nameMenu', $calories, $protein, $carbs, $fat, $fibre, $sugar, $sodium, $calcium, $phos, $magnesium, $potassium, $iron, $omega3, '$status', '$user_id')";

if ($conn->query($sql) === TRUE) {
    echo json_encode([
        "status" => "success",
        "menu_id" => $conn->insert_id
    ]);
} else {
    echo json_encode(["status" => "error", "message" => "SQL Error: " . $conn->error]);
}

$conn->close();
