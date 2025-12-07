import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:borrowapp/view/Loadings/saveMoney_notification_screen.dart';
import '../../service/ocr_service.dart';

class PayBalancePage extends StatefulWidget {
  const PayBalancePage({super.key});

  @override
  State<PayBalancePage> createState() => _PayBalancePageState();
}

class _PayBalancePageState extends State<PayBalancePage> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final TextEditingController _amountController = TextEditingController();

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

  final _formKey = GlobalKey<FormState>();
  final Color primaryMint = const Color(0xFF2E7D32);
  final Color secondaryMint = const Color(0xFF1B5E20);

  final GeminiOcrService ocrService = GeminiOcrService();
  final ImagePicker picker = ImagePicker();

  bool isSaving = false;
  bool isExtracting = false;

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

  Future<double> getOutstandingDebt() async {
    final user = _auth.currentUser;
    if (user == null) return 0;

    final snapshot =
        await _firestore
            .collection('users')
            .doc(user.uid)
            .collection('transactions')
            .get();

    double totalBorrowed = 0;
    double totalPaid = 0;

    for (var doc in snapshot.docs) {
      final t = doc.data();
      if (t['type'] == 'Borrowed') totalBorrowed += (t['amount'] ?? 0);
      if (t['type'] == 'Paid') totalPaid += (t['amount'] ?? 0);
    }

    return totalBorrowed - totalPaid;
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

  Future<void> savePayment() async {
    if (!_formKey.currentState!.validate()) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please complete all fields correctly")),
      );
      return;
    }

    final user = _auth.currentUser;
    if (user == null) return;

    final amountText = _amountController.text.trim();
    if (amountText.isEmpty) return;

    final amount = double.tryParse(amountText);
    if (amount == null || amount <= 0) return;

    setState(() => isSaving = true);

    try {
      final timestamp = Timestamp.now();

      // Build full payment record with all form fields
      final Map<String, dynamic> paymentData = {
        "uid": user.uid,
        "amount": amount,
        "type": "Paid",
        "status": "paid",
        "timestamp": timestamp,
      };

      controllers.forEach((key, controller) {
        paymentData[key] = controller.text.trim();
      });

      // Save to admin collection
      await _firestore.collection("borrow_records").add(paymentData);

      // Save to user's transactions
      await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('transactions')
          .add(paymentData);

      if (!mounted) return;

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder:
              (_) => PayBalanceNotification(
                amount: amount,
                timestamp: timestamp.toDate(),
              ),
        ),
      );

      // Clear all fields
      _amountController.clear();
      controllers.forEach((_, controller) => controller.clear());
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Failed to pay balance: $e")));
    } finally {
      setState(() => isSaving = false);
    }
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
          if (value == null || value.isEmpty) return "Please enter $label";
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        foregroundColor: Colors.white,
        title: const Text(
          "Pay Balance",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 22,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
        backgroundColor: primaryMint,
        elevation: 0,
      ),
      body: FutureBuilder<double>(
        future: getOutstandingDebt(),
        builder: (context, snapshot) {
          final outstandingDebt = snapshot.data ?? 0;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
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
                          "Pay your outstanding loan",
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          "Outstanding Debt: ₱${outstandingDebt.toStringAsFixed(2)}",
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          "Enter an amount and complete the form to pay your balance.",
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),

                  ...formFields.map(
                    (field) => _buildTextField(
                      controller: controllers[field["key"]]!,
                      label: field["label"],
                      keyboardType: field["type"],
                    ),
                  ),

                  const SizedBox(height: 15),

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
                          textStyle: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),

                  const SizedBox(height: 15),

                  TextFormField(
                    controller: _amountController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: "Enter amount to pay",
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderSide: BorderSide(color: secondaryMint, width: 2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return "Please enter amount to pay";
                      }
                      if (double.tryParse(value) == null) {
                        return "Enter a valid number";
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: 20),

                  ElevatedButton(
                    onPressed:
                        isSaving || outstandingDebt <= 0 ? null : savePayment,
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
                    child:
                        isSaving
                            ? const CircularProgressIndicator(
                              valueColor: AlwaysStoppedAnimation<Color>(
                                Colors.white,
                              ),
                            )
                            : const Text(
                              "Pay Balance",
                              style: TextStyle(color: Colors.white),
                            ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
