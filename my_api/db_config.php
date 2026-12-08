<?php
header("Access-Control-Allow-Origin: *"); // อนุญาตให้ App เข้าถึงได้
header("Content-Type: application/json; charset=UTF-8");

$host = "localhost";
$user = "root";
$pass = "";
$db   = "kinrai_db";

$conn = new mysqli($host, $user, $pass, $db);

if ($conn->connect_error) {
    echo json_encode(["status" => "error", "message" => "Connection failed"]);
    exit();
}
// ตั้งค่าภาษาไทย
$conn->set_charset("utf8mb4");
