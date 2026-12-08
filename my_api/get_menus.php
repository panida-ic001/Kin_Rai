<?php
include 'db_config.php';

$sql = "SELECT * FROM menus";
$result = $conn->query($sql);

$menus = array();

$base_url = "http://10.0.2.2/my_api/uploads/menus/";

if ($result->num_rows > 0) {
    while ($row = $result->fetch_assoc()) {
        // จัดการ url ของรูปภาพ
        $raw_url = $row['image_url'];

        // เช็คว่ามีรูป และไม่ใช่ URL เต็ม ให้เอา Base URL มาต่อ
        if (!empty($raw_url) && strpos($raw_url, 'http') === false) {
            $direct_url = $base_url . $raw_url;
        } else {
            $direct_url = $raw_url;
        }

        $menus[] = array(
            "id" => $row['menu_id'],
            "name" => $row['menu_name'],
            "calories" => $row['calories'],
            "protein" => $row['protein'],
            "fat" => $row['fat'],
            "carbs" => $row['carbs'],
            "sugar" => $row['sugar'],
            "fibre" => $row['fibre'],
            "sodium" => $row['sodium'],
            "calcium" => $row['calcium'],
            "phos" => $row['phosphorus'],
            "magnesium" => $row['magnesium'],
            "potassium" => $row['potassium'],
            "iron" => $row['iron'],
            "omega3" => $row['omega3'],
            "imageUrl" => $direct_url,
            "status" => $row['status'],
            "created_by" => $row['created_by']
        );
    }
}

echo json_encode($menus);
$conn->close();
