<?php
header('Content-Type: application/json');
include 'db_config.php';

// รับค่า user_id 
$user_id = $_REQUEST['user_id'] ?? null;

if (!$user_id) {
    echo json_encode(["status" => "error", "message" => "Missing User ID"]);
    exit; // จบการทำงานทันที
}

// ดึงค่าล่าสุดที่ > 0 ของแต่ละคอลัมน์แยกกัน
$sql = "SELECT 
    (SELECT blood_glucose FROM health_records WHERE user_id = ? AND blood_glucose > 0 ORDER BY created_at DESC LIMIT 1) AS blood_glucose,
    (SELECT hba1c FROM health_records WHERE user_id = ? AND hba1c > 0 ORDER BY created_at DESC LIMIT 1) AS hba1c,
    (SELECT sys FROM health_records WHERE user_id = ? AND sys > 0 ORDER BY created_at DESC LIMIT 1) AS sys,
    (SELECT dias FROM health_records WHERE user_id = ? AND dias > 0 ORDER BY created_at DESC LIMIT 1) AS dias,
    (SELECT hdl FROM health_records WHERE user_id = ? AND hdl > 0 ORDER BY created_at DESC LIMIT 1) AS hdl,
    (SELECT ldl FROM health_records WHERE user_id = ? AND ldl > 0 ORDER BY created_at DESC LIMIT 1) AS ldl,
    (SELECT triglycer FROM health_records WHERE user_id = ? AND triglycer > 0 ORDER BY created_at DESC LIMIT 1) AS triglycer,
    (SELECT egfr FROM health_records WHERE user_id = ? AND egfr > 0 ORDER BY created_at DESC LIMIT 1) AS egfr
";

$stmt = $conn->prepare($sql);

if (!$stmt) {
    echo json_encode(["status" => "error", "message" => "Prepare failed: " . $conn->error]);
    exit;
}

$stmt->bind_param("iiiiiiii", $user_id, $user_id, $user_id, $user_id, $user_id, $user_id, $user_id, $user_id);
$stmt->execute();
$result = $stmt->get_result();

if ($result->num_rows > 0) {
    $data = $result->fetch_assoc();

    // ป้องกันค่าว่าง: ถ้าช่องไหนยังเป็น null ให้ส่งกลับเป็น 0 แทน
    foreach ($data as $key => $value) {
        $data[$key] = $value ?? 0;
    }

    echo json_encode(["status" => "success", "data" => $data]);
} else {
    // กรณีที่ไม่มีข้อมูลเลย
    echo json_encode([
        "status" => "success",
        "data" => [
            "blood_glucose" => 0,
            "hba1c" => 0,
            "sys" => 0,
            "dias" => 0,
            "hdl" => 0,
            "ldl" => 0,
            "triglycer" => 0,
            "egfr" => 0
        ]
    ]);
}


$stmt->close();
$conn->close();
exit;
