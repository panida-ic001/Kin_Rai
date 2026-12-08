import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:kin_rai/models/menu_controller.dart';
import 'package:kin_rai/services/api_service.dart';

class EditProfilePage extends StatefulWidget {
  final Map<String, dynamic> userData; // รับข้อมูลเดิมมาโชว์ในช่องกรอก

  const EditProfilePage({super.key, required this.userData});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _nameCtrl;
  late TextEditingController _ageCtrl;
  late TextEditingController _heightCtrl;
  late TextEditingController _weightCtrl;

  String? _selectedGender;
  double? _selectedActivity;

  // Map ค่า Activity
  final Map<String, double> activityValues = {
    'ไม่ได้ออกกำลังกาย': 1.2,
    'อาทิตย์ละ 1-3 วัน': 1.375,
    'อาทิตย์ละ 3-5 วัน': 1.55,
    'อาทิตย์ละ 6-7 วัน': 1.725,
    'ทุกเช้า-เย็น': 1.9,
  };

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    // นำข้อมูลเก่ามาใส่ในช่องกรอก
    _nameCtrl = TextEditingController(
      text: widget.userData['name']?.toString() ?? '',
    );
    _ageCtrl = TextEditingController(
      text: widget.userData['age']?.toString() ?? '',
    );
    _heightCtrl = TextEditingController(
      text: widget.userData['height']?.toString() ?? '',
    );
    _weightCtrl = TextEditingController(
      text: widget.userData['weight']?.toString() ?? '',
    );

    String? rawGender = widget.userData['gender']?.toString();
    print("👉👉👉 ค่าเพศที่ดึงมาจากฐานข้อมูลคือ: '$rawGender'");

    // ทำให้เป็นตัวพิมพ์เล็กทั้งหมด และตัดช่องว่างทิ้ง
    String? dbGender = rawGender?.trim().toLowerCase();

    // ดักจับให้ครอบคลุมทั้งไทยและอังกฤษ
    if (dbGender == 'หญิง') {
      _selectedGender = 'หญิง'; // เซ็ตให้ตรงกับ items ใน Dropdown
    } else if (dbGender == 'ชาย') {
      _selectedGender = 'ชาย';
    } else {
      _selectedGender = 'ชาย'; // ค่า Default
    }

    // ดึงค่า activity เดิมมาตั้งค่าให้ Dropdown
    double currentActivity =
        double.tryParse(
          widget.userData['exercise_frequency']?.toString() ?? '1.2',
        ) ??
        1.2;
    // หาค่าที่ใกล้เคียงใน Map ที่สุด (เผื่อทศนิยมเพี้ยน)
    if (currentActivity >= 1.9)
      _selectedActivity = 1.9;
    else if (currentActivity >= 1.725)
      _selectedActivity = 1.725;
    else if (currentActivity >= 1.55)
      _selectedActivity = 1.55;
    else if (currentActivity >= 1.375)
      _selectedActivity = 1.375;
    else
      _selectedActivity = 1.2;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _ageCtrl.dispose();
    _heightCtrl.dispose();
    _weightCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveData() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isSaving = true);

      String userId = Get.find<SelectedMenuController>().userId.value;

      // ส่งข้อมูลไปอัปเดตผ่าน API
      bool success = await ApiService.updateUserProfile(
        userId: userId,
        name: _nameCtrl.text,
        gender: _selectedGender!,
        age: _ageCtrl.text,
        height: _heightCtrl.text,
        weight: _weightCtrl.text,
        activity: _selectedActivity.toString(),
      );

      setState(() => _isSaving = false);

      if (success) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'บันทึกข้อมูลเรียบร้อยแล้ว',
                style: TextStyle(color: Colors.white),
              ),
              backgroundColor: Colors.green,
            ),
          );
          Navigator.pop(context, true);
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'ไม่สามารถบันทึกข้อมูลได้',
                style: TextStyle(color: Colors.white),
              ),
              backgroundColor: Colors.red,
            ),
          );
        }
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
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'แก้ไขข้อมูลส่วนตัว',
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
          ),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildTextField('ชื่อ-สกุล', _nameCtrl, TextInputType.name),
                const SizedBox(height: 15),

                const Text(
                  'เพศ',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                DropdownButtonFormField<String>(
                  initialValue: _selectedGender,
                  decoration: const InputDecoration(
                    contentPadding: EdgeInsets.symmetric(
                      vertical: 0,
                      horizontal: 10,
                    ),
                  ),
                  items: ['ชาย', 'หญิง'].map((String value) {
                    return DropdownMenuItem<String>(
                      value: value,
                      child: Text(value),
                    );
                  }).toList(),
                  onChanged: (newValue) =>
                      setState(() => _selectedGender = newValue),
                ),
                const SizedBox(height: 15),

                _buildTextField('อายุ (ปี)', _ageCtrl, TextInputType.number),
                const SizedBox(height: 15),
                _buildTextField(
                  'ส่วนสูง (ซม.)',
                  _heightCtrl,
                  TextInputType.number,
                ),
                const SizedBox(height: 15),
                _buildTextField(
                  'น้ำหนัก (กก.)',
                  _weightCtrl,
                  TextInputType.number,
                ),
                const SizedBox(height: 15),

                const Text(
                  'การออกกำลังกาย',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                DropdownButtonFormField<double>(
                  initialValue: _selectedActivity,
                  decoration: const InputDecoration(
                    contentPadding: EdgeInsets.symmetric(
                      vertical: 0,
                      horizontal: 10,
                    ),
                  ),
                  items: activityValues.entries.map((entry) {
                    return DropdownMenuItem<double>(
                      value: entry.value,
                      child: Text(entry.key),
                    );
                  }).toList(),
                  onChanged: (newValue) =>
                      setState(() => _selectedActivity = newValue),
                ),
                const SizedBox(height: 30),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _saveData,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color.fromARGB(255, 223, 167, 89),
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: _isSaving
                        ? const CircularProgressIndicator(color: Colors.white)
                        : const Text(
                            'บันทึกข้อมูล',
                            style: TextStyle(
                              fontSize: 18,
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(
    String label,
    TextEditingController controller,
    TextInputType type,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        TextFormField(
          controller: controller,
          keyboardType: type,
          decoration: const InputDecoration(
            isDense: true,
            contentPadding: EdgeInsets.symmetric(vertical: 10, horizontal: 10),
          ),
          validator: (value) => value!.isEmpty ? 'กรุณากรอกข้อมูล' : null,
        ),
      ],
    );
  }
}
