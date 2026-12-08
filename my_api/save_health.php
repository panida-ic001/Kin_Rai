<?php
include 'db_config.php';

// รับจากหน้า add_health
$user_id = $_POST['user_id'] ?? null;

$input_data = [
    'blood_glucose' => $_POST['blood_glucose'] ?? null,
    'hba1c'         => $_POST['hba1c'] ?? null,
    'sys'           => $_POST['sys'] ?? null,
    'dias'          => $_POST['dias'] ?? null,
    'hdl'           => $_POST['hdl'] ?? null,
    'ldl'           => $_POST['ldl'] ?? null,
    'triglycer'     => $_POST['triglycer'] ?? null,
    'egfr'          => $_POST['egfr'] ?? null,
];

if (!$user_id) {
    echo json_encode(["status" => "error", "message" => "Missing User ID"]);
    exit;
}

// ประกาศรายชื่อฟิลด์ เพื่อให้ใช้ได้ทั่วทั้งไฟล์ 
$fields_list = ['blood_glucose', 'hba1c', 'sys', 'dias', 'hdl', 'ldl', 'triglycer', 'egfr'];

// ตรวจสอบว่าวันนี้มีข้อมูลหรือยัง
$check_sql = "SELECT record_id FROM health_records WHERE user_id = ? AND DATE(created_at) = CURDATE()";
$check_stmt = $conn->prepare($check_sql);
$check_stmt->bind_param("i", $user_id);
$check_stmt->execute();
$result = $check_stmt->get_result();

$execute_success = false;
$action = "";

if ($result->num_rows > 0) {

    // มีข้อมูลของวันนี้แล้ว -> UPDATE (แก้ไขเฉพาะค่าใหม่)
    $row = $result->fetch_assoc();
    $record_id = $row['record_id'];

    $data_to_update = [];
    foreach ($input_data as $key => $val) {
        // เช็คว่ามีค่าที่กรอกมา
        if ($val !== null && $val !== '' && $val != 0) {
            $data_to_update[$key] = $val;
        }
    }

    if (!empty($data_to_update)) {
        $update_parts = [];
        $types = "";
        $values = [];
        foreach ($data_to_update as $key => $val) {
            $update_parts[] = "`$key` = ?";
            $types .= "d";
            $values[] = $val;
        }

        $sql = "UPDATE health_records SET " . implode(', ', $update_parts) . " WHERE record_id = ?";
        $types .= "i";
        $values[] = $record_id;

        $stmt = $conn->prepare($sql);
        $stmt->bind_param($types, ...$values);
        $execute_success = $stmt->execute();
        $action = "updated";
    } else {
        $execute_success = true;
        $action = "no_change";
    }
} else {

    // ยังไม่มีข้อมูลวันนี้ INSERT
    $final_insert_data = [];

    // วนลูปเช็คเฉพาะค่าที่ผู้ใช้ส่งมา
    foreach ($fields_list as $field) {
        // ใช้ค่าใหม่ที่ส่งมา
        if (isset($input_data[$field]) && $input_data[$field] !== '' && $input_data[$field] != 0) {
            $final_insert_data[$field] = $input_data[$field];
        }
        // ถ้าไม่ได้กรอกมา ให้ตั้งค่าเป็น 0 (ไม่ดึงค่าจากวันเก่าแล้ว)
        else {
            $final_insert_data[$field] = 0;
        }
    }

    // สร้าง SQL INSERT
    $keys_with_backticks = array_map(function ($key) {
        return "`$key`";
    }, array_keys($final_insert_data));

    // เอาคอลัมมาต่อกันด้วย ,
    $columns = implode(', ', $keys_with_backticks);
    // สร้างเครื่องหมาย ? ให้เท่ากับจำนวนข้อมูลที่จะบันทึก
    $placeholders = implode(', ', array_fill(0, count($final_insert_data), '?'));

    $types = "i" . str_repeat("d", count($final_insert_data));
    $values = array_values($final_insert_data);
    array_unshift($values, $user_id);

    $sql = "INSERT INTO health_records (user_id, $columns) VALUES (?, $placeholders)";

    $stmt = $conn->prepare($sql);
    if (!$stmt) {
        echo json_encode(["status" => "error", "message" => "Prepare failed: " . $conn->error]);
        exit;
    }

    $stmt->bind_param($types, ...$values);
    $execute_success = $stmt->execute();
    $action = "inserted_today_only";
}


// ส่งข้อมูลล่าสุดกลับ
if ($execute_success) {
    $sql_get_latest = "SELECT * FROM health_records WHERE user_id = ? AND DATE(created_at) = CURDATE()";
    $stmt_latest = $conn->prepare($sql_get_latest);
    $stmt_latest->bind_param("i", $user_id);
    $stmt_latest->execute();
    $result_latest = $stmt_latest->get_result();
    $latest_data = $result_latest->fetch_assoc();

    echo json_encode([
        "status" => "success",
        "message" => "Data processed successfully ($action)",
        "data" => $latest_data
    ]);
} else {
    echo json_encode([
        "status" => "error",
        "message" => "Database error: " . ($stmt->error ?? "Unknown error")
    ]);
}
