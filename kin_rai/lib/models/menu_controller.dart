import 'package:get/get.dart';
import 'package:kin_rai/models/menu_model.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kin_rai/services/api_service.dart';

class SelectedMenuController extends GetxController {
  var selectedMenus = <MenuModel>[].obs;
  var userId = "".obs;
  var userName = "".obs;
  var updateHome = 0.obs;

  @override
  // ทำงานอัตโนมัติทันทีที่ Controller นี้ถูกสร้างขึ้น
  void onInit() {
    super.onInit();
    loadUserId(); // ให้มันโหลดตัวเองทันทีที่ Controller ถูกสร้าง
    loadData();
  }

  Future<void> loadUserId() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.reload();

    String? savedId = prefs.getString('user_id');
    String? savedName = prefs.getString('userName');

    if (savedId != null) {
      userId.value = savedId;
      print("Controller: โหลด UserId สำเร็จ -> ${userId.value}");
    }

    if (savedName != null) {
      userName.value = savedName;
      print("Controller: โหลด UserName สำเร็จ -> ${userName.value}");
    } else {
      userName.value = "ไม่พบชื่อผู้ใช้"; // ค่า Default กรณีหาไม่เจอ
    }
  }

  Future<void> loadData() async {
    await loadUserId(); // โหลด UserId ก่อน
    if (userId.value.isNotEmpty) {
      fetchDailyMenus(); // ถ้ามี UserId ให้ไปดึงข้อมูลจาก DB
    }
  }

  Future<void> fetchDailyMenus() async {
    if (userId.value.isEmpty) {
      await loadUserId(); // ตรวจสอบให้แน่ใจว่าโหลด ID มาแล้ว
    }

    if (userId.value.isNotEmpty) {
      try {
        var menus = await ApiService.getTodayMenus(userId.value);
        selectedMenus.assignAll(
          menus,
        ); // ใช้ assignAll เพื่อล้างของเก่าแล้วใส่ของใหม่
        print("✅ โหลดเมนูวันนี้สำเร็จ: ${selectedMenus.length} รายการ");
      } catch (e) {
        print("❌ โหลดเมนูวันนี้ไม่สำเร็จ: $e");
      }
    }
  }

  void addMenu(MenuModel menu) {
    selectedMenus.add(menu);
    updateHome.value++;
  }

  void removeMenu(MenuModel menu) {
    selectedMenus.remove(menu);
    updateHome.value++;
  }
}
