import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kin_rai/services/smartwatch_health_service.dart';
import 'package:get/get.dart';
import 'package:kin_rai/db/database_helper.dart';
import 'package:kin_rai/main.dart';
import 'package:kin_rai/services/api_service.dart';
import 'package:kin_rai/models/menu_controller.dart';
import 'package:kin_rai/page/add_health.dart';

class ConnectFitbit extends StatefulWidget {
  const ConnectFitbit({super.key});

  @override
  State<ConnectFitbit> createState() => _ConnectFitbitState();
}

late final String codeVerifier;
late final String codeChallenge;

class _ConnectFitbitState extends State<ConnectFitbit> {
  final HealthService _healthService = HealthService();
  bool _isLoading = false;

  Future<void> _handleFitbitLogin() async {
    _healthService.check();
    if (_isLoading) return;

    if (mounted) {
      setState(() => _isLoading = true);
    }

    try {
      // Authenticate กับ Fitbit
      await _healthService.authenticate();

      // คำนวณวันที่ของ "เมื่อวาน"
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      final fetchDateStr =
          "${yesterday.year}-${yesterday.month.toString().padLeft(2, '0')}-${yesterday.day.toString().padLeft(2, '0')}";

      // คำนวณวันที่ของ "วันนี้" (เช็คและบันทึกลงฐานข้อมูล)
      final today = DateTime.now();
      final saveDateStr =
          "${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}";

      print("ดึงข้อมูลของ: $fetchDateStr, แต่จะบันทึกเป็นของ: $saveDateStr");

      // ตรวจสอบใน DB ว่ามีข้อมูลของ "เมื่อวาน" หรือยัง
      bool alreadyHasData = await DatabaseHelper.instance.hasDataForDate(
        saveDateStr,
      );

      if (!alreadyHasData) {
        // เอาวันที่เมื่อวานไปดึง API
        final savedData = await _healthService.saveHealthData(fetchDateStr);
        if (savedData != null) {
          print("✅ บันทึกข้อมูลใหม่ของวันที่ $saveDateStr เรียบร้อย");
        } else {
          print("❌ บันทึกข้อมูลล้มเหลว");
        }
      } else {
        // ถ้ามีแล้ว ให้ข้ามการบันทึก
        print("⏭️ ข้อมูลวันที่ $saveDateStr มีอยู่แล้ว ข้ามการบันทึกซ้ำ");
      }

      Get.snackbar(
        '✅ เชื่อมต่อ Fitbit สำเร็จ!',
        'ข้อมูลของวันที่ $saveDateStr ถูกตรวจสอบแล้ว',
        snackPosition: SnackPosition.TOP,
        backgroundColor: Colors.green,
        colorText: Colors.white,
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 2), // ให้แสดง 2 วินาที
      );

      print("✅ เชื่อมต่อ Fitbit สำเร็จ กำลังโหลดข้อมูลเตรียมส่งไปหน้า Home..");

      await Future.delayed(const Duration(seconds: 2));

      if (mounted) {
        Get.offAll(() => const AddHealth());
      }
    } catch (e) {
      String errorMessage = (e is PlatformException && e.code == 'CANCELED')
          ? 'ผู้ใช้ยกเลิกการเชื่อมต่อ'
          : e.toString();
      _showErrorSnackbar('❌ การเชื่อมต่อล้มเหลว', errorMessage);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _showSuccessSnackbar(String title, String message) {
    if (Get.context != null) {
      Get.snackbar(
        title,
        message,
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green,
        colorText: Colors.white,
      );
    }
  }

  void _showErrorSnackbar(String title, String message) {
    if (Get.context != null) {
      Get.snackbar(
        title,
        message,
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.redAccent,
        colorText: Colors.white,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 245, 229, 206),
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 235, 204, 160),
        title: const Text('เชื่อมต่ออุปกรณ์สุขภาพ'),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(30.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              // หัวข้อหลัก
              const Text(
                'เชื่อมต่อ Fitbit',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              // คำอธิบาย
              const Text(
                'เพื่อดึงข้อมูลสุขภาพอัตโนมัติ (อัตราการเต้นของหัวใจ, การนอน, SpO2) โปรดเชื่อมต่อกับบัญชี Fitbit ของคุณ',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: Colors.grey),
              ),
              const SizedBox(height: 40),

              // ปุ่มเชื่อมต่อ
              ElevatedButton.icon(
                onPressed: _isLoading
                    ? null
                    : _handleFitbitLogin, // ปิดการใช้งานปุ่มขณะโหลด
                icon: _isLoading
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.fitness_center),
                label: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 15,
                  ),
                  child: Text(
                    _isLoading ? 'กำลังเชื่อมต่อ...' : 'เชื่อมต่อกับ Fitbit',
                    style: const TextStyle(fontSize: 18),
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 50),
                  backgroundColor: const Color.fromARGB(255, 223, 167, 89),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
