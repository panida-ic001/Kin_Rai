import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:kin_rai/services/api_service.dart';
import 'package:kin_rai/models/menu_controller.dart';
import 'package:kin_rai/models/menu_model.dart';
import 'package:kin_rai/models/notification_controller.dart';

class AddCustomMenu extends StatefulWidget {
  const AddCustomMenu({super.key});

  @override
  State<AddCustomMenu> createState() => _AddCustomMenuState();
}

class _AddCustomMenuState extends State<AddCustomMenu> {
  bool _isLoading = false;
  final TextEditingController nameController = TextEditingController();
  final TextEditingController kcalController = TextEditingController();
  final TextEditingController sodiumController = TextEditingController();
  final TextEditingController sugarController = TextEditingController();
  final TextEditingController fatController = TextEditingController();
  final TextEditingController fibreController = TextEditingController();
  final TextEditingController proteinController = TextEditingController();
  final TextEditingController carbController = TextEditingController();
  final TextEditingController calciumController = TextEditingController();
  final TextEditingController phosController = TextEditingController();
  final TextEditingController magneController = TextEditingController();
  final TextEditingController potasController = TextEditingController();
  final TextEditingController ironController = TextEditingController();
  final TextEditingController omegaController = TextEditingController();
  final TextEditingController cholesController = TextEditingController();
  final SelectedMenuController menuController =
      Get.find<SelectedMenuController>();
  final NotificationController notiController =
      Get.find<NotificationController>();

  // แปลงค่าตอนส่งไปบันทึกเป็น double
  double d(String text) => double.tryParse(text) ?? 0.0;

  saveData() async {
    if (nameController.text.isEmpty ||
        kcalController.text.isEmpty ||
        proteinController.text.isEmpty ||
        carbController.text.isEmpty ||
        fatController.text.isEmpty ||
        fibreController.text.isEmpty ||
        sugarController.text.isEmpty ||
        sodiumController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "กรุณากรอกข้อมูลในช่องที่มีเครื่องหมาย * ให้ครบถ้วน",
            style: TextStyle(color: Colors.white, fontSize: 16),
          ),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating, // ให้ลอยขึ้นมา
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      // ดึง user_id
      String currentUserId = menuController.userId.value;

      final result = await ApiService.saveNewMenu(
        nameMenu: nameController.text,
        calories: int.parse(kcalController.text),
        protein: d(proteinController.text),
        carbs: d(carbController.text),
        fat: d(fatController.text),
        fibre: d(fibreController.text),
        sugar: d(sugarController.text),
        sodium: d(sodiumController.text),
        calcium: d(calciumController.text),
        phos: d(phosController.text),
        magne: d(magneController.text),
        potas: d(potasController.text),
        iron: d(ironController.text),
        omega3: d(omegaController.text),
        cholesterol: d(cholesController.text),
        userId: currentUserId,
      );

      if (result['status'] == 'success') {
        // ดึง ID ของเมนูที่เพิ่งสร้างเสร็จ
        int menuId = result['menu_id'];
        // ดึง user_id จาก controller
        String userId = menuController.userId.value;

        //บันทึกลงในรายการอาหารที่กินวันนี้ทันที
        final addLogSuccess = await ApiService.manageDailyMenu(
          userId,
          menuId,
          "add",
        );

        // เช็คจากค่า 'status'
        if (addLogSuccess['status'] == 'success') {
          final newMenu = MenuModel(
            id: menuId,
            name: nameController.text,
            calories: int.tryParse(kcalController.text) ?? 0,
            protein: d(proteinController.text),
            fat: d(fatController.text),
            carbs: d(carbController.text),
            sodium: d(sodiumController.text),
            sugar: d(sugarController.text),
            fibre: d(fibreController.text),
            calcium: d(calciumController.text),
            phos: d(phosController.text),
            magne: d(magneController.text),
            potas: d(potasController.text),
            iron: d(ironController.text),
            omega3: d(omegaController.text),
            cholesterol: d(cholesController.text),
            imageUrl: "",
            createdBy: userId,
          );

          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                "บันทึกเมนูและเพิ่มเข้าสู่รายการวันนี้แล้ว",
                style: TextStyle(color: Colors.white, fontSize: 16),
              ),
              backgroundColor: Colors.green,
              behavior: SnackBarBehavior.floating,
              duration: Duration(seconds: 2),
            ),
          );

          if (addLogSuccess['remaining_quota'] != null) {
            print("🔻 โควตาที่เหลือ (หลังเพิ่มเมนู) 🔻");

            Map<String, dynamic> quota = addLogSuccess['remaining_quota'];

            quota.forEach((key, value) {
              print("   - $key: $value");
            });
          }

          if (addLogSuccess.containsKey('warnings') &&
              addLogSuccess['warnings'] != null) {
            List<dynamic> warnings = addLogSuccess['warnings'];
            for (var warning in warnings) {
              String nutrient = warning['nutrient'];
              String message = warning['message'];

              notiController.addNotification(
                "ระวังการรับประทาน$nutrient",
                message,
              );
            }
          }

          try {
            menuController.addMenu(newMenu);
          } catch (e) {
            print("UI Update Error: $e");
          }
          // กลับไปที่หน้าก่อนหน้า
          if (mounted) {
            Navigator.pop(context, true);
          }
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result['message'] ?? "ไม่สามารถบันทึกได้",
              style: const TextStyle(color: Colors.white, fontSize: 16),
            ),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      print("บันทึกไม่สำเร็จเพราะ: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "เกิดข้อผิดพลาดในการเชื่อมต่อ",
            style: const TextStyle(color: Colors.white, fontSize: 16),
          ),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 245, 229, 206),
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 235, 204, 160),
        elevation: 0,
        title: const Text(
          'เมนูที่ต้องการเพิ่ม',
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 25),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 15),
            // 🔴 แก้ไข: เพิ่ม * สีแดงหลังคำว่า "ชื่อ"
            RichText(
              text: const TextSpan(
                text: "ชื่อ",
                style: TextStyle(fontSize: 18, color: Colors.black),
                children: [
                  TextSpan(
                    text: ' *',
                    style: TextStyle(
                      color: Colors.red,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            // ช่องกรอกชื่อเมนู
            TextField(
              controller: nameController,
              decoration: InputDecoration(
                hintText: "ชื่อเมนูอาหาร",
                contentPadding: const EdgeInsets.symmetric(horizontal: 15),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text("ข้อมูลโภชนาการ", style: TextStyle(fontSize: 18)),
            const SizedBox(height: 15),

            // รายการกรอกโภชนาการ (เพิ่ม isRequired: true สำหรับช่องที่บังคับกรอก)
            _buildNutrientInput(
              const Icon(
                Icons.local_fire_department,
                size: 35,
                color: Colors.black87,
              ),
              "แคลอรี่",
              kcalController,
              "kcal",
              isRequired: true, // บังคับกรอก
            ),
            _buildNutrientInput(
              Image.asset("assets/icons/protein.png", fit: BoxFit.contain),
              "โปรตีน",
              proteinController,
              "กรัม",
              isRequired: true, // บังคับกรอก
            ),
            _buildNutrientInput(
              Image.asset("assets/icons/crab.png", fit: BoxFit.contain),
              "คาร์บ",
              carbController,
              "กรัม",
              isRequired: true, // บังคับกรอก
            ),
            _buildNutrientInput(
              const Icon(Icons.water_drop, size: 35, color: Colors.black87),
              "ไขมัน",
              fatController,
              "กรัม",
              isRequired: true, // บังคับกรอก
            ),
            _buildNutrientInput(
              Image.asset("assets/icons/sugar.png", fit: BoxFit.contain),
              "น้ำตาล",
              sugarController,
              "กรัม",
              isRequired: true, // บังคับกรอก
            ),
            _buildNutrientInput(
              Image.asset("assets/icons/fibre.png", fit: BoxFit.contain),
              "ไฟเบอร์",
              fibreController,
              "กรัม",
              isRequired: true, // บังคับกรอก
            ),
            _buildNutrientInput(
              Image.asset("assets/icons/sodium.png", fit: BoxFit.contain),
              "โซเดียม",
              sodiumController,
              "มิลลิกรัม",
              isRequired: true, // บังคับกรอก
            ),

            // ส่วนด้านล่างนี้ ไม่บังคับกรอก
            _buildNutrientInput(
              Image.asset("assets/icons/calcium.png", fit: BoxFit.contain),
              "แคลเซียม",
              calciumController,
              "มิลลิกรัม",
            ),
            _buildNutrientInput(
              Image.asset("assets/icons/phosphorus.png", fit: BoxFit.contain),
              "ฟอสฟอรัส",
              phosController,
              "มิลลิกรัม",
            ),
            _buildNutrientInput(
              Image.asset("assets/icons/magnesium.png", fit: BoxFit.contain),
              "แมกนีเซียม",
              magneController,
              "มิลลิกรัม",
            ),
            _buildNutrientInput(
              Image.asset("assets/icons/potassium.png", fit: BoxFit.contain),
              "โพแทสเซียม",
              potasController,
              "มิลลิกรัม",
            ),
            _buildNutrientInput(
              Image.asset("assets/icons/iron.png", fit: BoxFit.contain),
              "ธาตุเหล็ก",
              ironController,
              "มิลลิกรัม",
            ),
            _buildNutrientInput(
              Image.asset("assets/icons/omega3.png", fit: BoxFit.contain),
              "โอเมก้า 3",
              omegaController,
              "กรัม",
            ),
            _buildNutrientInput(
              Image.asset("assets/icons/colesterol.png", fit: BoxFit.contain),
              "คอเลสเตอรอล",
              cholesController,
              "มิลลิกรัม",
            ),

            const SizedBox(height: 30),

            // ปุ่มบันทึก
            Center(
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : () => saveData(),
                icon: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: Colors.black,
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.add_circle_outline, color: Colors.black),
                label: Text(
                  _isLoading ? "กำลังบันทึก..." : "บันทึก",
                  style: const TextStyle(color: Colors.black, fontSize: 18),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color.fromARGB(255, 223, 167, 89),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 40,
                    vertical: 10,
                  ),
                  shape: const StadiumBorder(),
                  elevation: 0,
                ),
              ),
            ),
            const SizedBox(height: 100), // พื้นที่เผื่อ Bottom Nav
          ],
        ),
      ),
    );
  }

  // ฟังก์ชันสร้างแถวช่องกรอกข้อมูลโภชนาการ
  Widget _buildNutrientInput(
    Widget iconWidget,
    String label,
    TextEditingController controller,
    String unit, {
    bool isRequired = false, // พารามิเตอร์เช็คว่าบังคับกรอกไหม
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: Row(
        children: [
          // ไอคอนและข้อความใต้ไอคอน
          SizedBox(
            width: 70,
            child: Column(
              children: [
                SizedBox(
                  height: 40,
                  width: 40,
                  child: Center(child: iconWidget),
                ),
                RichText(
                  maxLines: 1,
                  softWrap: false,
                  text: TextSpan(
                    text: label,
                    style: const TextStyle(fontSize: 11, color: Colors.black),
                    children: [
                      if (isRequired)
                        const TextSpan(
                          text: ' *',
                          style: TextStyle(
                            color: Colors.red,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 15),
          // ช่องกรอกข้อมูล
          Expanded(
            child: SizedBox(
              height: 40,
              child: TextField(
                controller: controller,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 15),
          // หน่วย
          SizedBox(
            width: 55,
            child: Text(unit, style: const TextStyle(fontSize: 14)),
          ),
        ],
      ),
    );
  }
}
