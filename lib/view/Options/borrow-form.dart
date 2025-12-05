import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:borrowapp/view/Loadings/notification_screen.dart';
import '../../service/ocr_service.dart';

class BorrowFormPage extends StatefulWidget {
  final int amount;
  final String collectionName;

  const BorrowFormPage({
    super.key,
    required this.amount,
    required this.collectionName,
  });

  @override
  State<BorrowFormPage> createState() => _BorrowFormPageState();
}

class _BorrowFormPageState extends State<BorrowFormPage> {
  final _formKey = GlobalKey<FormState>();

  final Map<String, TextEditingController> controllers = {
    "name": TextEditingController(),
    "student_number": TextEditingController(),
    "course": TextEditingController(),
    "email": TextEditingController(),
    "address": TextEditingController(),
    "contact_number": TextEditingController(),
    "guardian_name": TextEditingController(),
    "guardian_contact": TextEditingController(),
  };

  bool isSaving = false;
  bool isExtracting = false;

  final GeminiOcrService ocrService = GeminiOcrService();
  final ImagePicker picker = ImagePicker();

  final List<Map<String, dynamic>> formFields = [
    {"key": "name", "label": "Full Name", "type": TextInputType.text},
    {
      "key": "student_number",
      "label": "Student Number",
      "type": TextInputType.text,
    },
    {"key": "course", "label": "Course", "type": TextInputType.text},
    {"key": "email", "label": "Email", "type": TextInputType.emailAddress},
    {"key": "address", "label": "Address", "type": TextInputType.text},
    {
      "key": "contact_number",
      "label": "Contact Number",
      "type": TextInputType.phone,
    },
    {
      "key": "guardian_name",
      "label": "Name of Guardian",
      "type": TextInputType.text,
    },
    {
      "key": "guardian_contact",
      "label": "Guardian Contact Number",
      "type": TextInputType.phone,
    },
  ];

  final Color primaryMint = const Color(0xFF2E7D32);
  final Color secondaryMint = const Color(0xFF1B5E20);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        foregroundColor: Colors.white,
        title: Text(
          "Borrow ₱${widget.amount}",
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 22,
            color: Colors.white,
          ),
        ),
        backgroundColor: primaryMint,
        centerTitle: true,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              _infoCard(),

              ...formFields.map(
                (field) => _buildTextField(
                  controller: controllers[field["key"]]!,
                  label: field["label"],
                  keyboardType: field["type"],
                ),
              ),

              const SizedBox(height: 20),

              isExtracting
                  ? const CircularProgressIndicator()
                  : ElevatedButton.icon(
                    onPressed: showImageSourceOptions,
                    icon: const Icon(Icons.camera_alt, color: Colors.white),
                    label: const Text(
                      "Scan / Upload for OCR",
                      style: TextStyle(color: Colors.white),
                    ),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 50),
                      backgroundColor: secondaryMint,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      textStyle: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),

              const SizedBox(height: 15),

              isSaving
                  ? const CircularProgressIndicator()
                  : ElevatedButton(
                    onPressed: saveToFirebase,
                    child: const Text(
                      "Submit Loan Request",
                      style: TextStyle(color: Colors.white),
                    ),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 50),
                      backgroundColor: primaryMint,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      textStyle: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [primaryMint, secondaryMint],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black12.withOpacity(0.2),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Quick Loan",
            style: TextStyle(
              color: Colors.white70,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "₱${widget.amount}",
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            "Please fill out the form accurately to proceed with your loan request.",
            style: TextStyle(color: Colors.white70, fontSize: 14, height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        validator: (value) {
          if (value == null || value.isEmpty) {
            return "Please enter $label";
          }
          if (label == "Email" &&
              !RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(value)) {
            return "Enter a valid email address";
          }
          if ((label == "Contact Number" ||
                  label == "Guardian Contact Number") &&
              !RegExp(r'^\+?\d{7,15}$').hasMatch(value)) {
            return "Enter a valid phone number";
          }
          return null;
        },
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          focusedBorder: OutlineInputBorder(
            borderSide: BorderSide(color: secondaryMint),
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  Future<void> showImageSourceOptions() async {
    try {
      showModalBottomSheet(
        context: context,
        builder:
            (_) => SafeArea(
              child: Wrap(
                children: [
                  ListTile(
                    leading: const Icon(Icons.camera),
                    title: const Text("Camera"),
                    onTap: () {
                      Navigator.of(context).pop();
                      pickAndExtractOCR(ImageSource.camera);
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.photo),
                    title: const Text("Gallery"),
                    onTap: () {
                      Navigator.of(context).pop();
                      pickAndExtractOCR(ImageSource.gallery);
                    },
                  ),
                ],
              ),
            ),
      );
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Failed to open picker: $e")));
    }
  }

  Future<void> pickAndExtractOCR(ImageSource source) async {
    try {
      final pickedFile = await picker.pickImage(source: source);
      if (pickedFile == null) return;

      setState(() => isExtracting = true);

      final file = File(pickedFile.path);
      final studentData = await ocrService.extractStudentData(file);

      if (studentData.containsKey("error")) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(studentData["error"])));
      } else {
        controllers.forEach((key, controller) {
          controller.text = studentData[key] ?? "";
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("OCR failed: $e")));
    } finally {
      setState(() => isExtracting = false);
    }
  }

  Future<void> saveToFirebase() async {
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please complete all fields correctly")),
      );
      return;
    }

    setState(() => isSaving = true);

    try {
      final data = <String, dynamic>{};
      controllers.forEach((key, controller) {
        data[key] = controller.text.trim();
      });
      data["timestamp"] = Timestamp.now();

      await FirebaseFirestore.instance
          .collection(widget.collectionName)
          .add(data);

      final uid = FirebaseAuth.instance.currentUser!.uid;
      await FirebaseFirestore.instance
          .collection("users")
          .doc(uid)
          .collection("transactions")
          .add({
            "amount": widget.amount.toDouble(),
            "type": "Borrowed",
            "timestamp": Timestamp.now(),
          });

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder:
              (_) => BorrowNotification(
                amount: widget.amount.toDouble(),
                name: data["name"]!,
                studentNumber: data["student_number"]!,
                timestamp: DateTime.now(),
              ),
        ),
      );

      controllers.forEach((_, controller) => controller.clear());
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Failed to submit loan request: $e")),
      );
    } finally {
      setState(() => isSaving = false);
    }
  }
}
