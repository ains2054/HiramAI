import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class TransactionsPage extends StatefulWidget {
  const TransactionsPage({super.key});

  @override
  State<TransactionsPage> createState() => _TransactionsPageState();
}

class _TransactionsPageState extends State<TransactionsPage> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String filter = "All";

  Future<List<Map<String, dynamic>>> fetchTransactions() async {
    final usersSnapshot =
        await _firestore
            .collection('borrow_users')
            .where('role', isEqualTo: 'user')
            .get();

    List<Map<String, dynamic>> allTransactions = [];

    for (var userDoc in usersSnapshot.docs) {
      final userData = userDoc.data();
      final uid = userData['uid'];

      final transactionsSnapshot =
          await _firestore
              .collection('users')
              .doc(uid)
              .collection('transactions')
              .get();

      for (var tDoc in transactionsSnapshot.docs) {
        final tData = tDoc.data();
        allTransactions.add({
          "uid": uid,
          "name": tData['name'] ?? userData['name'] ?? '',
          "type": tData['type'] ?? '',
          "amount": tData['amount'] ?? 0,
          "timestamp": tData['timestamp'] ?? Timestamp.now(),
        });
      }
    }

    allTransactions.sort((a, b) {
      final t1 = a['timestamp'] as Timestamp;
      final t2 = b['timestamp'] as Timestamp;
      return t2.compareTo(t1);
    });

    if (filter != "All") {
      allTransactions =
          allTransactions.where((t) => t['type'] == filter).toList();
    }

    return allTransactions;
  }

  @override
  Widget build(BuildContext context) {
    final primaryColor = const Color(0xFF1B5E20);

    return SafeArea(
      child: Column(
        children: [
          // Filter chips
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children:
                  ["All", "Borrowed", "Paid"].map((status) {
                    final isSelected = filter == status;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(status),
                        selected: isSelected,
                        onSelected: (_) {
                          setState(() {
                            filter = status;
                          });
                        },
                        selectedColor: primaryColor,
                        backgroundColor: Colors.grey[200],
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.white : Colors.black87,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    );
                  }).toList(),
            ),
          ),

          // Transactions list
          Expanded(
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: fetchTransactions(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData || snapshot.data!.isEmpty) {
                  return const Center(child: Text("No transactions found."));
                }

                final transactions = snapshot.data!;

                return ListView.builder(
                  itemCount: transactions.length,
                  itemBuilder: (context, index) {
                    final t = transactions[index];
                    final timestamp = t['timestamp'] as Timestamp;
                    final formattedTime = DateFormat(
                      'MMM dd, yyyy – hh:mm a',
                    ).format(timestamp.toDate());
                    final isPaid = t['type'] == 'Paid';

                    return Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      elevation: 1,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor:
                              isPaid ? Colors.green : Colors.orange,
                          child: Icon(
                            isPaid ? Icons.check : Icons.money,
                            color: Colors.white,
                          ),
                        ),
                        title: Text(t['name'] ?? 'Unknown'),
                        subtitle: Text(
                          "₱${(t['amount'] ?? 0).toStringAsFixed(2)} • $formattedTime",
                        ),
                        trailing: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color:
                                isPaid
                                    ? Colors.green.withOpacity(0.1)
                                    : Colors.orange.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            t['type'],
                            style: TextStyle(
                              color: isPaid ? Colors.green : Colors.orange,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
