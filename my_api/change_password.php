<?php
header('Content-Type: application/json; charset=utf-8');
include 'db_config.php';

// รับค่าจากหน้า change_password
if ($_SERVER["REQUEST_METHOD"] == "POST") {
    $user_id = trim($_POST['user_id'] ?? '');
    $old_password = trim($_POST['old_password'] ?? '');
    $new_password = trim($_POST['new_password'] ?? '');

    if (empty($user_id) || empty($old_password) || empty($new_password)) {
        echo json_encode(["status" => "error", "message" => "กรุณาส่งข้อมูลให้ครบถ้วน"]);
        exit;
    }

    // 1. ดึงรหัสผ่าน (ที่ถูก Hash ไว้) จากฐานข้อมูล
    $stmt = $conn->prepare("SELECT password FROM users WHERE user_id = ?");
    $stmt->bind_param("i", $user_id);
    $stmt->execute();
    $res = $stmt->get_result();
    $user = $res->fetch_assoc();

    if (!$user) {
        echo json_encode(["status" => "error", "message" => "ไม่พบผู้ใช้นี้ในระบบ"]);
        exit;
    }

    // 🔴 จุดที่ 1: ตรวจสอบรหัสผ่านด้วย password_verify()
    if (!password_verify($old_password, $user['password'])) {
        echo json_encode(["status" => "error", "message" => "รหัสผ่านเดิมไม่ถูกต้อง"]);
        exit;
    }

    // 🔴 จุดที่ 2: เข้ารหัสรหัสผ่านใหม่ก่อนบันทึกลงฐานข้อมูล
    $hashed_new_password = password_hash($new_password, PASSWORD_DEFAULT);

    // 2. อัปเดตรหัสผ่านใหม่ที่ผ่านการ Hash แล้ว
    $stmt_update = $conn->prepare("UPDATE users SET password = ? WHERE user_id = ?");
    $stmt_update->bind_param("si", $hashed_new_password, $user_id);

    if ($stmt_update->execute()) {
        echo json_encode(["status" => "success", "message" => "เปลี่ยนรหัสผ่านสำเร็จ"]);
    } else {
        echo json_encode(["status" => "error", "message" => "อัปเดตรหัสผ่านล้มเหลว"]);
    }

    $stmt->close();
    $stmt_update->close();
    $conn->close();
} else {
    echo json_encode(["status" => "error", "message" => "Method ไม่รองรับ"]);
}
