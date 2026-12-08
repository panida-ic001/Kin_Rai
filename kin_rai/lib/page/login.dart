import 'package:flutter/material.dart';
import 'package:kin_rai/page/forget.dart';
import 'package:kin_rai/page/register.dart';
import 'package:kin_rai/services/api_service.dart';
import 'package:kin_rai/page/connect_fitbit.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kin_rai/models/menu_controller.dart';
import 'package:get/get.dart';

class Login extends StatefulWidget {
  _LoginState createState() => _LoginState();
}

class _LoginState extends State<Login> {
  TextEditingController email = TextEditingController();
  TextEditingController password = TextEditingController();
  bool _isLoading = false;
  bool _isObscured = true;

  Future<void> signIn() async {
    if (email.text.isEmpty || password.text.isEmpty) {
      _showSnackBar("กรุณากรอกข้อมูลให้ครบถ้วน");
      return;
    }

    setState(() => _isLoading = true);

    try {
      final result = await ApiService.login(
        email.text.trim(),
        password.text.trim(),
      );

      setState(() => _isLoading = false);

      if (result['status'] == 'success') {
        // บันทึก user_id จาก MySQL
        final prefs = await SharedPreferences.getInstance();
        print("API Response Name: ${result['userName']}");

        await prefs.setString('user_id', result['user_id'].toString());
        await prefs.setString('userName', result['userName']);

        final SelectedMenuController menuController = Get.put(
          SelectedMenuController(),
        );
        menuController.userId.value = result['user_id'].toString();
        menuController.userName.value = result['userName'] ?? 'ไม่ระบุชื่อ';

        _showSnackBar(
          "เข้าสู่ระบบสำเร็จ! ยินดีต้อนรับ ${result['user_email']}",
          backgroundColor: Colors.green,
        );

        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const ConnectFitbit()),
        );
      } else {
        _showSnackBar(result['message'] ?? "อีเมลหรือรหัสผ่านไม่ถูกต้อง");
      }
    } catch (e) {
      setState(() => _isLoading = false);
      print("Login Error: $e");
      _showSnackBar("เกิดข้อผิดพลาดที่ไม่คาดคิด");
    }
  }

  void _showSnackBar(String message, {Color backgroundColor = Colors.red}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(color: Colors.white)),
        backgroundColor: backgroundColor,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 245, 229, 206),
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 235, 204, 160),
        elevation: 0,
        title: Text(
          'เข้าสู่ระบบ',
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Text("อีเมล", style: TextStyle(fontSize: 20)),
            ),
            TextFormField(
              controller: email,
              decoration: InputDecoration(
                hintText: 'กรุณากรอกอีเมล',
                border: OutlineInputBorder(),
                filled: true,
                fillColor: Colors.white,
              ),
            ),
            SizedBox(height: 16),
            Align(
              alignment: Alignment.centerLeft,
              child: Text("รหัสผ่าน", style: TextStyle(fontSize: 20)),
            ),
            TextFormField(
              controller: password,
              obscureText: _isObscured, // ซ่อนรหัสผ่าน
              decoration: InputDecoration(
                hintText: 'กรุณากรอกรหัสผ่าน',
                border: OutlineInputBorder(),
                filled: true,
                fillColor: Colors.white,
                // ปุ่มช่องกรอก
                suffixIcon: IconButton(
                  icon: Icon(
                    _isObscured ? Icons.visibility_off : Icons.visibility,
                  ),
                  onPressed: () {
                    setState(() {
                      _isObscured = !_isObscured; // สลับสถานะเมื่อกดปุ่ม
                    });
                  },
                ),
              ),
            ),
            SizedBox(height: 3),
            Align(
              alignment: Alignment.centerLeft,
              child: InkWell(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => Forget()),
                ),
                child: Text(
                  "ลืมรหัสผ่าน??",
                  style: TextStyle(
                    color: Colors.blue,
                    decoration: TextDecoration.underline,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
            SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 20,
              ), // ระยะห่างซ้าย-ขวา
              child: ElevatedButton(
                onPressed: _isLoading
                    ? null
                    : () {
                        signIn();
                      },
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 50),
                  backgroundColor: const Color.fromARGB(255, 223, 167, 89),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text(
                  "เข้าสู่ระบบ",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            SizedBox(height: 180),
            Align(
              alignment: Alignment.center,
              child: InkWell(
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => Register()),
                ),
                child: Text(
                  "ลงทะเบียน สำหรับผู้ใช้ใหม่",
                  style: TextStyle(
                    color: Colors.black,
                    decoration: TextDecoration.underline,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
