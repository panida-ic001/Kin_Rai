<?php
header('Content-Type: application/json; charset=utf-8');
include 'db_config.php';

if ($_SERVER["REQUEST_METHOD"] == "POST") {
    // รับค่าที่ส่งมาจากทั้ง edit & regis
    $email        = $_POST['email'] ?? '';
    $user_id_post = $_POST['user_id'] ?? ''; // รับจากหน้า edit_profile

    $name         = $_POST['name'] ?? '';
    $gender       = $_POST['gender'] ?? '';
    $age          = intval($_POST['age'] ?? 0);
    $height       = floatval($_POST['height'] ?? 0);
    $weight       = floatval($_POST['weight'] ?? 0);
    $activity_val = floatval($_POST['activity'] ?? 1.2);

    // ประกาศไว้รอ
    $user_id = 0;

    if (!empty($user_id_post)) {
        // 1: ส่ง user_id มา (หน้า EditProfilePage)
        $user_id = intval($user_id_post);
    } else if (!empty($email)) {
        // 2: ส่งแค่ email มา (หน้า RegisterForm) ทำการหา user_id ในฐานข้อมูล
        $stmt = $conn->prepare("SELECT user_id FROM users WHERE email = ?");
        $stmt->bind_param("s", $email);
        $stmt->execute();
        $res = $stmt->get_result();
        $user = $res->fetch_assoc();

        if (!$user) {
            echo json_encode(["status" => "error", "message" => "ไม่พบอีเมลนี้ในระบบ"]);
            exit;
        }
        $user_id = intval($user['user_id']);
        $stmt->close();
    } else {
        // ไม่ส่งอะไรมาเลย
        echo json_encode(["status" => "error", "message" => "ไม่พบข้อมูลอ้างอิง (ไม่มี email หรือ user_id)"]);
        exit;
    }

    // อัปเดตข้อมูลในตาราง users
    $stmt2 = $conn->prepare("UPDATE users SET name=?, gender=?, age=?, height=?, weight=?, activity=? WHERE user_id=?");
    $stmt2->bind_param("ssidddi", $name, $gender, $age, $height, $weight, $activity_val, $user_id);

    if (!$stmt2->execute()) {
        echo json_encode(["status" => "error", "message" => "อัปเดตข้อมูลผู้ใช้ล้มเหลว: " . $stmt2->error]);
        exit;
    }
    $stmt2->close();

    // คำนวณค่าสุขภาพ
    $heightMeters = $height / 100;

    // คำนวณ BMI
    $bmi = ($heightMeters > 0) ? $weight / ($heightMeters * $heightMeters) : 0;

    // คำนวณ BMR 
    if ($gender == 'ชาย') {
        $bmr = (10 * $weight) + (6.25 * $height) - (5 * $age) + 5;
    } else {
        $bmr = (10 * $weight) + (6.25 * $height) - (5 * $age) - 161;
    }

    // คำนวน TDEE
    $tdee = $bmr * $activity_val;

    // คำนวนเป้าหมายแคลอรี่รายวัน
    $target_cal = $tdee;
    if ($bmi > 23) {
        $target_cal = $tdee - 500; // ลดน้ำหนัก
    } else if ($bmi > 0 && $bmi < 18.5) {
        $target_cal = $tdee + 300; // เพิ่มน้ำหนัก
    }

    // คำนวนเป้าหมายสารอาหาร
    $target_protein = $weight * 1.2;
    $target_fat = ($target_cal * 0.25) / 9;
    $target_carb = ($target_cal - ($target_protein * 4) - ($target_fat * 9)) / 4;

    // ปัดเศษ
    $bmi = round($bmi, 2);
    $bmr = round($bmr, 2);
    $tdee = round($tdee, 2);
    $target_cal = round($target_cal);
    $target_protein = round($target_protein);
    $target_carb = round($target_carb);
    $target_fat = round($target_fat);

    // บันทึกลงตาราง user_health_profile
    $check_stmt = $conn->prepare("SELECT user_id FROM user_health_profile WHERE user_id = ?");
    $check_stmt->bind_param("i", $user_id);
    $check_stmt->execute();
    $check_res = $check_stmt->get_result();
    $check_stmt->close();

    if ($check_res->num_rows > 0) {
        // กรณีมีข้อมูลแล้ว -> ให้ทำการอัปเดต (UPDATE)
        $sql_health = "UPDATE user_health_profile 
                       SET bmi=?, bmr=?, tdee=?, target_cal=?, target_protein=?, target_carb=?, target_fat=? 
                       WHERE user_id=?";
        $stmt3 = $conn->prepare($sql_health);
        $stmt3->bind_param(
            "dddddddi",
            $bmi,
            $bmr,
            $tdee,
            $target_cal,
            $target_protein,
            $target_carb,
            $target_fat,
            $user_id
        );
    } else {
        // กรณีไม่มีข้อมูล -> ให้สร้างใหม่ (INSERT)
        $sql_health = "INSERT INTO user_health_profile 
                       (user_id, bmi, bmr, tdee, target_cal, target_protein, target_carb, target_fat) 
                       VALUES (?, ?, ?, ?, ?, ?, ?, ?)";
        $stmt3 = $conn->prepare($sql_health);
        // ชนิดตัวแปร: i 1 ตัว (user_id) และ d 7 ตัว (ทศนิยม)
        $stmt3->bind_param(
            "iddddddd",
            $user_id,
            $bmi,
            $bmr,
            $tdee,
            $target_cal,
            $target_protein,
            $target_carb,
            $target_fat
        );
    }


    if ($stmt3->execute()) {
        echo json_encode([
            "status" => "success",
            "message" => "บันทึกข้อมูลสำเร็จ",
            "data" => [
                "bmi" => $bmi,
                "tdee" => $tdee,
                "target_cal" => $target_cal
            ]
        ]);
    } else {
        echo json_encode(["status" => "error", "message" => "บันทึกข้อมูลสุขภาพล้มเหลว: " . $stmt3->error]);
    }
    $stmt3->close();
    $conn->close();
}
