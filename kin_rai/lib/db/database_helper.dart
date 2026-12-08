import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/health_model.dart';
import 'package:intl/intl.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('health.db');
    return _database!;
  }

  Future<HealthData?> getLatestHealthData() async {
    final db = await database;
    // ดึงข้อมูลโดยเรียงจาก id ล่าสุด (ใหม่ไปเก่า) และเอาแค่ 1 แถว
    final List<Map<String, dynamic>> maps = await db.query(
      'health_data',
      orderBy: 'id DESC',
      limit: 1,
    );

    if (maps.isNotEmpty) {
      return HealthData.fromMap(maps.first); // แปลง Map เป็น Object HealthData
    }
    return null; // ถ้ายังไม่มีข้อมูลใน DB
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath(); // ขอพื้นที่เก็บไฟล์ฐานข้อมูล
    final path = join(dbPath, filePath);

    final db = await openDatabase(path, version: 1);
    await _createTables(db);
    return db;
  }

  Future<void> _createTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS health_data (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        heart_rate REAL,
        sleep REAL,
        hrv REAL,
        calories REAL,
        record_time TEXT
      )
    ''');
  }

  Future<int> insertHealthData(HealthData data) async {
    final db = await database;
    return await db.insert(
      'health_data',
      data.toMap(),
      // หากมีข้อมูลที่ ID ตรงกัน หรือเงื่อนไขตรงกันให้ทับของเดิม
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Map<String, dynamic>>> getAll() async {
    final db = await database;
    return await db.query('health_data');
  }

  Future<bool> isConsecutiveLow(String field, double threshold) async {
    final db = await instance.database;
    // ดึงข้อมูล 3 วันล่าสุด
    try {
      final result = await db.query(
        'health_data',
        orderBy: 'record_time DESC',
        limit: 3,
      );

      if (result.length < 3) return false;

      // เช็คว่าทุกวัน (ใน 3 วันล่าสุด) ต่ำกว่าเกณฑ์หรือไม่ ใช่ คืนค่า true
      return result.every((row) {
        double value = double.tryParse(row[field].toString()) ?? 0.0;
        return value < threshold;
      });
    } catch (e) {
      print("📍 SQLite Error: $e");
      return false;
    }
  }

  // ดึงข้อมูลจาก smartwatch หรือยัง
  Future<bool> hasDataForDate(String dateStr) async {
    final db = await database;
    // ใช้ DATE(record_time) เพื่อดึงเฉพาะวันที่มาเทียบ
    final List<Map<String, dynamic>> result = await db.query(
      'health_data',
      where: "DATE(record_time) = ?",
      whereArgs: [dateStr],
    );
    return result.isNotEmpty;
  }

  // ฟังก์ชันหาค่าเฉลี่ยสุขภาพในสัปดาห์ปัจจุบัน
  Future<Map<String, dynamic>?> getWeeklyHealthSummary() async {
    final db = await instance.database;

    final now = DateTime.now();
    final firstDayOfWeek = now.subtract(Duration(days: now.weekday - 1));
    final lastDayOfWeek = firstDayOfWeek.add(const Duration(days: 6));

    final dateFormat = DateFormat('yyyy-MM-dd');
    final startStr = dateFormat.format(firstDayOfWeek);
    final endStr = dateFormat.format(lastDayOfWeek);

    final List<Map<String, dynamic>> result = await db.rawQuery(
      '''
      SELECT 
        AVG(calories) AS avg_calories, 
        AVG(sleep) AS avg_sleep,
        AVG(CAST(heart_rate AS REAL)) as avg_heart_rate,
        AVG(CAST(hrv AS REAL)) as avg_hrv
      FROM health_data
      WHERE DATE(record_time) BETWEEN ? AND ?
    ''',
      [startStr, endStr],
    );

    if (result.isNotEmpty && result.first['avg_calories'] != null) {
      return {
        'avg_calories': (result.first['avg_calories'] as num).round(),
        'avg_sleep': (result.first['avg_sleep'] as num).toDouble(),
        'avg_heart_rate': (result.first['avg_heart_rate'] as num).round(),
        'avg_hrv': (result.first['avg_hrv'] as num).round(),
      };
    }

    // คืนค่าเริ่มต้นถ้าสัปดาห์นี้ยังไม่มีข้อมูล
    return {
      'avg_calories': 0,
      'avg_sleep': 0,
      'avg_heart_rate': 0,
      'avg_hrv': 0,
    };
  }
}
