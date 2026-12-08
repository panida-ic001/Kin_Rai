import 'package:flutter/material.dart';
import 'package:kin_rai/page/add_menus.dart';
import 'package:kin_rai/services/auth_wrapper.dart';
import 'services/background_service.dart';
import 'page/homepage.dart';
import 'page/login.dart';
import 'page/summary_page.dart';
import 'package:get/get.dart';
import 'package:kin_rai/page/setting_page.dart';

void main() async {
  // บอก Flutter ให้รอตั้งค่าระบบหลังบ้านให้เสร็จก่อน
  WidgetsFlutterBinding.ensureInitialized();
  // ปลุกระบบ Background Service ให้คอยดึงข้อมูล Fitbit
  await BackgroundService.init();
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // ใช้ Get เพราะใช้ GetX
    return GetMaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(primarySwatch: Colors.grey),
      home: const AuthWrapper(), // ไปถามว่า login ยังก่อนไปหน้า login หรือ home
    );
  }
}

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _selectedIndex = 0;

  // หน้า
  final List<Widget> _pages = [
    const Homepage(),
    const AddMenus(),
    const SummaryPage(),
    const SettingsPage(),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        // ใช้ IndexedStack เพื่อรักษาสถานะหน้าจอเวลาสลับไปมา
        index: _selectedIndex,
        children: _pages,
      ),
      bottomNavigationBar: BottomNavigationBar(
        type: BottomNavigationBarType.fixed,
        backgroundColor: const Color.fromARGB(255, 235, 204, 160),
        selectedItemColor: Colors.black,
        unselectedItemColor: Colors.black54,
        currentIndex: _selectedIndex,
        onTap: _onItemTapped,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'หน้าหลัก'),
          BottomNavigationBarItem(
            icon: Icon(Icons.fastfood),
            label: 'เพิ่มเมนู',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.bar_chart), label: 'สรุป'),
          BottomNavigationBarItem(icon: Icon(Icons.settings), label: 'ตั้งค่า'),
        ],
      ),
    );
  }
}
