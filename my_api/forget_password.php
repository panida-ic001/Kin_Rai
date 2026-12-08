<?php
include 'db_config.php';

require 'PHPMailer/Exception.php';
require 'PHPMailer/PHPMailer.php';
require 'PHPMailer/SMTP.php';

use PHPMailer\PHPMailer\PHPMailer;
use PHPMailer\PHPMailer\Exception;

$email = $_POST['email'] ?? '';

if ($email) {
    $stmt = $conn->prepare("SELECT user_id FROM users WHERE email = ?");
    $stmt->bind_param("s", $email);
    $stmt->execute();
    $result = $stmt->get_result();

    if ($result->num_rows > 0) {
        // สร้าง Token สุ่ม
        $token = bin2hex(random_bytes(32));

        $sql = "REPLACE INTO password_resets (email, token, expiry) VALUES (?, ?, DATE_ADD(NOW(), INTERVAL 30 MINUTE))";
        $stmt_reset = $conn->prepare($sql);
        $stmt_reset->bind_param("ss", $email, $token);
        $stmt_reset->execute();

        // ส่งอีเมลด้วย PHPMailer
        $resetLink = "http://localhost/my_api/reset_password_view.php?token=" . $token;

        $mail = new PHPMailer(true);
        try {
            // ตั้งค่า SMTP (ตัวอย่างของ Gmail)
            $mail->isSMTP();
            $mail->Host       = 'smtp.gmail.com';
            $mail->SMTPAuth   = true;
            $mail->Username   = 'nida24062546@gmail.com';
            $mail->Password   = 'mewo mrei jzdy pgbr';
            $mail->SMTPSecure = PHPMailer::ENCRYPTION_STARTTLS;
            $mail->Port       = 587;

            $mail->setFrom('noreply@kinrai.com', 'Kin Rai App');
            $mail->addAddress($email);
            $mail->isHTML(true);
            $mail->Subject = 'Reset Your Password';
            $mail->Body    = "คลิกลิงก์เพื่อเปลี่ยนรหัสผ่าน: <a href='$resetLink'>$resetLink</a><br>ลิงก์นี้จะหมดอายุใน 30 นาที";

            $mail->send();
            echo json_encode(["status" => "success", "message" => "ส่งลิงก์รีเซ็ตรหัสผ่านไปที่อีเมลแล้ว"]);
        } catch (Exception $e) {
            echo json_encode(["status" => "error", "message" => "ส่งเมลไม่สำเร็จ: {$mail->ErrorInfo}"]);
        }
    } else {
        echo json_encode(["status" => "error", "message" => "ไม่พบอีเมลนี้ในระบบ"]);
    }
}
