<?php
header('Content-Type: application/json; charset=utf-8');
include 'db_config.php';

if (isset($_GET['user_id']) && !empty($_GET['user_id'])) {
    $user_id = $_GET['user_id'];

    // เขียนคำสั่ง SQL ค้นหาข้อมูลผู้ใช้ 
    $query = "SELECT name, gender, age, height, weight, activity FROM users WHERE user_id = ?";
    $stmt = $conn->prepare($query);
    if ($stmt) {
        $stmt->bind_param("s", $user_id);
        $stmt->execute();

        // ดึงผลลัพธ์แบบ mysqli
        $result = $stmt->get_result();
        $row = $result->fetch_assoc();

        if ($row) {
            echo json_encode(array(
                "status" => "success",
                "data" => array(
                    "name" => $row['name'],
                    "gender" => $row['gender'],
                    "age" => $row['age'],
                    "height" => $row['height'],
                    "weight" => $row['weight'],
                    "exercise_frequency" => $row['activity']
                )
            ));
        } else {
            echo json_encode(array("status" => "error", "message" => "User not found"));
        }
        $stmt->close();
    } else {
        // แจ้งเตือนถ้าคำสั่ง SQL ผิดพลาด
        echo json_encode(array("status" => "error", "message" => "Query prepare failed: " . $conn->error));
    }
} else {
    echo json_encode(array("status" => "error", "message" => "Missing user_id parameter"));
}
