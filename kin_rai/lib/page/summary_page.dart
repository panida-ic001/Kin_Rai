import 'package:flutter/material.dart';
import 'package:kin_rai/db/database_helper.dart';
import 'package:kin_rai/services/api_service.dart';
import 'package:get/get.dart'; // ใช้เพื่อดึง userId
import 'package:kin_rai/models/menu_controller.dart'; // Controller ที่เก็บ userId
import 'package:fl_chart/fl_chart.dart';
import 'package:kin_rai/models/notification_controller.dart';
import 'package:kin_rai/page/noti_page.dart';

class SummaryPage extends StatefulWidget {
  const SummaryPage({super.key});

  @override
  State<SummaryPage> createState() => _SummaryPageState();
}

class _SummaryPageState extends State<SummaryPage> {
  final SelectedMenuController menuController = Get.put(
    SelectedMenuController(),
  );

  final NotificationController notiController = Get.put(
    NotificationController(),
  );

  String _formatSleepTime(double inputMinutes) {
    if (inputMinutes <= 0) return '0 h 0 m';

    // แปลงเป็นนาที
    int totalMinutes = inputMinutes.round();

    // หาจำนวนชั่วโมง
    int h = totalMinutes ~/ 60;

    // คำนวนหาเศษ
    int m = totalMinutes % 60;

    if (h > 0 && m > 0) {
      return '${h}h ${m}m';
    } else if (h > 0) {
      return '${h}h';
    } else {
      return '${m}m';
    }
  }

  int _selectedTab = 0;

  // ข้อมูลสุขภาพจาก Smartwatch รายวัน
  String _heartRate = '0';
  String _sleep = '0';
  String _hrv = '0';
  String _burnedCals = '0';

  // ข้อมูลโภชนาการ รายวัน
  int _consumedCal = 0;
  int _targetCal = 2000; // ค่าเริ่มต้น
  double _protein = 0;
  double _carb = 0;
  double _fat = 0;
  double _fiber = 0;
  double _sugar = 0;
  double _sodium = 0;

  // ข้อมูลโภชนาการ รายสัปดาห์
  List<FlSpot> _weeklySpots = List.generate(
    7,
    (index) => FlSpot(index.toDouble(), 0),
  );
  int _avgWeeklyCal = 0;
  int _overCalDays = 0;

  // ข้อมูลสุขภาพเฉลี่ยรายสัปดาห์
  String _avgHeartRate = '0';
  String _avgHrv = '0';
  String _avgBurnedCals = '0';
  String _avgSleep = '0';

  bool _isLoading = true;

  Worker? _menuWorker;

  @override
  void initState() {
    super.initState();
    _loadAllData();

    _menuWorker = ever(menuController.selectedMenus, (_) {
      if (mounted) {
        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted) {
            _loadAllData();
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _menuWorker?.dispose();
    super.dispose();
  }

  Future<void> _loadAllData() async {
    await menuController.loadUserId();
    String userId = menuController.userId.value;
    // ----- รายวัน ----------
    // ดึงข้อมูล Smartwatch (SQLite)
    final healthData = await DatabaseHelper.instance.getLatestHealthData();
    // ดึงข้อมูลการกินวันนี้ (MySQL)
    final nutritionData = await ApiService.getDailyNutrition(userId);

    // ----- รายสัปดาห์ ----------
    // ดึงข้อมูลการกิน 7 วันล่าสุดจาก (MySQL)
    final weeklyNutriData = await ApiService.getWeeklyNutrition(userId);

    // ดึงข้อมูลสุขภาพเฉลี่ย 7 วันจาก SQLite
    final weeklyHealthData = await DatabaseHelper.instance
        .getWeeklyHealthSummary();

    if (mounted) {
      setState(() {
        // ------------- updrate per day ---------------
        // อัปเดตข้อมูล Smartwatch
        if (healthData != null) {
          _heartRate = double.parse(
            healthData.heartRateDuration,
          ).round().toString();
          _burnedCals = double.parse(
            healthData.caloriesDuration,
          ).round().toString();
          _hrv = healthData.hrvDuration;
          _sleep = healthData.sleepDuration;
        }

        // อัปเดตข้อมูลการกิน
        if (nutritionData != null) {
          _targetCal = int.parse(nutritionData['target_cal'].toString());
          _consumedCal = int.parse(nutritionData['consumed_cal'].toString());
          _protein = double.parse(nutritionData['protein'].toString());
          _carb = double.parse(nutritionData['carbs'].toString());
          _fat = double.parse(nutritionData['fat'].toString());
          _fiber = double.parse(nutritionData['fibre'].toString());
          _sugar = double.parse(nutritionData['sugar'].toString());
          _sodium = double.parse(nutritionData['sodium'].toString());
        }

        // --------------updrate per week----------------
        if (weeklyNutriData != null) {
          _avgWeeklyCal = int.parse(weeklyNutriData['avg_cal'].toString());
          _overCalDays = int.parse(weeklyNutriData['over_days'].toString());

          // แปลงข้อมูลแคลอรี่แต่ละวัน (จ.-อา.) เป็นจุดบนกราฟ
          List<dynamic> dailyCals = weeklyNutriData['daily_cals'];
          _weeklySpots = List.generate(7, (index) {
            return FlSpot(
              index.toDouble(),
              double.parse(dailyCals[index].toString()),
            );
          });
        }

        if (weeklyHealthData != null) {
          _avgHeartRate =
              double.tryParse(
                weeklyHealthData['avg_heart_rate']?.toString() ?? '0',
              )?.round().toString() ??
              '0';
          _avgHrv =
              double.tryParse(
                weeklyHealthData['avg_hrv']?.toString() ?? '0',
              )?.round().toString() ??
              '0';
          _avgBurnedCals =
              double.tryParse(
                weeklyHealthData['avg_calories']?.toString() ?? '0',
              )?.round().toString() ??
              '0';

          double weeklySleep =
              double.tryParse(
                weeklyHealthData['avg_sleep']?.toString() ?? '0',
              ) ??
              0;
          _avgSleep = _formatSleepTime(weeklySleep);
        }

        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // คำนวณ % แคลอรี่
    double calProgress = _targetCal > 0 ? (_consumedCal / _targetCal) : 0;
    if (calProgress > 1.0) calProgress = 1.0;

    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 245, 229, 206),
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 235, 204, 160),
        elevation: 0,

        title: const Text(
          'สรุป',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
        actions: [
          Obx(() {
            int unread = notiController.unreadCount;
            return Badge(
              isLabelVisible: unread > 0,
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
                  Get.to(() => const NotiPage());
                },
              ),
            );
          }),
          const SizedBox(width: 10),
        ],
      ),
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 10,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const SizedBox(width: 48),

                        // ปุ่ม รายวัน/รายสัปดาห์
                        Container(
                          decoration: BoxDecoration(
                            color: const Color.fromARGB(255, 228, 192, 141),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _buildTabButton('รายวัน', 0),
                              _buildTabButton('รายสัปดาห์', 1),
                            ],
                          ),
                        ),
                        const SizedBox(width: 30),
                        // ปุ่ม Refresh
                        // IconButton(
                        //   onPressed: _loadAllData,
                        //   icon: const Icon(
                        //     Icons.refresh,
                        //     size: 28,
                        //     color: Colors.black87,
                        //   ),
                        // ),
                      ],
                    ),
                    const SizedBox(height: 30),

                    if (_selectedTab == 0)
                      _buildDailySummary()
                    else
                      _buildWeeklySummary(),
                  ],
                ),
              ),
      ),
    );
  }

  // "รายวัน"
  Widget _buildDailySummary() {
    double calProgress = _targetCal > 0 ? (_consumedCal / _targetCal) : 0;
    if (calProgress > 1.0) calProgress = 1.0;

    return Column(
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            SizedBox(
              width: 180,
              height: 180,
              child: CircularProgressIndicator(
                value: calProgress,
                strokeWidth: 20,
                backgroundColor: const Color.fromARGB(255, 241, 208, 162),
                color: _consumedCal > _targetCal
                    ? Colors.red
                    : const Color.fromARGB(255, 223, 167, 89),
                strokeCap: StrokeCap.round,
              ),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$_consumedCal',
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '/ $_targetCal kcal',
                  style: const TextStyle(
                    fontSize: 14,
                    color: Color.fromARGB(255, 84, 83, 83),
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 30),
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 3,
          childAspectRatio: 1.4,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          children: [
            _buildNutrientCard('Protein', '${_protein.round()} g'),
            _buildNutrientCard('Carb', '${_carb.round()} g'),
            _buildNutrientCard('Fat', '${_fat.round()} g'),
            _buildNutrientCard('Fiber', '${_fiber.round()} g'),
            _buildNutrientCard('Sugar', '${_sugar.round()} g'),
            _buildNutrientCard('Sodium', '${_sodium.round()} mg'),
          ],
        ),
        const SizedBox(height: 30),
        Align(
          alignment: Alignment.centerLeft,
          child: const Text(
            'ข้อมูลสุขภาพ (Smartwatch)',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 10),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color.fromARGB(255, 241, 208, 162),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildHealthItem(Icons.monitor_heart, '$_hrv ms', 'HRV'),
                  _buildHealthItem(
                    Icons.favorite,
                    '$_heartRate bpm',
                    'Heart Rate',
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildHealthItem(
                    Icons.local_fire_department,
                    '$_burnedCals kcal',
                    'Calories',
                  ),
                  _buildHealthItem(Icons.nights_stay, _sleep, 'Sleep'),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  // "รายสัปดาห์"

  // ฟังก์ชันสำหรับหาชื่อวัน(จ. - อา.)
  String _getFixedDayName(int index, DateTime firstDayOfWeek) {
    const weekDays = ['จ.', 'อ.', 'พ.', 'พฤ.', 'ศ.', 'ส.', 'อา.'];
    if (index >= 0 && index < weekDays.length) {
      // เอาวันจันทร์ตั้ง แล้วบวกจำนวนวันตาม index (0-6)
      final currentDate = firstDayOfWeek.add(Duration(days: index));

      return '${weekDays[index]}\n${currentDate.day}';
    }
    return '';
  }

  Widget _buildWeeklySummary() {
    final now = DateTime.now();

    // หาวันจันทร์ของสัปดาห์นี้ (weekday: 1 คือจันทร์, 7 คืออาทิตย์)
    final firstDayOfWeek = now.subtract(Duration(days: now.weekday - 1));
    final lastDayOfWeek = firstDayOfWeek.add(const Duration(days: 6));

    // รายชื่อเดือนภาษาไทยย่อ
    const monthNames = [
      '',
      'ม.ค.',
      'ก.พ.',
      'มี.ค.',
      'เม.ย.',
      'พ.ค.',
      'มิ.ย.',
      'ก.ค.',
      'ส.ค.',
      'ก.ย.',
      'ต.ค.',
      'พ.ย.',
      'ธ.ค.',
    ];

    String dateRangeText =
        '${firstDayOfWeek.day} ${monthNames[firstDayOfWeek.month]} - ${lastDayOfWeek.day} ${monthNames[lastDayOfWeek.month]}';

    return Column(
      children: [
        // กรอบแสดงวันที่สัปดาห์ปัจจุบัน
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 8),
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFFDFB159), width: 2),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            dateRangeText,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color.fromARGB(255, 100, 70, 20),
            ),
          ),
        ),
        const SizedBox(height: 10),

        // กราฟ
        Container(
          height: 250,
          width: double.infinity,
          padding: const EdgeInsets.only(right: 20, top: 20),
          child: LineChart(
            LineChartData(
              minX: 0,
              maxX: 6,
              minY: 0,
              maxY: 2900,
              gridData: const FlGridData(show: false),
              titlesData: FlTitlesData(
                show: true,
                topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 45,
                    getTitlesWidget: (value, meta) {
                      final index = value.toInt();
                      if (index < 0 || index > 6)
                        return const SizedBox.shrink();
                      return SideTitleWidget(
                        meta: meta,
                        space: 8,
                        child: Text(
                          // ส่ง firstDayOfWeek เข้าไปคำนวณด้วย
                          _getFixedDayName(index, firstDayOfWeek),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.black,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (value, meta) {
                      if (value == 0 ||
                          value == 500 ||
                          value == 1000 ||
                          value == 1500 ||
                          value == 2000 ||
                          value == 2500) {
                        return Container(
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 5),
                          child: Text(
                            '${value.toInt()}',

                            textAlign: TextAlign.right,
                            style: const TextStyle(
                              fontSize: 10,
                              color: Colors.black,
                            ),
                          ),
                        );
                      }
                      return const SizedBox.shrink();
                    },
                    reservedSize: 40,
                  ),
                ),
              ),
              borderData: FlBorderData(
                show: true,
                border: const Border(
                  bottom: BorderSide(color: Colors.black, width: 2),
                  left: BorderSide(color: Colors.black, width: 2),
                  right: BorderSide(color: Colors.transparent),
                  top: BorderSide(color: Colors.transparent),
                ),
              ),
              lineBarsData: [
                LineChartBarData(
                  spots: _weeklySpots,
                  isCurved: false,
                  color: Colors.black87,
                  barWidth: 1.5,
                  dotData: FlDotData(
                    show: true,
                    getDotPainter: (spot, percent, barData, index) {
                      // เช็คว่าแคลอรี่ในจุดนั้นเกินเป้าหมายหรือไม่
                      bool isOverTarget = spot.y > _targetCal;
                      return FlDotCirclePainter(
                        radius: 3.5,
                        color: isOverTarget ? Colors.red : Colors.white,
                        strokeWidth: 2,
                        strokeColor: Colors.grey,
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),

        // ส่วนสรุปค่าเฉลี่ยด้านล่าง
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: _buildWeeklyStatBox(
                'ค่าเฉลี่ยของแคลอรี่',
                '$_avgWeeklyCal kcal',
              ),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: _buildWeeklyStatBox(
                'จำนวนวันที่แคลอรี่เกิน',
                '$_overCalDays วัน',
              ),
            ),
          ],
        ),
        const SizedBox(height: 30),

        Align(
          alignment: Alignment.centerLeft,
          child: const Text(
            'ข้อมูลสุขภาพเฉลี่ยต่อสัปดาห์',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color.fromARGB(255, 241, 208, 162),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildHealthItem(Icons.monitor_heart, '$_avgHrv ms', 'HRV'),
                  _buildHealthItem(
                    Icons.favorite,
                    '$_avgHeartRate bpm',
                    'Heart Rate',
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildHealthItem(
                    Icons.local_fire_department,
                    '$_avgBurnedCals kcal',
                    'Calories',
                  ),
                  _buildHealthItem(Icons.nights_stay, _avgSleep, 'Sleep'),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 20),
      ],
    );
  }

  // Widget กล่องข้อมูลเฉลี่ย (รายสัปดาห์)
  Widget _buildWeeklyStatBox(String title, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 15),
      decoration: BoxDecoration(
        color: const Color.fromARGB(255, 241, 208, 162),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  // Widget ปุ่ม Toggle รายวัน-สัปดาห์
  Widget _buildTabButton(String text, int index) {
    bool isSelected = _selectedTab == index;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedTab = index;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFDFB159) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          text,
          style: TextStyle(
            color: Colors.black,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
      ),
    );
  }

  // แสดงค่าสารอาหารต่างๆ
  Widget _buildNutrientCard(String label, String value) {
    return Container(
      decoration: BoxDecoration(
        color: const Color.fromARGB(255, 241, 208, 162),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildHealthItem(IconData icon, String value, String label) {
    return SizedBox(
      width: 120,
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 30, color: Colors.black87),
              const SizedBox(width: 8),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),

          Text(
            label,
            style: const TextStyle(fontSize: 12, color: Colors.black54),
          ),
        ],
      ),
    );
  }
}
