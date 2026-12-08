<?php
include 'db_config.php';

$email = $_POST['email'] ?? '';
$password = $_POST['password'] ?? '';

// เช็คว่ากรอกข้อมูลครบไหม
if (empty($email) || empty($password)) {
    echo json_encode(["status" => "error", "message" => "กรุณากรอกข้อมูลให้ครบ"]);
    exit();
}

// เช็ครูปแบบอีเมล (@)
if (!filter_var($email, FILTER_VALIDATE_EMAIL)) {
    echo json_encode(["status" => "error", "message" => "รูปแบบอีเมลไม่ถูกต้อง"]);
    exit();
}

// เช็คอีเมลซ้ำ
$check = $conn->prepare("SELECT email FROM users WHERE email = ?");
$check->bind_param("s", $email);
$check->execute();
$result = $check->get_result();

if ($result->num_rows > 0) {
    echo json_encode(["status" => "error", "message" => "อีเมลนี้ถูกใช้งานแล้ว"]);
} else {
    // เข้ารหัสรหัสผ่านก่อนเก็บ (ทำการ Hash)
    $hashed_password = password_hash($password, PASSWORD_DEFAULT);

    $stmt = $conn->prepare("INSERT INTO users (email, password) VALUES (?, ?)");
    $stmt->bind_param("ss", $email, $hashed_password);

    if ($stmt->execute()) {
        echo json_encode(["status" => "success", "message" => "ลงทะเบียนสำเร็จ"]);
    } else {
        echo json_encode(["status" => "error", "message" => "เกิดข้อผิดพลาดในการบันทึกข้อมูล"]);
    }
}
