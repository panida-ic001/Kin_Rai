import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:kin_rai/models/menu_controller.dart';
import 'package:kin_rai/services/api_service.dart';
import 'package:kin_rai/page/edit_profile_page.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final SelectedMenuController menuController =
      Get.find<SelectedMenuController>();

  Map<String, dynamic>? userData;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
  }

  Future<void> _loadUserProfile() async {
    try {
      // ดึง userId
      String userId = menuController.userId.value;
      if (userId.isEmpty) {
        await menuController.loadUserId();
        userId = menuController.userId.value;
      }

      if (userId.isNotEmpty) {
        // เรียก API เพื่อดึงข้อมูลผู้ใช้
        final data = await ApiService.getUserProfile(userId);

        if (mounted) {
          setState(() {
            userData = data;
            isLoading = false;
          });
        }
      } else {
        if (mounted) setState(() => isLoading = false);
      }
    } catch (e) {
      print("Error loading profile: $e");
      if (mounted) setState(() => isLoading = false);
    }
  }

  // ฟังก์ชันสำหรับแปลงค่าตัวเลข activity กลับเป็นข้อความภาษาไทย
  String _getActivityText(dynamic activityValue) {
    if (activityValue == null) return '-';

    // แปลงค่าที่รับมาให้เป็น double
    double value = double.tryParse(activityValue.toString()) ?? 0.0;

    // เช็คค่าแล้วคืนข้อความที่ตรงกัน
    if (value >= 1.9) {
      return 'ทุกเช้า-เย็น';
    } else if (value >= 1.725) {
      return 'อาทิตย์ละ 6-7 วัน';
    } else if (value >= 1.55) {
      return 'อาทิตย์ละ 3-5 วัน';
    } else if (value >= 1.375) {
      return 'อาทิตย์ละ 1-3 วัน';
    } else if (value >= 1.2) {
      return 'ไม่ได้ออกกำลังกาย';
    } else {
      return '-';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 245, 229, 206),
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 235, 204, 160),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'ข้อมูลส่วนตัวผู้ใช้',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
        actions: [
          if (userData != null) // ให้ปุ่มโชว์เฉพาะตอนที่มีข้อมูลแล้ว
            IconButton(
              icon: const Icon(Icons.edit, color: Colors.black),
              onPressed: () async {
                // กดแล้วไปหน้าแก้ไขข้อมูล พร้อมส่งข้อมูลเดิมไปด้วย
                // รอรับค่าผลลัพธ์ (result) กลับมาว่ามีการบันทึกหรือไม่
                final result = await Get.to(
                  () => EditProfilePage(userData: userData!),
                );

                // บันทึกสำเร็จ true ให้ดึงข้อมูลใหม่
                if (result == true) {
                  setState(() => isLoading = true);
                  _loadUserProfile();
                }
              },
            ),
        ],
      ),
      body: SafeArea(
        child: isLoading
            ? const Center(
                child: CircularProgressIndicator(),
              ) // แสดงวงกลมโหลดข้อมูล
            : userData == null
            ? const Center(
                child: Text("ไม่พบข้อมูลผู้ใช้"),
              ) // ถ้า API ไม่ส่งค่ามา
            : SingleChildScrollView(
                padding: const EdgeInsets.all(24.0),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 10,
                    horizontal: 20,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(15),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      // นำข้อมูลจาก API มาแสดง
                      _buildInfoRow('ชื่อ-สกุล', userData?['name'] ?? '-'),
                      const Divider(height: 1, color: Colors.grey),

                      _buildInfoRow('เพศ', userData?['gender'] ?? '-'),
                      const Divider(height: 1, color: Colors.grey),

                      _buildInfoRow('อายุ', '${userData?['age'] ?? '-'} ปี'),
                      const Divider(height: 1, color: Colors.grey),

                      _buildInfoRow(
                        'ส่วนสูง',
                        '${userData?['height'] ?? '-'} ซม.',
                      ),
                      const Divider(height: 1, color: Colors.grey),

                      _buildInfoRow(
                        'น้ำหนัก',
                        '${userData?['weight'] ?? '-'} กก.',
                      ),
                      const Divider(height: 1, color: Colors.grey),

                      _buildInfoRow(
                        'การออกกำลังกาย',
                        _getActivityText(userData?['exercise_frequency']),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildInfoRow(String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              color: Colors.black54,
              fontWeight: FontWeight.w500,
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              color: Colors.black,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
