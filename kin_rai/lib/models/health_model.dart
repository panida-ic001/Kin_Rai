import 'package:flutter/material.dart';

class HealthData {
  final int? id;
  final double heartRate;
  final double sleep;

  final double hrv;
  final double calories;
  final DateTime recordTime;

  HealthData({
    this.id,
    required this.heartRate,
    required this.sleep,

    required this.hrv,
    required this.calories,
    required this.recordTime,
  });

  // ข้อมูลในแอป เป็น MAP ส่งไป SQLite
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'heart_rate': heartRate,
      'sleep': sleep,
      'hrv': hrv,
      'calories': calories,
      'record_time': recordTime.toIso8601String(),
    };
  }

  // แปลงข้อมูลที่ดึงจาก SQLite เป็น object
  factory HealthData.fromMap(Map<String, dynamic> map) {
    return HealthData(
      id: map['id'],
      heartRate: map['heart_rate'],
      sleep: map['sleep'],
      hrv: map['hrv'],
      calories: map['calories'],
      recordTime: DateTime.parse(map['record_time']),
    );
  }

  // รับค่าการนอน (นาที) แล้วแปลง
  String get sleepDuration {
    if (sleep == null) return "0";
    int h = sleep!.toInt() ~/ 60;
    int m = sleep!.toInt() % 60;
    return "${h}h ${m}m";
  }

  String get caloriesDuration {
    if (calories == null) return "0";
    int c = calories!.toInt();
    return "${c}";
  }

  String get heartRateDuration {
    if (heartRate == null) return "0";
    int h = heartRate!.toInt();
    return "${h}";
  }

  String get hrvDuration {
    if (hrv == null) return "0";
    int h = hrv!.toInt();
    return "${h}";
  }
}
