import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class OutstandingBalancesPage extends StatefulWidget {
  const OutstandingBalancesPage({super.key});

  @override
  State<OutstandingBalancesPage> createState() =>
      _OutstandingBalancesPageState();
}

class _OutstandingBalancesPageState extends State<OutstandingBalancesPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<List<Map<String, dynamic>>> fetchOutstandingBalances() async {
    final usersSnapshot =
        await _firestore
            .collection('borrow_users')
            .where('role', isEqualTo: 'user')
            .get();

    List<Map<String, dynamic>> usersWithBalance = [];

    for (var userDoc in usersSnapshot.docs) {
      final userData = userDoc.data();
      final uid = userData['uid'];

      final transactionsSnapshot =
          await _firestore
              .collection('users')
              .doc(uid)
              .collection('transactions')
              .get();

      double totalBorrowed = 0;
      double totalPaid = 0;

      for (var tDoc in transactionsSnapshot.docs) {
        final tData = tDoc.data();
        final amount = tData['amount'];
        double amt = 0;
        if (amount is int) amt = amount.toDouble();
        if (amount is double) amt = amount;
        if (amount is String) amt = double.tryParse(amount) ?? 0;

        if (tData['type'] == 'Borrowed') totalBorrowed += amt;
        if (tData['type'] == 'Paid') totalPaid += amt;
      }

      double balance = totalBorrowed - totalPaid;
      if (balance > 0) {
        double interest = balance * 0.003; // 0.3% per month
        usersWithBalance.add({
          "uid": uid,
          "name": userData['name'] ?? '',
          "balance": balance,
          "interest": interest,
        });
      }
    }

    usersWithBalance.sort(
      (a, b) => (b['balance'] as double).compareTo(a['balance'] as double),
    );
    return usersWithBalance;
  }

  Future<void> sendReminder(String uid, String name, double balance) async {
    final message =
        "You have an outstanding balance of ₱${balance.toStringAsFixed(2)}. Please settle your payment to avoid interest.";

    await _firestore.collection('users').doc(uid).collection('reminders').add({
      "message": message,
      "timestamp": FieldValue.serverTimestamp(),
      "seen": false,
    });

    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Reminder sent to $name.")));
    }
  }

  void showReminderDialog(Map<String, dynamic> user) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text(user['name']),
          content: Text(
            "Balance: ₱${user['balance'].toStringAsFixed(2)}\nInterest (0.3% per month): ₱${user['interest'].toStringAsFixed(2)}",
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context); // Close dialog
              },
              child: const Text("Close"),
            ),
            ElevatedButton(
              onPressed: () {
                sendReminder(user['uid'], user['name'], user['balance']);
                Navigator.pop(context);
              },
              child: const Text("Send Payment Reminder"),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: FutureBuilder<List<Map<String, dynamic>>>(
        future: fetchOutstandingBalances(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(
              child: Text("No users with outstanding balance."),
            );
          }

          final users = snapshot.data!;
          return ListView.builder(
            itemCount: users.length,
            itemBuilder: (context, index) {
              final user = users[index];
              return GestureDetector(
                onTap: () => showReminderDialog(user),
                child: Card(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  elevation: 1,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ListTile(
                    title: Text(user['name']),
                    subtitle: Text(
                      "Balance: ₱${user['balance'].toStringAsFixed(2)}\nInterest (0.3% per month): ₱${user['interest'].toStringAsFixed(2)}",
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
