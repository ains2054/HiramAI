import 'package:borrowapp/view/Auth/login_page.dart';
import 'package:borrowapp/view/borrow_page.dart';
import 'package:borrowapp/view/save_page.dart';
import 'package:borrowapp/view/interest_money.dart';
import 'package:borrowapp/view/user_profile.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class MyHome extends StatefulWidget {
  const MyHome({super.key});

  @override
  State<MyHome> createState() => _MyHomeState();
}

class _MyHomeState extends State<MyHome> with SingleTickerProviderStateMixin {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  late String uid;

  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    final user = _auth.currentUser;
    if (user != null) {
      uid = user.uid;
      _checkForReminders();
    }

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _scaleAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.elasticOut,
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  /// Fetch unseen reminders and show modal popup
  Future<void> _checkForReminders() async {
    final snapshot =
        await FirebaseFirestore.instance
            .collection("users")
            .doc(uid)
            .collection("reminders")
            .where("seen", isEqualTo: false)
            .get();

    if (snapshot.docs.isNotEmpty) {
      for (var doc in snapshot.docs) {
        final data = doc.data();
        await _showReminderModal(data["message"]);

        // Mark as seen
        await FirebaseFirestore.instance
            .collection("users")
            .doc(uid)
            .collection("reminders")
            .doc(doc.id)
            .update({"seen": true});
      }
    }
  }

  Future<void> _showReminderModal(String message) async {
    if (!mounted) return;

    // Remove underscores to prevent double underline appearance
    String cleanMessage = message.replaceAll('_', '');

    _animationController.forward(from: 0.0);

    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: "Reminder",
      transitionDuration: const Duration(milliseconds: 600),
      pageBuilder: (context, anim1, anim2) {
        return const SizedBox.shrink(); // not used
      },
      transitionBuilder: (context, anim1, anim2, child) {
        return Transform.scale(
          scale: _scaleAnimation.value,
          child: Opacity(
            opacity: anim1.value,
            child: Center(
              child: Container(
                margin: const EdgeInsets.all(20),
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF2E7D32), Color(0xFF1B5E20)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black26.withOpacity(0.3),
                      blurRadius: 10,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.notifications_active,
                      size: 60,
                      color: Colors.white,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      "Payment Reminder",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        decoration: TextDecoration.none,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      cleanMessage,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 16,
                        decoration: TextDecoration.none, // ensures no underline
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          backgroundColor: Colors.orangeAccent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text(
                          "Acknowledge",
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Stream<List<Map<String, dynamic>>> getTransactions() {
    return FirebaseFirestore.instance
        .collection("users")
        .doc(uid)
        .collection("transactions")
        .orderBy("timestamp", descending: true)
        .snapshots()
        .map((snap) => snap.docs.map((doc) => doc.data()).toList());
  }

  double calculateOutstandingDebt(List<Map<String, dynamic>> txns) {
    double totalBorrowed = 0;
    double totalPaid = 0;
    for (var t in txns) {
      if (t["type"] == "Borrowed") totalBorrowed += t["amount"];
      if (t["type"] == "Paid") totalPaid += t["amount"];
    }
    return totalBorrowed - totalPaid;
  }

  double calculateRepayment(double outstandingDebt) {
    if (outstandingDebt <= 0) return 0;
    return outstandingDebt * 0.10; // 10% interest
  }

  @override
  Widget build(BuildContext context) {
    if (_auth.currentUser == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final darkMintStart = const Color(0xFF2E7D32);
    final darkMintEnd = const Color(0xFF1B5E20);

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        automaticallyImplyLeading: false,
        foregroundColor: Colors.white,
        title: const Text(
          "HiramAI",
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 22,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
        backgroundColor: darkMintEnd,
        actions: [
          IconButton(
            icon: const Icon(Icons.person, color: Colors.white, size: 35,),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const UserProfileScreen()),
              );
            },
            tooltip: 'Profile',
          ),
          // IconButton(
          //   icon: const Icon(Icons.logout, color: Colors.white),
          //   onPressed: () async {
          //     await _auth.signOut();
          //     Navigator.pushReplacement(
          //       context,
          //       MaterialPageRoute(builder: (context) => const LoginScreen()),
          //     );
          //   },
          //   tooltip: 'Logout',
          // ),
        ],
      ),
      body: StreamBuilder<List<Map<String, dynamic>>>(
        stream: getTransactions(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final txns = snapshot.data!;
          final outstandingDebt = calculateOutstandingDebt(txns);
          final repayment = calculateRepayment(outstandingDebt);

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (outstandingDebt > 0)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: Colors.redAccent,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black12.withOpacity(0.2),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.warning, color: Colors.white),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            "Repayment Due! Amount: ₱${repayment.toStringAsFixed(2)} (10% interest for 1 month)",
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                  ),
                _borrowedCard(outstandingDebt, darkMintStart, darkMintEnd),
                const SizedBox(height: 20),
                _actions(context, darkMintStart, darkMintEnd, outstandingDebt),
                const SizedBox(height: 30),
                const Text(
                  "Recent Transactions",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                ListView.builder(
                  physics: const NeverScrollableScrollPhysics(),
                  shrinkWrap: true,
                  itemCount: txns.length,
                  itemBuilder: (context, i) {
                    final t = txns[i];
                    final isBorrow = t["type"] == "Borrowed";
                    return Card(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                      elevation: 2,
                      child: ListTile(
                        leading: Icon(
                          isBorrow ? Icons.arrow_downward : Icons.arrow_upward,
                          color: isBorrow ? Colors.red : Colors.green,
                        ),
                        title: Text(
                          t["type"],
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          (t["timestamp"] as Timestamp)
                              .toDate()
                              .toString()
                              .substring(0, 16),
                        ),
                        trailing: Text(
                          "₱${t["amount"]}",
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _borrowedCard(double debt, Color start, Color end) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [start, end]),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black12.withOpacity(0.2),
            blurRadius: 10,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Outstanding Borrowed Amount",
            style: TextStyle(color: Colors.white70, fontSize: 16),
          ),
          const SizedBox(height: 10),
          Text(
            "₱${debt.toStringAsFixed(2)}",
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (debt == 0)
            Padding(
              padding: const EdgeInsets.only(top: 6.0),
              child: Text(
                "You have no outstanding balance",
                style: TextStyle(color: Colors.white70, fontSize: 14),
              ),
            ),
        ],
      ),
    );
  }

  Widget _actions(BuildContext context, Color start, Color end, double debt) {
    return 
    Column(
      children:[ 
        Row(
      children: [
        Expanded(
          child: GestureDetector(
            onTap:
                () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const BorrowPage()),
                ),
            child: _actionCard("Borrow Money", Icons.attach_money, start, end),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: GestureDetector(
            onTap:
                debt > 0
                    ? () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const PayBalancePage()),
                    )
                    : null,
            child: Opacity(
              opacity: debt > 0 ? 1 : 0.5,
              child: _actionCard(
                "Pay Balance",
                Icons.payment,
                Colors.orange,
                Colors.deepOrangeAccent,
              ),
            ),
          ),
        ),
        // const SizedBox(width: 10),
        
        //  child: _actionCard(
        //         "Intereset",
        //         Icons.payment,
        //         Colors.orange,
        //         Colors.deepOrangeAccent,
        //       ),
      ],
      ),

       const SizedBox(height: 10),
        
  Container(
  width: 200,
  child: GestureDetector(
    onTap: debt > 0
        ? () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => InterestMoneyPage(
                  borrowedAmount: debt,
                  borrowDate: DateTime.now(), // or store actual borrow timestamp
                ),
              ),
            );
          }
        : null,
    child: Opacity(
      opacity: debt > 0 ? 1 : 0.5,
      child: _actionCard(
        "Interest",
        Icons.payment,
        Colors.orange,
        Colors.deepOrangeAccent,
      ),
    ),
  ),
)

        
      ]
    );
  }

  Widget _actionCard(String title, IconData icon, Color start, Color end) {
    return Container(
      height: 120,
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [start, end]),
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
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: Colors.white, size: 40),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }
}
