import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kin_rai/services/api_service.dart';
import 'package:kin_rai/main.dart';
import 'package:get/get.dart';
import 'package:kin_rai/db/database_helper.dart';

class AddHealth extends StatefulWidget {
  const AddHealth({super.key});

  @override
  State<AddHealth> createState() => _AddHealthState();
}

class _AddHealthState extends State<AddHealth> {
  //
  TextEditingController blood_guclose = TextEditingController();
  TextEditingController hbA1c = TextEditingController();
  TextEditingController sys = TextEditingController();
  TextEditingController dias = TextEditingController();
  TextEditingController hdl = TextEditingController();
  TextEditingController ldl = TextEditingController();
  TextEditingController triglycer = TextEditingController();
  TextEditingController egfr = TextEditingController();

  bool _isLoading = false;
  bool _isFetchingOldData = true;

  @override
  void initState() {
    super.initState();
    _loadOldHealthData(); // ดึงค่าเก่ามาแสดงทันทีที่เปิดหน้านี้
  }

  Future<void> _loadOldHealthData() async {
    final prefs = await SharedPreferences.getInstance();
    String? userId = prefs.getString('user_id');

    if (userId != null) {
      try {
        // ใช้ ApiService ตัวเดียวกับที่ใช้ในหน้า Homepage
        final oldData = await ApiService.getLatestHealth(userId);

        if (oldData != null && mounted) {
          setState(() {
            // เอาค่าที่ได้มายัดใส่ Controller แต่ละช่อง
            // ถ้าค่าในฐานข้อมูลเป็น null หรือ "0" ให้ปล่อยว่างไว้ (โชว์ hint text)

            blood_guclose.text = _formatValue(oldData['blood_glucose']);
            hbA1c.text = _formatValue(oldData['hba1c']);
            sys.text = _formatValue(oldData['sys']);
            dias.text = _formatValue(oldData['dias']);
            hdl.text = _formatValue(oldData['hdl']);
            ldl.text = _formatValue(oldData['ldl']);
            triglycer.text = _formatValue(oldData['triglycer']);
            egfr.text = _formatValue(oldData['egfr']);
          });
        }
      } catch (e) {
        print("โหลดค่าเก่าไม่สำเร็จ: $e");
      }
    }

    if (mounted) {
      setState(() => _isFetchingOldData = false);
    }
  }

  // ฟังก์ชันช่วยเช็คค่า: ถ้าเป็น null หรือ 0 ไม่ต้องแสดง เพื่อให้โชว์ Hint "กรุณากรอก..."
  String _formatValue(dynamic val) {
    if (val == null) return "";
    String strVal = val.toString();
    if (strVal == "0" || strVal == "0.0") return "";
    return strVal;
  }

  Future<void> saveHealthData() async {
    setState(() => _isLoading = true);

    //ดึง user_id ที่บันทึกตอน login
    final prefs = await SharedPreferences.getInstance();
    String? userId = prefs.getString('user_id');

    if (userId == null) {
      setState(() => _isLoading = false);
      _showSnackBar("ไม่พบข้อมูลผู้ใช้ กรุณาเข้าสู่ระบบใหม่");
      return;
    }

    final result = await ApiService.saveHealthData(
      userId: userId,
      bloodGlucose: blood_guclose.text,
      hba1c: hbA1c.text,
      sys: sys.text,
      dias: dias.text,
      hdl: hdl.text,
      ldl: ldl.text,
      triglycer: triglycer.text,
      egfr: egfr.text,
    );

    setState(() => _isLoading = false);

    if (result['status'] == 'success') {
      _showSnackBar("บันทึกข้อมูลสุขภาพเรียบร้อยแล้ว");

      if (mounted) {
        // แนะนำให้เปิด Loading ค้างไว้ก่อนระหว่างรอ API คำนวณเมนู
        setState(() => _isLoading = true);

        try {
          // 1. ดึงข้อมูล Smartwatch ล่าสุดจาก SQLite
          final localHealth = await DatabaseHelper.instance
              .getLatestHealthData();

          // ฟังก์ชันช่วยจัดการตัวเลข
          String clean(String? val) {
            if (val == null) return '0';
            return val.replaceAll(RegExp(r'[^0-9.]'), '');
          }

          // ตรวจสอบเงื่อนไขการแจ้งเตือน
          bool isSleepLow = await DatabaseHelper.instance.isConsecutiveLow(
            'sleep',
            6.0,
          );
          bool isHrvLow = await DatabaseHelper.instance.isConsecutiveLow(
            'hrv',
            40.0,
          );

          // 2. ดึงข้อมูลสุขภาพจาก MySQL ที่เพิ่งบันทึกไปเมื่อกี้
          final mysqlHealthData = await ApiService.getLatestHealth(userId);

          String checkHeartRate = clean(localHealth?.heartRateDuration);
          String checkSleep = clean(localHealth?.sleepDuration);
          String checkHrv = clean(localHealth?.hrvDuration?.toString());
          String checkCals = clean(localHealth?.caloriesDuration);
          String checkSleepAlert = isSleepLow ? "1" : "0";
          String checkHrvAlert = isHrvLow ? "1" : "0";

          print("====================================");
          print("🚀 ข้อมูลที่กำลังส่งไปคำนวณ API แนะนำเมนู:");
          print("User ID: $userId");
          print("Heart Rate: $checkHeartRate");
          print("Sleep: $checkSleep");
          print("HRV: $checkHrv");
          print("Burned Calories: $checkCals");
          print("Sleep Alert (Consecutive Low?): $checkSleepAlert");
          print("HRV Alert (Consecutive Low?): $checkHrvAlert");
          print("====================================");

          // 3. ยิง API คำนวณเมนูแนะนำ (ใช้ข้อมูลชุดใหม่สุด)
          final recommendedData = await ApiService.getRecommendedMenu(
            userId: userId,
            heartRate: clean(localHealth?.heartRateDuration),
            sleep: clean(localHealth?.sleepDuration),
            hrv: clean(localHealth?.hrvDuration?.toString()),
            burnedCals: clean(localHealth?.caloriesDuration),
            isSleepAlert: isSleepLow ? "1" : "0",
            isHrvAlert: isHrvLow ? "1" : "0",
          );

          print(
            "✅ คำนวณเมนูเสร็จสิ้น! ข้อมูลที่ได้กลับมา: ${recommendedData?['data']?.length ?? 0} เมนู",
          );
          // ---------------- เพิ่มโค้ดส่วนนี้เพื่อ Print รายละเอียดเมนู ----------------
          if (recommendedData != null && recommendedData['data'] != null) {
            List menus = recommendedData['data'];
            print("🍽️ รายละเอียดเมนูที่แนะนำทั้งหมด:");

            for (int i = 0; i < menus.length; i++) {
              var menu = menus[i];

              // ดึงข้อมูลตามชื่อคอลัมน์ในฐานข้อมูล (แปลงเป็น String และจัดการกรณีค่าเป็น null)
              String menuName = menu['menu_name']?.toString() ?? 'ไม่ระบุ';
              String calories = menu['calories']?.toString() ?? '-';
              String protein = menu['protein']?.toString() ?? '-';
              String fat = menu['fat']?.toString() ?? '-';
              String carbs = menu['carbs']?.toString() ?? '-';
              String sugar = menu['sugar']?.toString() ?? '-';
              String fibre = menu['fibre']?.toString() ?? '-';
              String sodium = menu['sodium']?.toString() ?? '-';
              String calcium = menu['calcium']?.toString() ?? '-';
              String phosphorus = menu['phosphorus']?.toString() ?? '-';
              String magnesium = menu['magnesium']?.toString() ?? '-';
              String potassium = menu['potassium']?.toString() ?? '-';
              String iron = menu['iron']?.toString() ?? '-';
              String omega3 = menu['omega3']?.toString() ?? '-';
              String cholesterol = menu['cholesterol']?.toString() ?? '-';

              print("--------------------------------------------------");
              print("เมนูที่ ${i + 1}: $menuName");
              print("  พลังงาน: $calories kcal");
              print("  โปรตีน: $protein g | ไขมัน: $fat g | คาร์บ: $carbs g");
              print("  น้ำตาล: $sugar g | ไฟเบอร์: $fibre g");
              print("  โซเดียม: $sodium mg | แคลเซียม: $calcium mg");
              print("  ฟอสฟอรัส: $phosphorus mg | แมกนีเซียม: $magnesium mg");
              print("  โพแทสเซียม: $potassium mg | ธาตุเหล็ก: $iron mg");
              print("  โอเมก้า 3: $omega3 g | คอเลสเตอรอล: $cholesterol mg");
            }
            print("====================================");
          }
          // -------------------------------------------------------------------------

          // 4. หอบข้อมูลทั้งหมดส่งเป็น arguments ไปที่หน้า MainNavigation/Homepage
          Get.offAll(
            () => const MainNavigation(), // เปลี่ยนเป็นคลาสหน้าแรกของคุณ
            arguments: {
              'preloaded_recommendation': recommendedData,
              'preloaded_local_health': localHealth,
              'preloaded_mysql_health': mysqlHealthData,
            },
          );
        } catch (e) {
          // ถ้าเกิด error ระหว่างดึงเมนู ให้ปล่อยผ่านไปหน้า Home เลย (ให้หน้า Home ไปดึงข้อมูลเองอีกรอบ)
          Get.offAll(() => const MainNavigation());
        } finally {
          if (mounted) setState(() => _isLoading = false);
        }
      }
    } else {
      _showSnackBar(result['message'] ?? "เกิดข้อผิดพลาดในการบันทึก");
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 245, 229, 206),
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 235, 204, 160),
        elevation: 0,
        title: const Text(
          'ข้อมูลสุขภาพ',
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
      ),
      // ใช้ SingleChildScrollView เพื่อให้หน้าจอเลื่อนได้ถ้าข้อมูลยาวเกินหน้าจอ
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            // --- เบาหวาน ---
            _buildSectionCard(
              title: "เบาหวาน",
              children: [
                _buildInputField(
                  label: "น้ำตาลในเลือด",
                  controller: blood_guclose,
                  hint: "กรุณากรอกค่าน้ำตาลในเลือด",
                  suffix: "mg/dL",
                ),
                const SizedBox(height: 15),
                _buildInputField(
                  label: "น้ำตาลสะสม",
                  controller: hbA1c,
                  hint: "กรุณากรอกค่าน้ำตาลสะสม",
                  suffix: "%",
                ),
              ],
            ),

            const SizedBox(height: 20),

            // --- ความดัน ---
            _buildSectionCard(
              title: "ความดัน",
              children: [
                _buildInputField(
                  label: "SYS (ตัวบน)",
                  controller: sys,
                  hint: "กรุณากรอกค่าความดันขณะหัวใจบีบตัว",
                  suffix: "mmHg",
                ),
                const SizedBox(height: 15),
                _buildInputField(
                  label: "DIAS (ตัวล่าง)",
                  controller: dias,
                  hint: "กรุณากรอกค่าความดันขณะหัวใจคลายตัว",
                  suffix: "mmHg",
                ),
              ],
            ),
            const SizedBox(height: 20),

            // --- ไต ---
            _buildSectionCard(
              title: "ไต",
              children: [
                _buildInputField(
                  label: "ค่า eGFR: อัตราการกรองของเสีย",
                  controller: egfr,
                  hint: "กรุณากรอกค่าการกรองของเสียของไต",
                  suffix: "mL/min",
                ),
              ],
            ),

            const SizedBox(height: 20),

            // --- ไขมัน ---
            _buildSectionCard(
              title: "ไขมันในเลือด",
              children: [
                _buildInputField(
                  label: "คอเลสเตอรอล ชนิด HDL",
                  controller: hdl,
                  hint: "กรุณากรอกค่าคอเลสเตอรอลชนิดดี",
                  suffix: "mg/dL",
                ),
                const SizedBox(height: 15),
                _buildInputField(
                  label: "คอเลสเตอรอล ชนิด LDL",
                  controller: ldl,
                  hint: "กรุณากรอกค่าคอเลสเตอรอลชนิดไม่ดี",
                  suffix: "mg/dL",
                ),
                const SizedBox(height: 15),
                _buildInputField(
                  label: "ไตรกลีเซอไรด์",
                  controller: triglycer,
                  hint: "กรุณากรอกค่าไตรกลีเซอไรด์",
                  suffix: "mg/dL",
                ),
              ],
            ),

            const SizedBox(height: 30),

            // ปุ่มบันทึก
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isLoading ? null : () => saveHealthData(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color.fromARGB(255, 223, 167, 89),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                ),
                child: const Text(
                  "บันทึกข้อมูล",
                  style: TextStyle(fontSize: 18, color: Colors.black),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ฟังก์ชันสร้างการ์ดแยกตามหมวดหมู่
  Widget _buildSectionCard({
    required String title,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color.fromARGB(255, 228, 192, 141),
        borderRadius: BorderRadius.circular(25),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const Divider(color: Colors.black26),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }

  // ฟังก์ชันช่องกรอกข้อมูล
  Widget _buildInputField({
    required String label,
    required TextEditingController controller,
    required String hint,
    required String suffix,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 18)),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          textAlign: TextAlign.left,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            hintText: hint,
            suffixIcon: Padding(
              padding: const EdgeInsets.only(
                right: 15,
              ), // ดันให้ห่างจากขอบขวานิดนึง
              child: Column(
                mainAxisAlignment:
                    MainAxisAlignment.center, // ให้อยู่กึ่งกลางแนวตั้งพอดี
                children: [
                  Text(
                    suffix,
                    style: const TextStyle(
                      fontSize: 16,
                      color: Colors
                          .black54, // ให้สีดูดรอปลงมานิดหน่อย จะได้รู้ว่าเป็นหน่วย
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            suffixIconConstraints: const BoxConstraints(
              minWidth: 0,
              minHeight: 0,
            ),
            filled: true,
            fillColor: Colors.white.withValues(alpha: 0.5),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(15),
              borderSide: BorderSide.none,
            ),
          ),
        ),
      ],
    );
  }
}
