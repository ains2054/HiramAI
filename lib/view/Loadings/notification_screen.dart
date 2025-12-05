import 'dart:async';
import 'package:borrowapp/view/Loadings/receipt_screen.dart';
import 'package:flutter/material.dart';

class BorrowNotification extends StatefulWidget {
  final double amount;
  final String name;
  final String studentNumber;
  final DateTime timestamp;

  const BorrowNotification({
    super.key,
    required this.amount,
    required this.name,
    required this.studentNumber,
    required this.timestamp,
  });

  @override
  State<BorrowNotification> createState() => _BorrowNotificationState();
}

class _BorrowNotificationState extends State<BorrowNotification>
    with SingleTickerProviderStateMixin {
  int countdown = 8;
  Timer? timer;

  final Color primaryMint = const Color(0xFF2E7D32);
  final Color secondaryMint = const Color(0xFF1B5E20);

  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (countdown == 1) {
        t.cancel();
        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder:
                (context) => ReceiptScreen(
                  amount: widget.amount,
                  name: widget.name,
                  studentNumber: widget.studentNumber,
                  timestamp: widget.timestamp,
                ),
          ),
        );
      } else {
        if (!mounted) return;
        setState(() => countdown--);
      }
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 110,
                height: 110,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CircularProgressIndicator(
                      value: (5 - countdown) / 5,
                      strokeWidth: 10,
                      backgroundColor: primaryMint.withOpacity(0.2),
                      valueColor: AlwaysStoppedAnimation<Color>(secondaryMint),
                    ),
                    Center(
                      child: Text(
                        "$countdown",
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: secondaryMint,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 30),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black12.withOpacity(0.15),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Transaction Summary",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: primaryMint,
                      ),
                    ),
                    const SizedBox(height: 15),
                    _buildDetailRow("Name:", widget.name),
                    _buildDetailRow("Student No.:", widget.studentNumber),
                    _buildDetailRow(
                      "Amount:",
                      "₱${widget.amount.toStringAsFixed(2)}",
                    ),
                    _buildDetailRow(
                      "Time:",
                      "${widget.timestamp.hour.toString().padLeft(2, '0')}:${widget.timestamp.minute.toString().padLeft(2, '0')}",
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 25),

              Text(
                "Processing your loan request...",
                style: TextStyle(
                  fontSize: 16,
                  color: primaryMint.withOpacity(0.8),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[700],
              fontWeight: FontWeight.w500,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: secondaryMint,
            ),
          ),
        ],
      ),
    );
  }
}
