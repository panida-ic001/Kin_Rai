import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:kin_rai/models/menu_model.dart';

class ApiService {
  static const String baseUrl = "http://10.0.2.2/my_api";

  // API ลงทะเบียน
  static Future<Map<String, dynamic>> register(
    String email,
    String password,
  ) async {
    if (!email.contains('@')) {
      return {"status": "error", "message": "รูปแบบอีเมลจากต้นทางไม่ถูกต้อง"};
    }
    try {
      final response = await http.post(
        Uri.parse(
          "$baseUrl/register.php",
        ), // มั่นใจว่าตั้งชื่อไฟล์ตรงกันใน htdocs
        body: {"email": email, "password": password},
      );

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        return {
          "status": "error",
          "message": "Server Error: ${response.statusCode}",
        };
      }
    } catch (e) {
      return {"status": "error", "message": "เชื่อมต่อเซิร์ฟเวอร์ไม่ได้: $e"};
    }
  }

  // API เข้าสู่ระบบ
  static Future<Map<String, dynamic>> login(
    String email,
    String password,
  ) async {
    try {
      final response = await http.post(
        Uri.parse("$baseUrl/login.php"),
        body: {"email": email, "password": password},
      );
      print("Response body: ${response.body}");

      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        return {
          "status": "error",
          "message": "Server Error: ${response.statusCode}",
        };
      }
    } catch (e) {
      return {"status": "error", "message": "การเชื่อมต่อล้มเหลว: $e"};
    }
  }

  // API ลืมรหัส
  static Future<Map<String, dynamic>> forgetPassword(String email) async {
    try {
      final response = await http.post(
        Uri.parse("$baseUrl/forget_password.php"),
        body: {"email": email},
      );
      print(">>> HTTP Response Body: ${response.body}");
      if (response.statusCode == 200) {
        return json.decode(response.body);
      } else {
        return {"status": "error", "message": "เชื่อมต่อเซิร์ฟเวอร์ไม่ได้"};
      }
    } catch (e) {
      print(">>> API Error: $e");
      return {"status": "error", "message": "เชื่อมต่อไม่สำเร็จ"};
    }
  }

  // API
  static Future<Map<String, dynamic>> updateProfile({
    required String email,
    required String name,
    required String gender,
    required int age,
    required int height,
    required int weight,
    required String activity,
  }) async {
    try {
      final response = await http.post(
        Uri.parse("$baseUrl/update_profile.php"),
        body: {
          "email": email,
          "name": name,
          "gender": gender,
          "age": age.toString(),
          "height": height.toString(),
          "weight": weight.toString(),
          "activity": activity,
        },
      );
      return json.decode(response.body);
    } catch (e) {
      return {"status": "error", "message": "เชื่อมต่อเซิร์ฟเวอร์ไม่ได้: $e"};
    }
  }

  // บันทึกข้อมูลค่าเลือดลง MySQL
  static Future<Map<String, dynamic>> saveHealthData({
    required String userId,
    required String bloodGlucose,
    required String hba1c,
    required String sys,
    required String dias,
    required String hdl,
    required String ldl,
    required String triglycer,
    required String egfr,
  }) async {
    try {
      final response = await http.post(
        Uri.parse("$baseUrl/save_health.php"),
        body: {
          "user_id": userId,
          "blood_glucose": bloodGlucose,
          "hba1c": hba1c,
          "sys": sys,
          "dias": dias,
          "hdl": hdl,
          "ldl": ldl,
          "triglycer": triglycer,
          "egfr": egfr,
        },
      );

      if (response.statusCode == 200) {
        print(userId);
        print("Response Body: ${response.body}");
        return json.decode(response.body);
      } else {
        return {
          "status": "error",
          "message": "Server Error: ${response.statusCode}",
        };
      }
    } catch (e) {
      return {"status": "error", "message": "Connection Error: $e"};
    }
  }

  // ข้อมูลค่าเลือดต่างๆมาแสดง
  static Future<Map<String, dynamic>?> getLatestHealth(String userId) async {
    try {
      var url = Uri.parse('$baseUrl/get_latest_health.php');
      var response = await http.post(
        url,
        body: {'user_id': userId}, // ส่ง user_id ไปใน body แทน query param
      );

      print("Raw Response: ${response.body}");

      if (response.statusCode == 200) {
        var data = json.decode(response.body);
        if (data['status'] == 'success') {
          return Map<String, dynamic>.from(
            data['data'],
          ); // ส่งข้อมูลสุขภาพกลับไป
        }
      }
      return null;
    } catch (e) {
      print("Error fetching health data: $e");
      return null;
    }
  }

  // เพิ่ม - ลบเมนูที่รับประทาน
  static Future<Map<String, dynamic>> manageDailyMenu(
    String userId,
    int menuId,
    String action,
  ) async {
    try {
      final response = await http.post(
        Uri.parse("$baseUrl/manage_daily_menu.php"),
        body: {
          "action": action,
          "user_id": userId,
          "menu_id": menuId.toString(),
        },
      );

      if (response.statusCode == 200) {
        return jsonDecode(response.body); // คืนค่าทั้งหมดที่มี warnings กลับไป
      } else {
        return {"status": "error"};
      }
    } catch (e) {
      print("manageDailyMenu Error: $e");
      return {"status": "error"};
    }
  }

  // เพิ่มเมนูใหม่
  static Future<Map<String, dynamic>> saveNewMenu({
    required String nameMenu,
    required int calories,
    required double protein,
    required double carbs,
    required double fat,
    required double fibre,
    required double sugar,
    required double sodium,
    required double calcium,
    required double phos,
    required double magne,
    required double potas,
    required double iron,
    required double omega3,
    required double cholesterol,
    required String userId,
  }) async {
    try {
      final response = await http.post(
        Uri.parse("$baseUrl/save_new_menu.php"),
        body: {
          "nameMenu": nameMenu,
          "calories": calories.toString(),
          "protein": protein.toString(),
          "carbs": carbs.toString(),
          "fat": fat.toString(),
          "fibre": fibre.toString(),
          "sugar": sugar.toString(),
          "sodium": sodium.toString(),
          "calcium": calcium.toString(),
          "phos": phos.toString(),
          "magne": magne.toString(),
          "potas": potas.toString(),
          "iron": iron.toString(),
          "omega3": omega3.toString(),
          "cholesterol": cholesterol.toString(),
          "user_id": userId,
        },
      );
      print(userId);
      print("Check Server Response: ${response.body}");
      return json.decode(response.body);
    } catch (e) {
      return {"status": "error", "message": "เชื่อมต่อเซิร์ฟเวอร์ไม่ได้: $e"};
    }
  }

  // แสดงเมนูทั้งหมด
  static Future<List<MenuModel>> getAllMenus() async {
    // กำหนด URL สำหรับดึงข้อมูล
    final url = Uri.parse('$baseUrl/get_menus.php');

    try {
      final response = await http.get(url);

      if (response.statusCode == 200) {
        // แปลงข้อความ JSON ที่รับมาให้อยู่ในรูปแบบ List ของ Dart
        List<dynamic> jsonResponse = jsonDecode(response.body);

        // นำข้อมูลแต่ละตัวมาใส่ใน MenuModel แล้วแปลงกลับเป็น List<MenuModel>
        List<MenuModel> menus = jsonResponse
            .map((item) => MenuModel.fromJson(item))
            .toList();

        return menus;
      } else {
        print('เกิดข้อผิดพลาดในการดึงข้อมูล: รหัส ${response.statusCode}');
        return [];
      }
    } catch (e) {
      print('ไม่สามารถเชื่อมต่อเซิร์ฟเวอร์ได้: $e');
      return [];
    }
  }

  // รับเมนูที่ผ่านการคัดกรองมาแนะนำ
  static Future<Map<String, dynamic>?> getRecommendedMenu({
    required String userId,
    String? heartRate,
    String? sleep,
    String? spo2,
    String? hrv,
    String? burnedCals,
    String? isSleepAlert,
    String? isHrvAlert,
  }) async {
    try {
      var url = Uri.parse('$baseUrl/recommend_menu.php');
      var response = await http.post(
        url,
        body: {
          'user_id': userId,
          'heart_rate': heartRate ?? '0',
          'sleep': sleep ?? '0',
          'spo2': spo2 ?? '0',
          'hrv': hrv ?? '0',
          'burned_cals': burnedCals ?? '0',
          'is_sleep_alert': isSleepAlert ?? '0',
          'is_hrv_alert': isHrvAlert ?? '0',
        },
      );

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        if (jsonResponse['status'] == 'success') {
          return jsonResponse; // ส่งกลับไปทั้งก้อน (มี health_summary และ data)
        }
      }
      return null;
    } catch (e) {
      print("Error fetching recommended menu: $e");
      return null;
    }
  }

  // สรุปโภชนาการรายวัน
  static Future<Map<String, dynamic>?> getDailyNutrition(String userId) async {
    try {
      // วันที่ "2026-03-15"
      String todayDate = DateTime.now().toIso8601String().split('T')[0];

      final response = await http.post(
        Uri.parse("$baseUrl/get_daily_summary.php"),
        body: {"user_id": userId, "date": todayDate},
      );

      if (response.statusCode == 200) {
        final jsonResponse = json.decode(response.body);
        if (jsonResponse['status'] == 'success') {
          return jsonResponse['data'];
        }
      }
      return null;
    } catch (e) {
      print("Error getting daily summary: $e");
      return null;
    }
  }

  // รายการอาหารที่กินไปแล้ววันนี้
  static Future<List<MenuModel>> getTodayMenus(String userId) async {
    try {
      final response = await http.post(
        Uri.parse("$baseUrl/get_daily_menu.php"),
        body: {"user_id": userId},
      );

      if (response.statusCode == 200) {
        // ตรวจสอบว่า Response เป็น List หรือไม่
        List<dynamic> data = json.decode(response.body);

        // แปลงข้อมูลจาก List เป็น List<MenuModel>
        return data.map((item) => MenuModel.fromJson(item)).toList();
      } else {
        throw Exception('Server Error: ${response.statusCode}');
      }
    } catch (e) {
      print("Error in getTodayMenus: $e");
      return []; // คืนค่าลิสต์ว่างถ้ามีปัญหา
    }
  }

  static Future<Map<String, dynamic>?> getWeeklyNutrition(String userId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/get_weekly_nutrition.php?user_id=$userId'),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 'success') {
          return {
            'avg_cal': data['avg_cal'],
            'over_days': data['over_days'],
            // แปลง dynamic list จาก JSON เป็น List<double> พร้อมวาดกราฟ
            'daily_cals': List<double>.from(
              data['daily_cals'].map((x) => x.toDouble()),
            ),
          };
        }
      }
      return null;
    } catch (e) {
      print("Error getWeeklyNutrition: $e");
      return null;
    }
  }

  // เพิ่มฟังก์ชันดึงข้อมูลผู้ใช้
  static Future<Map<String, dynamic>?> getUserProfile(String userId) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/get_profile.php?user_id=$userId'),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['status'] == 'success') {
          return data['data']; // ส่งก้อนข้อมูลผู้ใช้กลับไป
        }
      }
      return null;
    } catch (e) {
      print("API Error (getUserProfile): $e");
      return null;
    }
  }

  // ฟังก์ชันอัปเดตข้อมูลผู้ใช้
  static Future<bool> updateUserProfile({
    required String userId,
    required String name,
    required String gender,
    required String age,
    required String height,
    required String weight,
    required String activity,
  }) async {
    try {
      final response = await http.get(
        Uri.parse(
          '$baseUrl/update_profile.php?user_id=$userId&name=$name&gender=$gender&age=$age&height=$height&weight=$weight&activity=$activity',
        ),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['status'] == 'success';
      }
      return false;
    } catch (e) {
      print("API Error (updateUserProfile): $e");
      return false;
    }
  }

  // เปลี่ยนรหัสผ่าน หน้าตั้งค่าเปลี่ยนรหัส
  static Future<Map<String, dynamic>> changePassword({
    required String userId,
    required String oldPassword,
    required String newPassword,
  }) async {
    try {
      final response = await http.post(
        Uri.parse("$baseUrl/change_password.php"),
        body: {
          "user_id": userId,
          "old_password": oldPassword,
          "new_password": newPassword,
        },
      );
      return json.decode(response.body);
    } catch (e) {
      return {"status": "error", "message": "เชื่อมต่อเซิร์ฟเวอร์ไม่ได้: $e"};
    }
  }
}
