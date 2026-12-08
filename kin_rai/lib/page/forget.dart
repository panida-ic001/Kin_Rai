import 'package:flutter/material.dart';
import 'package:kin_rai/services/api_service.dart';
import 'package:get/get.dart';

class Forget extends StatefulWidget {
  const Forget({super.key});

  @override
  State<Forget> createState() => _ForgetState();
}

class _ForgetState extends State<Forget> {
  TextEditingController email = TextEditingController();
  bool _isLoading = false;

  bool isValidEmail(String email) {
    return RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email);
  }

  reset() async {
    String emailText = email.text.trim();
    print(">>> กดปุ่มแล้ว, Email: $emailText"); // เช็คว่าเข้ามาไหม

    if (emailText.isEmpty) {
      Get.snackbar("แจ้งเตือน", "กรุณากรอกอีเมล");
      return;
    }
    if (!isValidEmail(emailText)) {
      Get.snackbar("ผิดพลาด", "รูปแบบอีเมลไม่ถูกต้อง");
      return;
    }

    print(">>> ผ่าน Validation, กำลังจะตั้ง isLoading = true");
    setState(() {
      _isLoading = true;
    });

    try {
      print(">>> กำลังเรียก API...");
      final result = await ApiService.forgetPassword(emailText);
      print(">>> ผลลัพธ์จาก API: $result");

      setState(() {
        _isLoading = false;
      });

      if (result['status'] == 'success') {
        Get.defaultDialog(
          title: "สำเร็จ",
          middleText:
              "ระบบได้ตรวจสอบอีเมลของคุณแล้ว โปรดตรวจสอบอีเมลของคุณเพื่อรีเซ็ตรหัสผ่าน",
          textConfirm: "ตกลง",
          confirmTextColor: Colors.white,
          buttonColor: const Color.fromARGB(255, 223, 167, 89),
          onConfirm: () {
            Get.close(2);
          },
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result['message'] ?? "ไม่พบอีเมลนี้ในระบบ",
              style: const TextStyle(color: Colors.white, fontSize: 16),
            ),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      print(">>> เกิด Error ใน Try/Catch: $e");
      setState(() {
        _isLoading = false;
      });
      Get.snackbar("Error", "ไม่สามารถติดต่อเซิร์ฟเวอร์ได้");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 245, 229, 206),
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 235, 204, 160),
        title: Text("ลืมรหัสผ่าน"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Text("อีเมลที่ลงทะเบียน", style: TextStyle(fontSize: 20)),
            ),
            TextFormField(
              controller: email,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                hintText: 'กรุณากรอกอีเมล',
                border: OutlineInputBorder(),
                filled: true,
                fillColor: Colors.white,
              ),
            ),
            SizedBox(height: 30),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isLoading ? null : () => reset(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color.fromARGB(255, 223, 167, 89),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: _isLoading
                    ? const CircularProgressIndicator(
                        color: Colors.white,
                      ) // แสดงวงกลมหมุนตอนโหลด
                    : const Text(
                        "ส่งลิงก์เพื่อรีเซ็ตรหัสผ่าน",
                        style: TextStyle(fontSize: 18, color: Colors.white),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
