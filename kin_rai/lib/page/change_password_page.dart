import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:kin_rai/models/menu_controller.dart';
import 'package:kin_rai/services/api_service.dart';

class ChangePasswordPage extends StatefulWidget {
  const ChangePasswordPage({super.key});

  @override
  State<ChangePasswordPage> createState() => _ChangePasswordPageState();
}

class _ChangePasswordPageState extends State<ChangePasswordPage> {
  final _formKey = GlobalKey<FormState>();

  TextEditingController oldPassCon = TextEditingController();
  TextEditingController newPassCon = TextEditingController();
  TextEditingController confirmPassCon = TextEditingController();

  bool _isOldObscured = true;
  bool _isNewObscured = true;
  bool _isConfirmObscured = true;
  bool _isLoading = false;

  void _showSnackBar(String message, Color bgColor) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(color: Colors.white)),
        backgroundColor: bgColor,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _changePassword() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) return;

    if (newPassCon.text.trim().length < 6) {
      _showSnackBar("รหัสผ่านใหม่ต้องมีอย่างน้อย 6 ตัวอักษร", Colors.red);
      return;
    }

    if (newPassCon.text.trim() != confirmPassCon.text.trim()) {
      _showSnackBar("รหัสผ่านใหม่และยืนยันรหัสผ่านไม่ตรงกัน", Colors.red);
      return;
    }

    setState(() => _isLoading = true);

    // ดึงรหัสผู้ใช้ปัจจุบัน
    String userId = Get.find<SelectedMenuController>().userId.value;

    final result = await ApiService.changePassword(
      userId: userId,
      oldPassword: oldPassCon.text.trim(),
      newPassword: newPassCon.text.trim(),
    );

    setState(() => _isLoading = false);

    if (result['status'] == 'success') {
      if (!mounted) return; // เช็คก่อนว่าหน้าจอยังเปิดอยู่ไหม

      _showSnackBar("เปลี่ยนรหัสผ่านเรียบร้อยแล้ว", Colors.green);

      Future.delayed(const Duration(milliseconds: 1500), () {
        if (mounted) {
          Navigator.pop(context);
        }
      });
    } else {
      if (!mounted) return;
      _showSnackBar(
        result['message'] ?? "ไม่สามารถเปลี่ยนรหัสผ่านได้",
        Colors.red,
      );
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
          'เปลี่ยนรหัสผ่าน',
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildPasswordField(
                "รหัสผ่านเดิม",
                oldPassCon,
                _isOldObscured,
                () {
                  setState(() => _isOldObscured = !_isOldObscured);
                },
              ),
              const SizedBox(height: 20),

              _buildPasswordField(
                "รหัสผ่านใหม่",
                newPassCon,
                _isNewObscured,
                () {
                  setState(() => _isNewObscured = !_isNewObscured);
                },
              ),
              const SizedBox(height: 20),

              _buildPasswordField(
                "ยืนยันรหัสผ่านใหม่",
                confirmPassCon,
                _isConfirmObscured,
                () {
                  setState(() => _isConfirmObscured = !_isConfirmObscured);
                },
              ),
              const SizedBox(height: 40),

              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _changePassword,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text(
                          "เปลี่ยนรหัสผ่าน",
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

  Widget _buildPasswordField(
    String label,
    TextEditingController controller,
    bool isObscured,
    VoidCallback toggleVisibility,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: TextSpan(
            text: label,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black,
            ),
            children: const [
              TextSpan(
                text: ' *',
                style: TextStyle(color: Colors.red),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          obscureText: isObscured,
          decoration: InputDecoration(
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            filled: true,
            fillColor: Colors.white,
            suffixIcon: IconButton(
              icon: Icon(isObscured ? Icons.visibility_off : Icons.visibility),
              onPressed: toggleVisibility,
            ),
          ),
          validator: (value) =>
              value == null || value.isEmpty ? 'กรุณากรอก$label' : null,
        ),
      ],
    );
  }
}
