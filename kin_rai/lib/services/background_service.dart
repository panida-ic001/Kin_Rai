import 'package:background_fetch/background_fetch.dart';
import 'smartwatch_health_service.dart';
import '../db/database_helper.dart';

class BackgroundService {
  static Future<void> init() async {
    BackgroundFetch.registerHeadlessTask(_headlessTask);

    await BackgroundFetch.configure(
      BackgroundFetchConfig(
        minimumFetchInterval:
            15, // ให้ระบบปลุกแอปขึ้นมาทำงานเบื้องหลังทุกๆ 15 นาที
        stopOnTerminate: false,
        enableHeadless: true,
        startOnBoot: true,
        requiredNetworkType: NetworkType.ANY,
      ),
      _onFetch,
      _onTimeout,
    );
  }

  static Future<void> _checkAndFetchData() async {
    final now = DateTime.now();

    // เช็คช่วงเวลา (ต้องการ 07.00 น. ถึง 07.30 น.)
    final bool isTargetTime = now.hour == 7 && now.minute < 30;
    if (!isTargetTime) return;

    // จัดรูปแบบวันที่ YYYY-MM-DD เพื่อเช็คใน DB
    final dateStr =
        "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";

    // เช็คใน DB ว่าวันนี้บันทึกไปหรือยัง
    bool alreadyHasData = await DatabaseHelper.instance.hasDataForDate(dateStr);

    if (!alreadyHasData) {
      final service = HealthService();
      await service.fetchAndSaveHealthData();
      print(
        '[BG] ✅ บันทึกข้อมูลวันที่ $dateStr เรียบร้อยแล้ว (รันตอน ${now.hour}:${now.minute})',
      );
    } else {
      print('[BG] ⏭️ วันที่ $dateStr มีข้อมูลแล้ว ข้ามการทำงาน');
    }
  }

  static void _onFetch(String taskId) async {
    print('[BG] Fetch triggered: $taskId');
    // เรียกใช้ฟังก์ชันเช็คข้อมูล
    await _checkAndFetchData();
    BackgroundFetch.finish(taskId);
  }

  static void _onTimeout(String taskId) async {
    print('[BG] Timeout');
    BackgroundFetch.finish(taskId);
  }

  // เมื่อปิดแอปทิ้งยังสามารถทำงานแทน BG และเช็คข้อมูล
  static void _headlessTask(HeadlessTask task) async {
    print('[BG] HeadlessTask triggered: ${task.taskId}');
    if (task.timeout) {
      BackgroundFetch.finish(task.taskId);
      return;
    }

    // เรียกใช้ฟังก์ชันเช็คข้อมูล
    await _checkAndFetchData();
    BackgroundFetch.finish(task.taskId);
  }
}
