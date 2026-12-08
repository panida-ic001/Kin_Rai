import 'package:get/get.dart';

class NotificationModel {
  final String id;
  final String title;
  final String message;
  final DateTime time;
  bool isRead;

  NotificationModel({
    required this.id,
    required this.title,
    required this.message,
    required this.time,
    this.isRead = false,
  });
}

class NotificationController extends GetxController {
  var notifications = <NotificationModel>[].obs;

  // การนับยังไม่ได้อ่าน
  int get unreadCount => notifications.where((n) => !n.isRead).length;

  void addNotification(String title, String message) {
    // ป้องกันการแจ้งเตือนเรื่องเดิมซ้ำๆ ในวันเดียวกัน (ถ้ามีอยู่แล้วไม่ต้องเตือนซ้ำ)
    bool isDuplicate = notifications.any((n) => n.message == message);
    if (isDuplicate) return;

    notifications.insert(
      0,
      NotificationModel(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        title: title,
        message: message,
        time: DateTime.now(),
      ),
    );
  }

  void markAllAsRead() {
    for (var noti in notifications) {
      noti.isRead = true;
    }
    notifications.refresh();
  }

  void removeNotification(NotificationModel noti) {
    notifications.remove(noti);
  }

  void clearAllNotifications() {
    notifications.clear();
  }
}
