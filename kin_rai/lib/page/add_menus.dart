import 'package:flutter/material.dart';
import 'package:kin_rai/models/menu_model.dart';
import 'package:kin_rai/page/menu_detail.dart';
import 'package:get/get.dart';
import 'package:kin_rai/models/menu_controller.dart';
import 'package:kin_rai/page/add_custom_menu.dart';
import 'package:kin_rai/services/api_service.dart';
import 'package:kin_rai/models/notification_controller.dart';
import 'package:kin_rai/page/noti_page.dart';

class AddMenus extends StatefulWidget {
  const AddMenus({super.key});

  @override
  State<AddMenus> createState() => _AddMenusState();
}

class _AddMenusState extends State<AddMenus> {
  final SelectedMenuController menuController = Get.put(
    SelectedMenuController(),
  );
  final NotificationController notiController = Get.put(
    NotificationController(),
  );
  late Future<List<MenuModel>> _menuFuture;

  String _searchQuery = '';

  // เพื่อใช้ควบคุมการลบข้อความในช่องพิมพ์
  final TextEditingController _searchController = TextEditingController();

  final ScrollController _scrollController = ScrollController();
  bool _showBackToTopButton = false;

  @override
  void initState() {
    super.initState();
    _menuFuture = ApiService.getAllMenus();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      menuController.fetchDailyMenus();
    });

    _scrollController.addListener(() {
      if (_scrollController.offset >= 300) {
        if (!_showBackToTopButton) {
          setState(() {
            _showBackToTopButton = true;
          });
        }
      } else {
        if (_showBackToTopButton) {
          setState(() {
            _showBackToTopButton = false;
          });
        }
      }
    });
  }

  // คืนหน่วยความจำ
  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    bool isSearching = _searchQuery.trim().isNotEmpty;

    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 245, 229, 206),
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 235, 204, 160),
        elevation: 0,
        title: Container(
          height: 40,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
          child: TextField(
            // ผูก Controller เข้ากับ TextField
            controller: _searchController,
            onChanged: (value) {
              setState(() {
                _searchQuery = value;
              });
            },
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search, color: Colors.grey),
              suffixIcon: isSearching
                  ? IconButton(
                      icon: const Icon(
                        Icons.clear,
                        color: Colors.grey,
                        size: 20,
                      ),
                      onPressed: () {
                        // เคลียร์ข้อความในช่องพิมพ์และในตัวแปร
                        setState(() {
                          _searchController.clear();
                          _searchQuery = '';
                        });
                        FocusScope.of(context).unfocus(); // ซ่อนคีย์บอร์ด
                      },
                    )
                  : null,
              hintText: "ค้นหาเมนูอาหาร...",
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 10),
            ),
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
      body: SingleChildScrollView(
        controller: _scrollController,
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isSearching) ...[
              const SizedBox(height: 5),
              const Text(
                "รายการเมนูอาหารของคุณวันนี้",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              Obx(() {
                final items = menuController.selectedMenus;
                return Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: items.isEmpty
                      ? const SizedBox(
                          height: 80,
                          child: Center(
                            child: Text(
                              "ยังไม่มีรายการอาหาร",
                              style: TextStyle(color: Colors.grey),
                            ),
                          ),
                        )
                      : Column(
                          children: items.map((item) {
                            return ListTile(
                              leading: item.imageUrl.isEmpty
                                  ? const Icon(Icons.fastfood, size: 40)
                                  : item.imageUrl.startsWith('assets/')
                                  ? Image.asset(item.imageUrl, width: 50)
                                  : Image.network(
                                      item.imageUrl,
                                      width: 50,
                                      errorBuilder: (c, e, s) =>
                                          const Icon(Icons.fastfood),
                                    ),
                              title: Text(
                                item.name,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Text('${item.calories} kcal'),
                              trailing: IconButton(
                                icon: const Icon(
                                  Icons.remove_circle_outline,
                                  color: Colors.red,
                                ),
                                onPressed: () async {
                                  String userId = menuController.userId.value;

                                  if (userId.isEmpty) {
                                    Get.snackbar('Error', 'ไม่พบรหัสผู้ใช้');
                                    return;
                                  }
                                  final response =
                                      await ApiService.manageDailyMenu(
                                        userId,
                                        item.id,
                                        "remove",
                                      );

                                  if (response['status'] == 'success') {
                                    menuController.removeMenu(item);

                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'นำ ${item.name} ออกจากรายการแล้ว',
                                          style: const TextStyle(
                                            color: Colors.white,
                                          ),
                                        ),
                                        backgroundColor: Colors.orange,
                                        behavior: SnackBarBehavior.floating,
                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                        ),
                                        margin: const EdgeInsets.all(10),
                                        duration: const Duration(seconds: 2),
                                      ),
                                    );

                                    if (response['remaining_quota'] != null) {
                                      print("🔻 โควตาที่เหลือ (หลังลบเมนู) 🔻");
                                      Map<String, dynamic> quota =
                                          response['remaining_quota'];
                                      quota.forEach((key, value) {
                                        print("   - $key: $value");
                                      });
                                    }

                                    Future.delayed(
                                      const Duration(milliseconds: 300),
                                      () {
                                        menuController.fetchDailyMenus();
                                      },
                                    );
                                  }
                                },
                              ),
                            );
                          }).toList(),
                        ),
                );
              }),
              const SizedBox(height: 25),
            ],

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  isSearching
                      ? "ผลการค้นหา '$_searchQuery'"
                      : "เมนูอาหารทั้งหมด",
                  style: const TextStyle(
                    color: Colors.black,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (!isSearching)
                  GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const AddCustomMenu(),
                        ),
                      ).then((isSuccess) {
                        setState(() {
                          _searchController.clear(); //ล้างคำค้นหาตอบกลับมา
                          _searchQuery = '';

                          // ส่งมาจากหน้า Add_custom_menu
                          if (isSuccess == true) {
                            _menuFuture = ApiService.getAllMenus();
                          }
                        });
                      });
                    },
                    child: const Text(
                      "ไม่พบเมนูที่ต้องการ ?",
                      style: TextStyle(
                        color: Color.fromARGB(255, 79, 62, 62),
                        fontSize: 12,
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 15),

            FutureBuilder<List<MenuModel>>(
              future: _menuFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(
                    child: Text('เกิดข้อผิดพลาด: ${snapshot.error}'),
                  );
                }

                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return const Center(child: Text('ไม่มีเมนูอาหารในระบบ'));
                }

                final menus = snapshot.data!;
                String currentUserId =
                    menuController.userId.value; // ดึง user_id
                print(currentUserId);

                final filteredMenus = menus.where((menu) {
                  // เช็คว่าเมนูอนุมัติ หรือ user_id ได้สร้างไหม
                  bool isVisible =
                      (menu.status == 'approved') ||
                      (menu.createdBy == currentUserId);
                  // เช็คคำค้นหา
                  bool matchSearch = menu.name.toLowerCase().contains(
                    _searchQuery.toLowerCase(),
                  );

                  return isVisible && matchSearch;
                }).toList();

                print("====================================");
                print(
                  "🍽️ รายชื่อเมนูที่กำลังแสดงทั้งหมด (${filteredMenus.length} เมนู):",
                );
                for (var m in filteredMenus) {
                  print(" - ${m.name}");
                }
                print("====================================");

                if (filteredMenus.isEmpty) {
                  return Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(30.0),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.search_off,
                          size: 50,
                          color: Colors.grey,
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'ไม่พบเมนูที่คุณค้นหา',
                          style: TextStyle(color: Colors.black54, fontSize: 16),
                        ),
                        const SizedBox(height: 20),

                        // ปุ่ม "เพิ่มเมนูเอง"
                        ElevatedButton.icon(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const AddCustomMenu(),
                              ),
                            ).then((isSuccess) {
                              // เพื่อล้างคำค้นหาเมื่อกลับมา
                              setState(() {
                                _searchController.clear();
                                _searchQuery = '';

                                // ส่งมาจากหน้า Add_custom_menu
                                if (isSuccess == true) {
                                  _menuFuture = ApiService.getAllMenus();
                                }
                              });
                            });
                          },
                          icon: const Icon(Icons.add, color: Colors.white),
                          label: const Text(
                            'เพิ่มเมนูนี้ด้วยตัวเอง',
                            style: TextStyle(color: Colors.white),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color.fromARGB(
                              255,
                              223,
                              167,
                              89,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 10,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return Column(
                  children: filteredMenus.map((menu) {
                    return _buildFoodItem(menu);
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
      floatingActionButton: _showBackToTopButton
          ? FloatingActionButton(
              onPressed: () {
                // คำสั่งเลื่อนกลับไปบนสุดพร้อมอนิเมชัน
                _scrollController.animateTo(
                  0,
                  duration: const Duration(milliseconds: 500),
                  curve: Curves.easeInOut,
                );
              },
              backgroundColor: const Color.fromARGB(
                255,
                223,
                167,
                89,
              ), // สีเดียวกับปุ่มอื่นๆ
              child: const Icon(Icons.arrow_upward, color: Colors.white),
            )
          : null, // ถ้าไม่ได้เลื่อนลงมา ไม่ต้องแสดงปุ่ม
    );
  }

  Widget _buildFoodItem(MenuModel menu) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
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
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      menu.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text('${menu.calories} kcal'),
                  ],
                ),
              ),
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
                      backgroundColor: const Color.fromARGB(255, 223, 167, 89),
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      minimumSize: const Size(0, 30),
                      shape: const StadiumBorder(),
                    ),
                    child: const Text(
                      'รายละเอียด',
                      style: TextStyle(fontSize: 10, color: Colors.white),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: const Icon(
                      Icons.add_circle_outline,
                      size: 30,
                      color: Colors.black87,
                    ),
                    onPressed: () async {
                      String userId = menuController.userId.value;

                      if (userId.isEmpty) {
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

                      final response = await ApiService.manageDailyMenu(
                        userId,
                        menu.id,
                        "add",
                      );

                      if (response['status'] == 'success') {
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
    );
  }
}
