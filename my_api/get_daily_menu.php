<?php
header('Content-Type: application/json; charset=utf-8');
date_default_timezone_set('Asia/Bangkok');
include 'db_config.php';

// รับค่าที่ Flutter ส่งมา
$user_id = $_POST['user_id'] ?? '';
$date = date('Y-m-d'); // วันที่ปัจจุบัน

if (empty($user_id)) {
    echo json_encode([]);
    exit;
}

// คิวรีดึงรายการอาหารจากตาราง food_history
$sql = "SELECT 
            m.*, 
            m.menu_id as id, 
            m.menu_name as name,    
            m.image_url as imageUrl,   
           
            f.history_id as record_id 
        FROM food_history f 
        JOIN menus m ON f.menu_id = m.menu_id 
        WHERE f.user_id = ? AND DATE(f.created_at) = ?
        ORDER BY f.created_at DESC";

if ($stmt = $conn->prepare($sql)) {
    $stmt->bind_param("is", $user_id, $date);
    $stmt->execute();
    $result = $stmt->get_result();

    $menus = [];
    $baseUrl = "http://10.0.2.2/my_api/uploads/menus/";

    while ($row = $result->fetch_assoc()) {
        $url = $row['imageUrl'];

        // เช็คว่ามีรูป และไม่ใช่ URL เต็มอยู่แล้ว
        if (!empty($url) && strpos($url, 'http') === false) {
            // เอา Base URL มาต่อกับชื่อไฟล์ในฐานข้อมูล
            $row['imageUrl'] = $baseUrl . $url;
        }

        $menus[] = $row;
    }


    // ส่งข้อมูลออกเป็น JSON Array
    echo json_encode($menus);
    $stmt->close();
} else {
    // กรณีมี Error ให้ส่ง List ว่าง
    echo json_encode(["error" => "SQL Error: " . $conn->error]);
}

$conn->close();
