import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:kin_rai/services/api_service.dart';
import 'package:kin_rai/services/auth_wrapper.dart';

class RegisterForm extends StatefulWidget {
  final String email;
  const RegisterForm({super.key, required this.email});

  @override
  State<RegisterForm> createState() => _RegisterFormState();
}

class _RegisterFormState extends State<RegisterForm> {
  final _formKey = GlobalKey<FormState>();

  TextEditingController nameCon = TextEditingController();
  TextEditingController ageCon = TextEditingController();
  TextEditingController heightCon = TextEditingController();
  TextEditingController weightCon = TextEditingController();
  String selectedGender = 'ชาย';
  String selectedActivity = 'อาทิตย์ละ 1-3 วัน';
  bool _isLoading = false;

  final Map<String, double> activityValues = {
    'ไม่ได้ออกกำลังกาย': 1.2,
    'อาทิตย์ละ 1-3 วัน': 1.375,
    'อาทิตย์ละ 3-5 วัน': 1.55,
    'อาทิตย์ละ 6-7 วัน': 1.725,
    'ทุกเช้า-เย็น': 1.9,
  };

  saveData() async {
    // ปิดแป้นพิมพ์
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      // แจ้งเตือนเมื่อกรอกไม่ครบ
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "กรุณากรอกข้อมูลให้ครบ",
            style: TextStyle(color: Colors.white),
          ),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    double activityValue = activityValues[selectedActivity] ?? 1.375;

    final result = await ApiService.updateProfile(
      email: widget.email,
      name: nameCon.text,
      gender: selectedGender,
      age: int.tryParse(ageCon.text) ?? 0,
      height: int.parse(heightCon.text),
      weight: int.parse(heightCon.text),
      activity: activityValue.toString(),
    );

    if (!mounted) return;
    setState(() => _isLoading = false);

    if (result['status'] == 'success') {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            "บันทึกข้อมูลเรียบร้อยแล้ว",
            style: TextStyle(color: Colors.white),
          ),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );
      Get.offAll(() => const AuthWrapper());
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result['message'] ?? "เกิดข้อผิดพลาด",
            style: const TextStyle(color: Colors.white),
          ),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 245, 229, 206),
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 235, 204, 160),
        title: const Text("ข้อมูลส่วนตัว"),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              _buildInputLabel("ชื่อ"),
              const SizedBox(height: 8),
              TextFormField(
                controller: nameCon,
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  filled: true,
                  fillColor: Colors.white,
                ),
                validator: (value) =>
                    value == null || value.isEmpty ? 'กรุณากรอกชื่อ' : null,
              ),
              const SizedBox(height: 16),

              _buildInputLabel("เพศ"),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: selectedGender,
                items: ['ชาย', 'หญิง']
                    .map(
                      (label) =>
                          DropdownMenuItem(value: label, child: Text(label)),
                    )
                    .toList(),
                onChanged: (value) => setState(() => selectedGender = value!),
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  filled: true,
                  fillColor: Colors.white,
                ),
              ),
              const SizedBox(height: 16),

              _buildInputRow("อายุ", ageCon, "ปี", "ระบุอายุ"),
              const SizedBox(height: 16),
              _buildInputRow("ส่วนสูง", heightCon, "ซม.", "ระบุส่วนสูง"),
              const SizedBox(height: 16),
              _buildInputRow("น้ำหนัก", weightCon, "กก.", "ระบุน้ำหนัก"),
              const SizedBox(height: 16),

              _buildInputLabel("ออกกำลังกายบ่อยแค่ไหน"),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: selectedActivity,
                items:
                    [
                          'ไม่ได้ออกกำลังกาย',
                          'อาทิตย์ละ 1-3 วัน',
                          'อาทิตย์ละ 3-5 วัน',
                          'อาทิตย์ละ 6-7 วัน',
                          'ทุกเช้า-เย็น',
                        ]
                        .map(
                          (label) => DropdownMenuItem(
                            value: label,
                            child: Text(label),
                          ),
                        )
                        .toList(),
                onChanged: (value) => setState(() => selectedActivity = value!),
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  filled: true,
                  fillColor: Colors.white,
                ),
              ),
              const SizedBox(height: 30),

              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : () => saveData(),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color.fromARGB(255, 223, 167, 89),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text(
                          "บันทึกข้อมูล",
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
    );
  }

  // Label ทั่วไป
  Widget _buildInputLabel(String label) {
    return Align(
      alignment: Alignment.centerLeft,
      child: RichText(
        text: TextSpan(
          text: label,
          style: const TextStyle(fontSize: 18, color: Colors.black),
          children: const [
            TextSpan(
              text: ' *',
              style: TextStyle(color: Colors.red),
            ),
          ],
        ),
      ),
    );
  }

  // Label แบบแถว (อายุ, ส่วนสูง, น้ำหนัก)
  Widget _buildInputRow(
    String label,
    TextEditingController con,
    String unit,
    String errorMsg,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 15.0),
            child: RichText(
              text: TextSpan(
                text: label,
                style: const TextStyle(fontSize: 18, color: Colors.black),
                children: const [
                  TextSpan(
                    text: ' *',
                    style: TextStyle(color: Colors.red),
                  ),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          flex: 2,
          child: TextFormField(
            controller: con,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              suffixText: unit,
              border: const OutlineInputBorder(),
              filled: true,
              fillColor: Colors.white,
            ),
            validator: (value) =>
                value == null || value.isEmpty ? errorMsg : null,
          ),
        ),
      ],
    );
  }
}
