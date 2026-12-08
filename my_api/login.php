<?php
include 'db_config.php';

$email = $_POST['email'] ?? '';
$password = $_POST['password'] ?? '';

$stmt = $conn->prepare("SELECT * FROM users WHERE email = ?");
$stmt->bind_param("s", $email);
$stmt->execute();
$result = $stmt->get_result();

if ($result->num_rows > 0) {
    $user = $result->fetch_assoc();
    // ตรวจสอบรหัสผ่านที่เข้ารหัสไว้
    if (password_verify($password, $user['password'])) {
        echo json_encode([
            "status" => "success",
            "message" => "เข้าสู่ระบบสำเร็จ",
            "user_id" => $user['user_id'],
            "user_email" => $user['email'],
            "userName" => $user['name']
        ]);
    } else {
        echo json_encode(["status" => "error", "message" => "รหัสผ่านไม่ถูกต้อง"]);
    }
} else {
    echo json_encode(["status" => "error", "message" => "ไม่พบผู้ใช้งานนี้"]);
}
