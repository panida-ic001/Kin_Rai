import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:kin_rai/models/notification_controller.dart'; // ตรวจสอบชื่อไฟล์ให้ถูกต้องด้วยครับ (ถ้ามีสระอืตามนี้)

class NotiPage extends StatelessWidget {
  const NotiPage({super.key});

  @override
  Widget build(BuildContext context) {
    // ดึง Controller ที่ถูกสร้างไว้แล้ว
    final NotificationController notiController =
        Get.find<NotificationController>();

    // เปิดหน้านี้ ให้มาร์คว่าอ่านแล้วทั้งหมด
    WidgetsBinding.instance.addPostFrameCallback((_) {
      notiController.markAllAsRead();
    });

    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 245, 229, 206),
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 235, 204, 160),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
        title: const Text(
          'การแจ้งเตือน',
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
        actions: [
          Obx(() {
            if (notiController.notifications.isEmpty) {
              return const SizedBox.shrink();
            }
            return TextButton(
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                    title: const Text(
                      'ยืนยันการลบ',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    content: const Text(
                      'คุณต้องการลบการแจ้งเตือนทั้งหมดใช่หรือไม่?',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () {
                          Navigator.of(context).pop();
                        },
                        child: const Text(
                          'ยกเลิก',
                          style: TextStyle(color: Colors.grey, fontSize: 16),
                        ),
                      ),
                      ElevatedButton(
                        onPressed: () {
                          notiController.clearAllNotifications();
                          Navigator.of(context).pop();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text(
                          'ลบทั้งหมด',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
              child: const Text(
                'ลบทั้งหมด',
                style: TextStyle(
                  color: Colors.red,
                  fontWeight: FontWeight.bold,
                ),
              ),
            );
          }),
        ],
      ),
      body: Obx(() {
        final notis = notiController.notifications;

        if (notis.isEmpty) {
          return const Center(
            child: Text(
              'ไม่มีการแจ้งเตือน',
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
          );
        }

        return ListView.builder(
          itemCount: notis.length,
          itemBuilder: (context, index) {
            final noti = notis[index];
            return Container(
              margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),

              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(15),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              //
              child: Stack(
                children: [
                  // เนื้อหากล่องแจ้งเตือน
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.warning_amber_rounded,
                          color: Colors.orange,
                          size: 30,
                        ),
                        const SizedBox(width: 15),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.only(right: 24),
                                child: Text(
                                  noti.title,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                noti.message,
                                style: const TextStyle(
                                  color: Colors.black87,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                '${noti.time.hour}:${noti.time.minute.toString().padLeft(2, '0')} น.',
                                style: const TextStyle(
                                  color: Colors.grey,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  // ปุ่มกากบาทมุมขวาบน
                  Positioned(
                    right: 0, // ชิดขวา
                    top: 0, // ชิดบน
                    child: IconButton(
                      icon: const Icon(
                        Icons.close,
                        color: Colors.grey,
                        size: 20,
                      ),
                      onPressed: () {
                        notiController.removeNotification(noti);
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      }),
    );
  }
}
