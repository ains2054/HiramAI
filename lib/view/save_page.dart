import 'package:borrowapp/view/Loadings/saveMoney_notification_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class PayBalancePage extends StatefulWidget {
  const PayBalancePage({super.key});

  @override
  State<PayBalancePage> createState() => _PayBalancePageState();
}

class _PayBalancePageState extends State<PayBalancePage> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final TextEditingController _amountController = TextEditingController();

  final Color primaryMint = const Color(0xFF2E7D32); // Darker mint
  final Color secondaryMint = const Color(0xFF1B5E20);

  bool isSaving = false;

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
      if (t['type'] == 'Borrowed') totalBorrowed += t['amount'];
      if (t['type'] == 'Paid') totalPaid += t['amount'];
    }
    return totalBorrowed - totalPaid;
  }

  Future<void> payBalance() async {
    final user = _auth.currentUser;
    if (user == null) return;

    final amountText = _amountController.text.trim();
    if (amountText.isEmpty) return;

    final amount = double.tryParse(amountText);
    if (amount == null || amount <= 0) return;

    setState(() => isSaving = true);

    try {
      final timestamp = DateTime.now();

      await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('transactions')
          .add({
            'amount': amount,
            'type': 'Paid',
            'timestamp': Timestamp.now(),
          });

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder:
              (_) =>
                  PayBalanceNotification(amount: amount, timestamp: timestamp),
        ),
      );

      _amountController.clear();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error: $e")));
    }

    setState(() => isSaving = false);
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
                        "Enter an amount to pay your balance and reduce your debt.",
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 14,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),

                TextField(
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
                ),
                const SizedBox(height: 20),

                ElevatedButton(
                  onPressed:
                      isSaving || outstandingDebt <= 0 ? null : payBalance,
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

                const SizedBox(height: 30),

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black12.withOpacity(0.1),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: const Text(
                    "All payments are securely recorded. Your outstanding debt will be updated immediately.",
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.black87,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
