import 'dart:async';
import 'package:flutter/material.dart';
import 'package:kin_rai/db/database_helper.dart';
import 'package:kin_rai/models/health_model.dart';
import 'package:kin_rai/models/menu_model.dart';
import 'package:kin_rai/page/menu_detail.dart';
import 'add_health.dart';
import 'package:get/get.dart';
import 'package:kin_rai/models/menu_controller.dart';
import 'package:kin_rai/services/api_service.dart';
import 'package:kin_rai/models/notification_controller.dart';
import 'package:kin_rai/page/noti_page.dart';

class Homepage extends StatefulWidget {
  final Map<String, dynamic>? latestData;

  const Homepage({super.key, this.latestData});

  @override
  State<Homepage> createState() => _HomepageState();
}

class _HomepageState extends State<Homepage> {
  final SelectedMenuController menuController = Get.put(
    SelectedMenuController(),
  );
  final NotificationController notiController = Get.put(
    NotificationController(),
  );
  late Future<HealthData?> _healthDataFuture;
  late Future<List<MenuModel>> _menuFuture;
  Map<String, dynamic>? _mysqlHealthData;
  late Future<Map<String, dynamic>?> _recommendationFuture;
  String? userId;
  Worker? _homeWorker;

  @override
  void initState() {
    super.initState();
    _menuFuture = Future.value([]);

    // เช็คว่ามีข้อมูลที่มาจากหน้า Fitbit ไหม
    if (Get.arguments != null && Get.arguments is Map) {
      print("⚡ โหลดข้อมูลจาก Get.arguments ทันที ไม่ต้องรอ API!");
      final args = Get.arguments as Map<String, dynamic>;

      // เอาข้อมูลที่ได้มายัดใส่ Future ให้หน้าจอวาด
      _recommendationFuture = Future.value(args['preloaded_recommendation']);
      _healthDataFuture = Future.value(args['preloaded_local_health']);

      setState(() {
        _mysqlHealthData = args['preloaded_mysql_health'];
        menuController.loadUserId();
      });
    } else {
      // ถ้าไม่มีข้อมูลหิ้วมา ก็ให้ไปดึง API ตามปกติเดิม
      print("🔄 ไม่มีข้อมูลหิ้วมา กำลังโหลดข้อมูลใหม่...");
      _recommendationFuture = Future.value(null);
      _refreshData();

      if (widget.latestData != null) {
        setState(() {
          _mysqlHealthData = widget.latestData;
          menuController.loadUserId();
        });
        _initUserData();
      } else {
        _initUserData();
      }
    }

    _homeWorker = ever(menuController.updateHome, (_) {
      if (mounted) {
        print("🚨 มีการเพิ่ม/ลบเมนู! กำลังสุ่มเมนูแนะนำใหม่...");

        setState(() {
          //
          _recommendationFuture = Completer<Map<String, dynamic>?>().future;
        });

        // สั่งดึงเมนูแนะนำและคำนวณโควตาใหม่ทั้งหมด!
        _initUserData();
      }
    });
  }

  // ปิดการแอบฟังเพื่อคืนหน่วยความจำให้เครื่อง
  @override
  void dispose() {
    _homeWorker?.dispose();
    super.dispose();
  }

  // โหลดข้อมูลใหม่
  void _refreshData() {
    setState(() {
      _healthDataFuture = DatabaseHelper.instance.getLatestHealthData();
    });
  }

  Future<void> _initUserData() async {
    print("📍 1. เริ่มทำงาน _initUserData");
    await menuController.loadUserId(); // ให้ Controller โหลด user_id จากเครื่อง

    String currentId = menuController.userId.value;
    print("📍 2. User ID ที่ได้คือ: '$currentId'");
    if (currentId.isNotEmpty) {
      // ดึงข้อมูลสุขภาพ MySQL มาแสดง
      print("📍 3. กำลังดึงข้อมูลจาก MySQL...");
      final data = await ApiService.getLatestHealth(currentId);
      if (mounted) setState(() => _mysqlHealthData = data);

      // ดึงข้อมูลจาก SQLite
      print("📍 4. กำลังดึงข้อมูลจาก SQLite...");
      final localHealth = await DatabaseHelper.instance.getLatestHealthData();
      print("📍 '$localHealth'");

      String clean(String? val) {
        if (val == null) return '0';
        // ตัดตัวอักษรออก ให้เหลือแต่ตัวเลขและจุดทศนิยม
        return val.replaceAll(RegExp(r'[^0-9.]'), '');
      }

      bool isSleepLow3Days = await DatabaseHelper.instance.isConsecutiveLow(
        'sleep',
        6.0,
      ); // ต่ำกว่า 6 ชม.
      bool isHRVLow3Days = await DatabaseHelper.instance.isConsecutiveLow(
        'hrv',
        40.0,
      );

      print("📍 5. กำลังเรียก API getRecommendedMenu...");

      final recommendedData = await ApiService.getRecommendedMenu(
        userId: currentId,
        heartRate: clean(localHealth?.heartRateDuration),
        sleep: clean(localHealth?.sleepDuration),
        hrv: clean(localHealth?.hrvDuration?.toString()),
        burnedCals: clean(localHealth?.caloriesDuration),
        isSleepAlert: isSleepLow3Days ? "1" : "0",
        isHrvAlert: isHRVLow3Days ? "1" : "0",
      );

      if (recommendedData != null) {
        final summary = recommendedData['health_summary'];
        final List<dynamic> adviceList = summary['advice'] ?? [];

        print("💡 คำแนะนำสุขภาพ:");
        for (var msg in adviceList) {
          print("- $msg");
        }
      }

      //ส่งค่าไปแสดงผลที่หน้าจอ
      if (mounted) {
        setState(() {
          _recommendationFuture = Future.value(recommendedData);
        });
      }
    }
  }

  // ดึงข้อมูลค่าเลือดจาก MySQL
  Future<void> _loadMysqlHealthData() async {
    if (menuController.userId.value.isEmpty) {
      await menuController.loadUserId();
    }

    String currentId = menuController.userId.value;

    if (currentId.isNotEmpty) {
      // ดึงใหม่จาก Server เสมอ
      final data = await ApiService.getLatestHealth(currentId);
      if (mounted) {
        setState(() {
          _mysqlHealthData = data;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 245, 229, 206),
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 235, 204, 160),
        elevation: 0,

        title: Obx(
          () => Text(
            menuController.userName.value,
            style: const TextStyle(
              color: Colors.black,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        actions: [
          Obx(() {
            int unread = notiController.unreadCount;
            return Badge(
              isLabelVisible: unread > 0, // แสดง Badge เฉพาะเมื่อมีแจ้งเตือน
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
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ส่วนที่ดึงข้อมูล SQLite มาแสดง
                FutureBuilder<HealthData?>(
                  future: _healthDataFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (snapshot.hasError) {
                      return Center(
                        child: Text('เกิดข้อผิดพลาด: ${snapshot.error}'),
                      );
                    }

                    // เอาข้อมูลมาเก็บไว้
                    final data = snapshot.data;

                    return Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 20,
                        horizontal: 10,
                      ),
                      decoration: BoxDecoration(
                        color: const Color.fromARGB(255, 228, 192, 141),
                        borderRadius: BorderRadius.circular(25),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(left: 10, bottom: 10),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.watch,
                                  size: 16,
                                  color: Colors.black,
                                ), // เพิ่มไอคอนนาฬิกาเล็กๆ
                                SizedBox(width: 5),
                                Text(
                                  'ข้อมูลจาก smartwatch',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SingleChildScrollView(
                            scrollDirection: Axis.horizontal, // ให้เลื่อนแนวนอน
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: Row(
                              children: [
                                _buildVitalItem(
                                  'Calories',
                                  data?.caloriesDuration ?? '0',
                                  'kcal',
                                ),
                                const SizedBox(width: 10),
                                _buildVitalItem(
                                  'Heart Rate',
                                  data?.heartRateDuration ?? '0',
                                  'bpm',
                                ),

                                const SizedBox(width: 10),
                                _buildVitalItem(
                                  'Sleep',
                                  '${data?.sleepDuration ?? 0}',
                                  '',
                                ),
                                const SizedBox(width: 10),
                                _buildVitalItem(
                                  'HRV',
                                  '${data?.hrvDuration ?? 0}',
                                  'ms',
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 20),

                // ข้อมูลสุขภาพ
                Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: const Color.fromARGB(255, 228, 192, 141),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'ข้อมูลสุขภาพล่าสุด',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            ElevatedButton(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => const AddHealth(),
                                  ),
                                ).then((value) {
                                  // value คือค่าที่ส่งกลับมาจากหน้า AddHealth
                                  if (value == true) {
                                    _loadMysqlHealthData(); // โหลดข้อมูลใหม่จาก MySQL ทันที
                                    _initUserData(); // แนะนำเมนูใหม่ตามข้อมูลสุขภาพล่าสุดทันที
                                  }
                                });
                              },
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color.fromARGB(
                                  255,
                                  223,
                                  167,
                                  89,
                                ),
                                shape: const StadiumBorder(),
                                minimumSize: const Size(80, 30),
                              ),
                              child: const Text(
                                'เพิ่มข้อมูล',
                                style: TextStyle(
                                  color: Colors.black,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      _mysqlHealthData != null
                          ? SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 5,
                              ),
                              child: Row(
                                children: [
                                  _buildVitalItem(
                                    'น้ำตาลในเลือด',
                                    '${(double.tryParse(_mysqlHealthData!['blood_glucose'].toString()) ?? 0).round()}',
                                    'mg/dL',
                                  ),
                                  const SizedBox(width: 10),
                                  _buildVitalItem(
                                    'น้ำตาลสะสม',
                                    '${_mysqlHealthData!['hba1c'] ?? 0}',
                                    '%',
                                  ),
                                  const SizedBox(width: 10),
                                  _buildVitalItem(
                                    'SYS / DIAS',
                                    '${(double.tryParse(_mysqlHealthData!['sys'].toString()) ?? 0).round()} / ${(double.tryParse(_mysqlHealthData!['dias'].toString()) ?? 0).round()}',
                                    'mmHg',
                                  ),
                                  const SizedBox(width: 10),
                                  _buildVitalItem(
                                    'HDL / LDL',
                                    '${(double.tryParse(_mysqlHealthData!['hdl'].toString()) ?? 0).round()} / ${(double.tryParse(_mysqlHealthData!['ldl'].toString()) ?? 0).round()}',
                                    'mg/dL',
                                  ),
                                  const SizedBox(width: 10),
                                  _buildVitalItem(
                                    'ไตรกรีเซอไรด์',
                                    '${(double.tryParse(_mysqlHealthData!['triglycer'].toString()) ?? 0).round()}',
                                    'mmHg',
                                  ),
                                  const SizedBox(width: 10),
                                  _buildVitalItem(
                                    'eGFR',
                                    '${_mysqlHealthData!['egfr'] ?? 0}',
                                    'mL/min',
                                  ),
                                ],
                              ),
                            )
                          : const Center(
                              child: Padding(
                                padding: EdgeInsets.all(20.0),
                                child: Text('ยังไม่มีข้อมูลบันทึกของวันนี้'),
                              ),
                            ),
                    ],
                  ),
                ),
                const SizedBox(height: 25),

                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'เมนูอาหารที่แนะนำ',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    // ปุ่มกดรีเฟรช
                    ElevatedButton(
                      onPressed: () {
                        // แสดงข้อความโหลด
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('กำลังสุ่มเมนูแนะนำใหม่...'),
                            duration: Duration(seconds: 1),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );

                        // เรียกฟังก์ชันดึงข้อมูล API ใหม่อีกครั้ง
                        _initUserData();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color.fromARGB(
                          255,
                          223,
                          167,
                          89,
                        ),
                        shape: const StadiumBorder(),
                        minimumSize: const Size(80, 30),
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize
                            .min, // ให้ Row มีขนาดพอดีกับเนื้อหาด้านใน
                        children: [
                          Icon(Icons.refresh, color: Colors.black, size: 16),
                          SizedBox(width: 4),
                          Text(
                            'เปลี่ยนเมนู',
                            style: TextStyle(color: Colors.black, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 15),

                FutureBuilder<Map<String, dynamic>?>(
                  future: _recommendationFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (snapshot.hasError) {
                      return Center(
                        child: Text('เกิดข้อผิดพลาด: ${snapshot.error}'),
                      );
                    }

                    // ตรวจสอบว่ามีข้อมูลหรือไม่
                    if (!snapshot.hasData || snapshot.data!.isEmpty) {
                      return const Center(
                        child: Text(
                          'ไม่พบเมนูแนะนำ หรือยังไม่ได้บันทึกข้อมูลสุขภาพ',
                        ),
                      );
                    }

                    // ดึงข้อมูลออกมาใช้งาน
                    final result = snapshot.data!;

                    final healthSummary = result['health_summary']; // ข้อมูลโรค
                    final List<dynamic> adviceList = healthSummary != null
                        ? healthSummary['advice'] ?? []
                        : [];
                    // รายการอาหาร
                    final List<dynamic> menuList = result['data'];
                    // ข้อมูลโควตา
                    final Map<String, dynamic> remainingQuota =
                        result['remaining_quota'] ?? {};

                    // แปลงข้อมูลเป็น MenuModel
                    List<MenuModel> menus = menuList.map((m) {
                      int menuId =
                          int.tryParse(m['id'].toString()) ??
                          int.tryParse(m['menu_id'].toString()) ??
                          0;

                      return MenuModel(
                        id: menuId,
                        name: m['menu_name'] ?? m['name'] ?? 'ไม่มีชื่อเมนู',
                        calories: int.tryParse(m['calories'].toString()) ?? 0,
                        imageUrl: m['image_url'] ?? m['imageUrl'] ?? '',

                        protein:
                            double.tryParse(m['protein'].toString()) ?? 0.0,
                        fat: double.tryParse(m['fat'].toString()) ?? 0.0,
                        carbs: double.tryParse(m['carbs'].toString()) ?? 0.0,
                        fibre: double.tryParse(m['fibre'].toString()) ?? 0.0,
                        sodium: double.tryParse(m['sodium'].toString()) ?? 0.0,
                        sugar: double.tryParse(m['sugar'].toString()) ?? 0.0,
                        calcium:
                            double.tryParse(m['calcium'].toString()) ?? 0.0,
                        phos:
                            double.tryParse(m['phosphorus'].toString()) ?? 0.0,
                        magne:
                            double.tryParse(m['magnesium'].toString()) ?? 0.0,
                        potas:
                            double.tryParse(m['potassium'].toString()) ?? 0.0,
                        iron: double.tryParse(m['iron'].toString()) ?? 0.0,
                        omega3: double.tryParse(m['omega3'].toString()) ?? 0.0,
                        cholesterol:
                            double.tryParse(m['cholesterol'].toString()) ?? 0.0,
                        recommendLevel:
                            int.tryParse(m['recommend_level'].toString()) ?? 3,
                      );
                    }).toList();

                    int bestLevel = 3;
                    bool hasMultipleLevels = false;

                    if (menus.isNotEmpty) {
                      // หาค่าที่น้อยที่สุด (ดีที่สุด)
                      bestLevel = menus
                          .map((m) => m.recommendLevel)
                          .reduce((a, b) => a < b ? a : b);
                      // เช็คว่ามีระดับที่ไม่ซ้ำกันมากกว่า 1 ไหม (จริง = มีระดับผสมกัน)
                      hasMultipleLevels =
                          menus.map((m) => m.recommendLevel).toSet().length > 1;
                    }

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (adviceList.isNotEmpty)
                          Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: 20),

                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: const Color(
                                  0xFFDFB159,
                                ).withValues(alpha: 0.5),
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.05),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Theme(
                              // ใช้ Theme เพื่อลบเส้นขอบบน-ล่าง Default ของ ExpansionTile ออกให้ดูสวยงาม
                              data: Theme.of(
                                context,
                              ).copyWith(dividerColor: Colors.transparent),
                              child: ExpansionTile(
                                // สีของลูกศร
                                iconColor: const Color(0xFFDFB159),
                                collapsedIconColor: const Color(0xFFDFB159),
                                // กำหนด Shape เพื่อลบเส้นขอบ Default
                                shape: const Border(),
                                collapsedShape: const Border(),

                                // ส่วนหัวข้อ
                                title: const Row(
                                  children: [
                                    Icon(
                                      Icons.tips_and_updates_outlined,
                                      color: Color(0xFFDFB159),
                                      size: 22,
                                    ),
                                    SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        'คำแนะนำเพื่อสุขภาพสำหรับคุณ',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                          color: Colors.black87,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),

                                // ส่วนเนื้อหา
                                children: [
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      left: 16,
                                      right: 16,
                                      bottom: 16,
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        // เส้นขีดคั่นระหว่างหัวข้อกับเนื้อหา
                                        Divider(
                                          height: 1,
                                          color: const Color(
                                            0xFFDFB159,
                                          ).withValues(alpha: 0.3),
                                        ),
                                        const SizedBox(height: 10),

                                        // วนลูปแสดงรายการคำแนะนำ
                                        ...adviceList
                                            .map(
                                              (msg) => Padding(
                                                padding: const EdgeInsets.only(
                                                  bottom: 8,
                                                ),
                                                child: Row(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    const Text(
                                                      '• ',
                                                      style: TextStyle(
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        fontSize: 16,
                                                        color: Color(
                                                          0xFFDFB159,
                                                        ),
                                                      ),
                                                    ),
                                                    Expanded(
                                                      child: Text(
                                                        msg.toString(),
                                                        style: const TextStyle(
                                                          fontSize: 14,
                                                          color: Colors.black54,
                                                          height: 1.4,
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            )
                                            .toList(),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),

                        // แสดงรายการอาหาร
                        if (menus.isEmpty)
                          const Center(
                            child: Padding(
                              padding: EdgeInsets.all(20),
                              child: Text('ไม่พบเมนูที่ตรงกับเงื่อนไขสุขภาพ'),
                            ),
                          )
                        else
                          Column(
                            children: menus.map((menu) {
                              // เงื่อนไขโชว์ขอบทอง
                              bool showGoldBorder =
                                  hasMultipleLevels &&
                                  (menu.recommendLevel == bestLevel);

                              return _buildFoodItem(
                                context,
                                menu,
                                showGoldBorder,
                                () {
                                  // เมื่อกดปุ่มเพิ่มเมนูสำเร็จ โหลดข้อมูลแนะนำใหม่
                                  setState(() {
                                    _recommendationFuture =
                                        Completer<Map<String, dynamic>?>()
                                            .future;
                                  });
                                  _initUserData();
                                },
                              );
                            }).toList(),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ข้อมูลสุขภาพจากนาฬิกา
Widget _buildVitalItem(String label, String value, String unit) {
  return Container(
    width: 95,
    padding: const EdgeInsets.all(8),
    decoration: BoxDecoration(
      color: Colors.white.withValues(),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Column(
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 5),
        Text(
          value,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
        ),
        Text(unit, style: const TextStyle(fontSize: 10)),
      ],
    ),
  );
}

// Widget ย่อยสำหรับรายการอาหาร
Widget _buildFoodItem(
  BuildContext context,
  MenuModel menu,
  bool showGoldBorder,
  VoidCallback onMenuAdded,
) {
  final SelectedMenuController menuController =
      Get.find<SelectedMenuController>();

  final NotificationController notiController =
      Get.find<NotificationController>();

  return Container(
    margin: const EdgeInsets.only(bottom: 20),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: const Color(0xFFF2F2F2),
      borderRadius: BorderRadius.circular(20),
      // BoxDecoration ของกรอบการ์ดตัวนอกสุด
      border: showGoldBorder
          ? Border.all(color: const Color(0xFFDFB159), width: 2.5)
          : null,
    ),
    child: Column(
      children: [
        Stack(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(15),
              child: menu.imageUrl.isEmpty
                  ? Container(
                      height: 130,
                      width: double.infinity,
                      color: Colors.grey[300],
                      child: const Icon(
                        Icons.fastfood,
                        size: 50,
                        color: Colors.grey,
                      ),
                    )
                  : Image.network(
                      menu.imageUrl,
                      height: 130,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Container(
                        height: 130,
                        width: double.infinity,
                        color: Colors.grey[300],
                        child: const Icon(
                          Icons.fastfood,
                          size: 50,
                          color: Colors.grey,
                        ),
                      ),
                    ),
            ),
            // ป้ายบอกระดับการกรอง
            Positioned(
              top: 8,
              left: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: menu.recommendLevel == 1
                      ? Colors.green.withValues(alpha: 0.9)
                      : menu.recommendLevel == 2
                      ? Colors.orange.withValues(alpha: 0.9)
                      : Colors.redAccent.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  menu.recommendLevel ==
                          1 // โควตา สมาร์ทวอร์ช โรค
                      ? '🌟 ดีที่สุด'
                      : menu.recommendLevel ==
                            2 // โรค โควตา
                      ? '✅ ทางเลือก'
                      : '⚠️ พื้นฐาน', // ระดับที่ 3 โควตาสารอาหารวันนี้หมด แนะนำเมนูพื้นฐานที่เหมาะกับโรค
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start, // จัดให้เนื้อหาชิดซ้าย
          children: [
            // --- บรรทัดที่ 1: ชื่อเมนู ---
            Text(
              menu.name,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: Colors.black,
              ),
              maxLines: 2, // อนุญาตให้ขึ้นบรรทัดใหม่ได้ถ้าชื่อยาวเกิน 1 บรรทัด
              overflow: TextOverflow.ellipsis,
            ),

            const SizedBox(
              height: 8,
            ), // เพิ่มระยะห่างระหว่างชื่อเมนูและปุ่มด้านล่าง
            // --- บรรทัดที่ 2: แคลอรี และ ปุ่มต่างๆ ---
            Row(
              mainAxisAlignment:
                  MainAxisAlignment.spaceBetween, // แยกแคลอรีไว้ซ้าย ปุ่มไว้ขวา
              children: [
                Text('${menu.calories} kcal'),

                // กลุ่มปุ่มกด
                Row(
                  children: [
                    ElevatedButton(
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => MenuDetail(menu: menu),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color.fromARGB(
                          255,
                          223,
                          167,
                          89,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        minimumSize: const Size(0, 30),
                      ),
                      child: const Text(
                        'รายละเอียด',
                        style: TextStyle(fontSize: 10, color: Colors.white),
                      ),
                    ),
                    const SizedBox(width: 5),
                    IconButton(
                      icon: const Icon(Icons.add_circle_outline, size: 28),
                      onPressed: () async {
                        String userId = menuController.userId.value;
                        print(
                          "🚀 กำลังส่งข้อมูล: UserID=$userId, MenuID=${menu.id}",
                        );

                        if (userId.isEmpty) {
                          Get.snackbar(
                            'แจ้งเตือน',
                            'ไม่พบรหัสผู้ใช้ กรุณาเข้าสู่ระบบใหม่',
                          );
                          return;
                        }

                        if (menu.id == 0) {
                          Get.snackbar(
                            'แจ้งเตือน',
                            'ข้อมูลเมนูไม่ถูกต้อง (ID=0)',
                          );
                          return;
                        }

                        // ส่งข้อมูลไปบันทึกใน MySQL API
                        final response = await ApiService.manageDailyMenu(
                          userId,
                          menu.id,
                          "add",
                        );

                        if (response['status'] == 'success') {
                          // บันทึกสำเร็จ ค่อยอัปเดต UI ผ่าน Controller
                          menuController.addMenu(menu);

                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'เพิ่ม ${menu.name} ลงในรายการวันนี้แล้ว',
                                style: const TextStyle(color: Colors.white),
                              ),
                              backgroundColor: Colors.green,
                              behavior: SnackBarBehavior.floating,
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

                          onMenuAdded();
                        } else {
                          Get.snackbar('ผิดพลาด', 'ไม่สามารถบันทึกข้อมูลได้');
                        }
                      },
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ],
    ),
  );
}
