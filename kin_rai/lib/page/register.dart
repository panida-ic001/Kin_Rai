import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:kin_rai/page/register_form.dart';
import 'package:kin_rai/services/api_service.dart';

class Register extends StatefulWidget {
  const Register({super.key});

  @override
  State<Register> createState() => _RegisterState();
}

class _RegisterState extends State<Register> {
  // Controller สำหรับช่องยืนยันรหัสผ่าน
  TextEditingController email = TextEditingController();
  TextEditingController password = TextEditingController();
  TextEditingController confirmPassword = TextEditingController(); // <- ตัวนี้

  bool _isLoading = false;
  bool _isObscured = true;
  bool _isConfirmObscured = true; // ปิด/เปิดรหัสผ่าน

  bool _isValidEmail(String email) {
    return RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email);
  }

  void _showSnackBar(String message, Color bgColor) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: const TextStyle(color: Colors.white, fontSize: 14),
        ),
        backgroundColor: bgColor,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(10),
      ),
    );
  }

  Future<void> signup() async {
    // ปิดคีย์บอร์ดทันทีที่กดปุ่ม เพื่อไม่ให้บังแจ้งเตือน
    FocusScope.of(context).unfocus();

    // เช็คข้อมูลว่าง
    if (email.text.trim().isEmpty ||
        password.text.trim().isEmpty ||
        confirmPassword.text.trim().isEmpty) {
      _showSnackBar("กรุณากรอกข้อมูลให้ครบทุกช่อง", Colors.red);
      return;
    }

    // เช็ครูปแบบอีเมล
    if (!_isValidEmail(email.text.trim())) {
      _showSnackBar(
        "กรุณากรอกอีเมลที่มีเครื่องหมาย @ และโดเมนที่ถูกต้อง",
        Colors.red,
      );
      return;
    }

    // เช็คความยาวรหัสผ่าน
    if (password.text.trim().length < 6) {
      _showSnackBar("แจ้งเตือน: รหัสผ่านต้องมีอย่างน้อย 6 ตัว", Colors.red);
      return;
    }

    // เช็คว่ารหัสผ่านและยืนยันรหัสผ่านตรงกันหรือไม่
    if (password.text.trim() != confirmPassword.text.trim()) {
      _showSnackBar("แจ้งเตือน: รหัสผ่านทั้งสองช่องไม่ตรงกัน", Colors.red);
      return;
    }

    setState(() => _isLoading = true);

    try {
      //ส่งข้อมูลไปที่ PHP
      final result = await ApiService.register(
        email.text.trim(),
        password.text.trim(),
      );

      setState(() => _isLoading = false);

      if (result['status'] == 'success') {
        _showSnackBar("ลงทะเบียนเรียบร้อยแล้ว", Colors.green);

        // หลังจากสมัครสำเร็จ 2 วินาที ให้ไปหน้าถัดไป
        Future.delayed(const Duration(seconds: 2), () {
          Get.to(() => RegisterForm(email: email.text.trim()));
        });
      } else {
        _showSnackBar(result['message'] ?? "ไม่สามารถลงทะเบียนได้", Colors.red);
      }
    } catch (e) {
      setState(() => _isLoading = false);
      _showSnackBar("Error: ไม่สามารถติดต่อเซิร์ฟเวอร์ได้", Colors.red);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 245, 229, 206),
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 235, 204, 160),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.black),
          onPressed: () => Get.back(),
        ),
        title: const Text("ลงทะเบียน"),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            const Align(
              alignment: Alignment.centerLeft,
              child: Text("อีเมล", style: TextStyle(fontSize: 20)),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: email,
              decoration: const InputDecoration(
                hintText: 'กรุณากรอกอีเมล',
                border: OutlineInputBorder(),
                filled: true,
                fillColor: Colors.white,
              ),
            ),
            const SizedBox(height: 16),

            // --- รหัสผ่าน ---
            const Align(
              alignment: Alignment.centerLeft,
              child: Text("รหัสผ่าน", style: TextStyle(fontSize: 20)),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: password,
              obscureText: _isObscured, // ซ่อนรหัสผ่าน
              decoration: InputDecoration(
                hintText: 'กรุณากรอกรหัสผ่าน',
                border: const OutlineInputBorder(),
                filled: true,
                fillColor: Colors.white,
                suffixIcon: IconButton(
                  icon: Icon(
                    _isObscured ? Icons.visibility_off : Icons.visibility,
                  ),
                  onPressed: () {
                    setState(() {
                      _isObscured = !_isObscured;
                    });
                  },
                ),
              ),
            ),
            const SizedBox(height: 16),

            // ช่องยืนยันรหัสผ่าน
            const Align(
              alignment: Alignment.centerLeft,
              child: Text("ยืนยันรหัสผ่าน", style: TextStyle(fontSize: 20)),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: confirmPassword,
              obscureText: _isConfirmObscured, // ซ่อนรหัสผ่านช่องยืนยัน
              decoration: InputDecoration(
                hintText: 'กรุณากรอกรหัสผ่านอีกครั้ง',
                border: const OutlineInputBorder(),
                filled: true,
                fillColor: Colors.white,
                suffixIcon: IconButton(
                  icon: Icon(
                    _isConfirmObscured
                        ? Icons.visibility_off
                        : Icons.visibility,
                  ),
                  onPressed: () {
                    setState(() {
                      _isConfirmObscured = !_isConfirmObscured;
                    });
                  },
                ),
              ),
            ),

            const SizedBox(height: 30),

            // --- ปุ่ม Sign Up ---
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isLoading ? null : () => signup(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color.fromARGB(255, 223, 167, 89),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: _isLoading
                    ? const SizedBox(
                        height: 24,
                        width: 24,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 3,
                        ),
                      )
                    : const Text(
                        "ลงทะเบียน",
                        style: TextStyle(
                          fontSize: 18,
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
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
