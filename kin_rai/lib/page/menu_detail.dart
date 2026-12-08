import 'package:flutter/material.dart';
import 'package:kin_rai/models/menu_model.dart';
import 'package:get/get.dart';
import 'package:kin_rai/models/menu_controller.dart';
import 'package:kin_rai/services/api_service.dart';
import 'package:kin_rai/models/notification_controller.dart';
import 'package:kin_rai/page/noti_page.dart';

class MenuDetail extends StatefulWidget {
  final MenuModel menu; // รับข้อมูลเมนูมาจากหน้าหลัก
  const MenuDetail({super.key, required this.menu});

  @override
  State<MenuDetail> createState() => _MenuDetailState();
}

class _MenuDetailState extends State<MenuDetail> {
  final SelectedMenuController menuController = Get.find();
  // String? userId;
  final NotificationController notiController = Get.put(
    NotificationController(),
  );

  @override
  void initState() {
    super.initState();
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
        actions: [
          Obx(() {
            int unread = notiController.unreadCount;
            return Badge(
              isLabelVisible: unread > 0, // แสดงเมื่อมีแจ้งเตือน
              label: Text(
                '$unread',
                style: const TextStyle(color: Colors.white),
              ),
              backgroundColor: Colors.red,
              offset: const Offset(-5, 5),
              child: IconButton(
                icon: const Icon(
                  Icons.notifications_none,
                  color: Colors.black,
                  size: 28,
                ),
                onPressed: () {
                  // กดกระดิ่งแล้วไปหน้า NotiPage
                  Get.to(() => const NotiPage());
                },
              ),
            );
          }),
          const SizedBox(width: 10),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 10),
            // --- ส่วนรูปภาพ ---
            Container(
              height: 250,
              width: double.infinity,
              margin: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.black26),
                borderRadius: BorderRadius.circular(15),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(15),
                child: widget.menu.imageUrl.isEmpty
                    ? Container(
                        color: Colors.grey[300],
                        child: const Center(
                          child: Icon(
                            Icons.fastfood,
                            size: 100,
                            color: Colors.grey,
                          ),
                        ),
                      )
                    : Image.network(
                        widget.menu.imageUrl,
                        fit: BoxFit.cover,
                        // โหลดไม่ได้ หรือลิงก์เสีย ให้แสดงไอคอนพร้อมพื้นหลัง
                        errorBuilder: (context, error, stackTrace) => Container(
                          color: Colors.grey[300],
                          child: const Center(
                            child: Icon(
                              Icons.fastfood,
                              size: 100,
                              color: Colors.grey,
                            ),
                          ),
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 16),

            // --- ชื่อเมนู ---
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      widget.menu.name,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),

                      overflow: TextOverflow.visible,
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: () async {
                      String userId = menuController.userId.value;

                      if (userId.isEmpty) {
                        // ถ้าใน Controller ยังไม่มี ให้ลองสั่งโหลดใหม่อีกรอบ
                        await menuController.loadUserId();
                        userId = menuController.userId.value;

                        if (userId.isEmpty) {
                          Get.snackbar(
                            'แจ้งเตือน',
                            'ไม่พบรหัสผู้ใช้ กรุณาเข้าสู่ระบบใหม่',
                          );
                          return;
                        }
                      }

                      // 1. ส่งข้อมูลไปบันทึกใน MySQL API
                      final response = await ApiService.manageDailyMenu(
                        userId,
                        widget.menu.id,
                        "add",
                      );

                      if (response['status'] == 'success') {
                        // 2. ถ้าบันทึกสำเร็จ ค่อยอัปเดต UI ผ่าน Controller
                        menuController.addMenu(widget.menu);

                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'เพิ่ม ${widget.menu.name} ลงในรายการวันนี้แล้ว',
                              style: const TextStyle(color: Colors.white),
                            ),
                            backgroundColor: Colors.green,
                            behavior:
                                SnackBarBehavior.floating, // ให้กล่องลอยขึ้นมา
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            margin: const EdgeInsets.all(10),
                            duration: const Duration(seconds: 2),
                          ),
                        );

                        if (response['remaining_quota'] != null) {
                          print("🔻 โควตาที่เหลือ (หลังเพิ่มเมนู) 🔻");
                          Map<String, dynamic> quota =
                              response['remaining_quota'];
                          quota.forEach((key, value) {
                            print("   - $key: $value");
                          });
                        }

                        // เช็คและแจ้งเตือนโควตา
                        if (response.containsKey('warnings') &&
                            response['warnings'] != null) {
                          List<dynamic> warnings = response['warnings'];

                          // วนลูปสร้างการแจ้งเตือน
                          for (var warning in warnings) {
                            String nutrient = warning['nutrient'];
                            String message = warning['message'];

                            // ดึง notiController มาส่งการแจ้งเตือนเข้าแอป
                            notiController.addNotification(
                              "ระวังการรับประทาน$nutrient",
                              message,
                            );
                          }
                        }
                      } else {
                        Get.snackbar('ผิดพลาด', 'ไม่สามารถบันทึกข้อมูลได้');
                      }

                      Navigator.pop(context);
                    },
                    icon: const Text(
                      "เพิ่มเมนู",
                      style: TextStyle(color: Colors.black),
                    ),
                    label: const Icon(
                      Icons.add_circle_outline,
                      color: Colors.black,
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color.fromARGB(255, 223, 167, 89),
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 10),
            _buildSectionHeader("โภชนาการ"),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color.fromARGB(255, 241, 193, 126),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Wrap(
                spacing: 20,
                runSpacing: 20,
                children: [
                  Row(
                    children: [
                      _buildNutrientIcon(
                        const Icon(
                          Icons.local_fire_department,
                          size: 35,
                          color: Colors.black87,
                        ),
                        "แคลอรี่: ${widget.menu.calories}",
                      ),
                      const Spacer(),
                      _buildNutrientIcon(
                        const Icon(
                          Icons.water_drop,
                          size: 35,
                          color: Colors.black87,
                        ),
                        "ไขมัน: ${widget.menu.fat}",
                      ),
                      const SizedBox(width: 20),
                    ],
                  ),
                  Row(
                    children: [
                      _buildNutrientIcon(
                        Image.asset(
                          "assets/icons/protein.png",
                          fit: BoxFit.contain,
                        ),
                        "โปรตีน: ${widget.menu.protein}",
                      ),
                      const Spacer(),
                      _buildNutrientIcon(
                        Image.asset(
                          "assets/icons/crab.png",
                          fit: BoxFit.contain,
                        ),
                        "คาร์บ: ${widget.menu.carbs}",
                      ),
                      const SizedBox(width: 20),
                    ],
                  ),
                  Row(
                    children: [
                      _buildNutrientIcon(
                        Image.asset(
                          "assets/icons/sugar.png",
                          fit: BoxFit.contain,
                        ),
                        "น้ำตาล: ${widget.menu.sugar}",
                      ),
                      const Spacer(),
                      _buildNutrientIcon(
                        Image.asset(
                          "assets/icons/fibre.png",
                          fit: BoxFit.contain,
                        ),
                        "ไฟเบอร์: ${widget.menu.fibre}",
                      ),

                      const SizedBox(width: 20),
                    ],
                  ),
                  Row(
                    children: [
                      _buildNutrientIcon(
                        Image.asset(
                          "assets/icons/sodium.png",
                          fit: BoxFit.contain,
                        ),
                        "โซเดียม: ${widget.menu.sodium}",
                      ),
                      const Spacer(),
                      _buildNutrientIcon(
                        Image.asset(
                          "assets/icons/calcium.png",
                          fit: BoxFit.contain,
                        ),
                        "แคลเซียม: ${widget.menu.calcium}",
                      ),
                      const SizedBox(width: 20),
                    ],
                  ),
                  Row(
                    children: [
                      _buildNutrientIcon(
                        Image.asset(
                          "assets/icons/phosphorus.png",
                          fit: BoxFit.contain,
                        ),
                        "ฟอสฟอรัส: ${widget.menu.phos}",
                      ),
                      const Spacer(),
                      _buildNutrientIcon(
                        Image.asset(
                          "assets/icons/magnesium.png",
                          fit: BoxFit.contain,
                        ),
                        "แมกนีเซียม: ${widget.menu.magne}",
                      ),
                      const SizedBox(width: 20),
                    ],
                  ),
                  Row(
                    children: [
                      _buildNutrientIcon(
                        Image.asset(
                          "assets/icons/potassium.png",
                          fit: BoxFit.contain,
                        ),
                        "โพแทสเซียม: ${widget.menu.potas}",
                      ),
                      const Spacer(),
                      _buildNutrientIcon(
                        Image.asset(
                          "assets/icons/iron.png",
                          fit: BoxFit.contain,
                        ),
                        "ธาตุเหล็ก: ${widget.menu.iron}",
                      ),
                      const SizedBox(width: 20),
                    ],
                  ),
                  Row(
                    children: [
                      _buildNutrientIcon(
                        Image.asset(
                          "assets/icons/omega3.png",
                          fit: BoxFit.contain,
                        ),
                        "โอเมก้า3: ${widget.menu.omega3}",
                      ),
                      const Spacer(),
                      _buildNutrientIcon(
                        Image.asset(
                          "assets/icons/colesterol.png",
                          fit: BoxFit.contain,
                        ),
                        "คอเลสเตอรอล: ${widget.menu.cholesterol}",
                      ),
                      const SizedBox(width: 20),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  // Widget สำหรับหัวข้อ
  Widget _buildSectionHeader(String title) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 6),
      decoration: BoxDecoration(
        color: const Color.fromARGB(255, 241, 193, 126),
        borderRadius: const BorderRadius.only(
          topRight: Radius.circular(20),
          bottomRight: Radius.circular(20),
        ),
      ),
      child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
    );
  }

  // Widget สำหรับไอคอนโภชนาการ
  Widget _buildNutrientIcon(Widget iconWidget, String label) {
    return SizedBox(
      width: 110,
      child: Column(
        children: [
          SizedBox(height: 40, width: 40, child: Center(child: iconWidget)),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(fontSize: 12),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
