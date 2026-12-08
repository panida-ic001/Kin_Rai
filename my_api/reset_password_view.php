<?php
include 'db_config.php';

header('Content-Type: text/html; charset=utf-8');

// รับค่า
$token = $_GET['token'] ?? '';

$is_valid = false;
$email = '';
$is_success = false;

// ตรวจสอบ Token ว่าถูกต้องและยังไม่หมดอายุไหม
if ($token) {
    // เช็ค Token โดยเปรียบเทียบเวลากับฐานข้อมูล
    $stmt = $conn->prepare("SELECT email FROM password_resets WHERE token = ? AND expiry > NOW()");
    $stmt->bind_param("s", $token);
    $stmt->execute();
    $result = $stmt->get_result();

    if ($row = $result->fetch_assoc()) {
        $is_valid = true;
        $email = $row['email'];
    }
}

// ถ้ามีการส่งฟอร์มรหัสผ่านใหม่เข้ามา และ Token ยังไม่หมดอายุ
if ($_SERVER["REQUEST_METHOD"] == "POST" && isset($_POST['new_password']) && $is_valid) {
    $new_pass = password_hash($_POST['new_password'], PASSWORD_DEFAULT);

    // อัปเดตรหัสผ่านใหม่ลงตาราง users
    $update = $conn->prepare("UPDATE users SET password = ? WHERE email = ?");
    $update->bind_param("ss", $new_pass, $email);

    if ($update->execute()) {
        // อัปเดตสำเร็จ ลบ Token ทิ้ง
        $conn->query("DELETE FROM password_resets WHERE token = '$token'");
        $is_success = true; // เปลี่ยนสถานะเพื่อแสดงหน้าต่างสำเร็จ
    }
}
?>

<!DOCTYPE html>
<html lang="th">

<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>ตั้งรหัสผ่านใหม่ | Kin Rai</title>
    <link href="https://fonts.googleapis.com/css2?family=Kanit:wght@300;400;500&display=swap" rel="stylesheet">
    <style>
        /* CSS */
        body {
            font-family: 'Kanit', sans-serif;
            background-color: #F5E5CE;
            display: flex;
            justify-content: center;
            align-items: center;
            height: 100vh;
            margin: 0;
            color: #333;
        }

        .reset-card {
            background: #ffffff;
            padding: 40px 30px;
            border-radius: 16px;
            box-shadow: 0 10px 25px rgba(0, 0, 0, 0.05);
            text-align: center;
            width: 100%;
            max-width: 400px;
            margin: 20px;
        }

        .reset-card h2 {
            margin-top: 0;
            font-size: 24px;
            color: #DFA759;
        }

        .reset-card p {
            color: #666;
            margin-bottom: 25px;
            font-size: 15px;
        }

        .email-text {
            font-weight: 500;
            color: #333;
            word-break: break-all;
        }

        input[type="password"] {
            width: 100%;
            padding: 14px 15px;
            margin-bottom: 20px;
            border: 1px solid #ddd;
            border-radius: 8px;
            font-size: 16px;
            font-family: 'Kanit', sans-serif;
            box-sizing: border-box;
            transition: border-color 0.3s;
        }

        input[type="password"]:focus {
            outline: none;
            border-color: #DFA759;
            box-shadow: 0 0 5px rgba(223, 167, 89, 0.3);
        }

        button {
            width: 100%;
            padding: 14px;
            background-color: #DFA759;
            color: white;
            border: none;
            border-radius: 8px;
            font-size: 18px;
            font-weight: 500;
            font-family: 'Kanit', sans-serif;
            cursor: pointer;
            transition: background-color 0.3s, transform 0.1s;
        }

        button:hover {
            background-color: #c99347;
        }

        button:active {
            transform: scale(0.98);
        }

        .error-text {
            color: #e74c3c;
            font-size: 18px;
            font-weight: 500;
            margin-bottom: 10px;
        }

        .success-icon {
            font-size: 60px;
            color: #2ecc71;
            margin-bottom: 10px;
            display: block;
        }
    </style>
</head>

<body>

    <div class="reset-card">

        <?php if ($is_success): ?>
            <span class="success-icon">✔</span>
            <h2>เปลี่ยนรหัสผ่านสำเร็จ!</h2>
            <p>ระบบได้ทำการรีเซ็ตรหัสผ่านของคุณเรียบร้อยแล้ว<br>โปรดกลับไปเข้าสู่ระบบแอปพลิเคชันอีกครั้ง</p>
        <?php elseif ($is_valid): ?>
            <h2>สร้างรหัสผ่านใหม่</h2>
            <p>บัญชีผู้ใช้: <br><span class="email-text"><?php echo htmlspecialchars($email); ?></span></p>
            <form method="POST">
                <input type="password" name="new_password" placeholder="กรุณากรอกรหัสผ่านใหม่" required minlength="6">
                <button type="submit">ยืนยันการเปลี่ยนรหัสผ่าน</button>
            </form>

        <?php else: ?>
            <div class="error-text">❌ ลิงก์ไม่ถูกต้องหรือหมดอายุ</div>
            <p>ลิงก์สำหรับรีเซ็ตรหัสผ่านนี้หมดอายุแล้ว หรือถูกใช้งานไปแล้ว<br>กรุณากดทำรายการ "ลืมรหัสผ่าน" ใหม่จากในแอป</p>
        <?php endif; ?>

    </div>

</body>

</html>