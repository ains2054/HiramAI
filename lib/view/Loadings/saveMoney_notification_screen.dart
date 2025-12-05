import 'dart:async';
import 'package:flutter/material.dart';
import '../home.dart';

class PayBalanceNotification extends StatefulWidget {
  final double amount;
  final DateTime timestamp;

  const PayBalanceNotification({
    super.key,
    required this.amount,
    required this.timestamp,
  });

  @override
  State<PayBalanceNotification> createState() => _PayBalanceNotificationState();
}

class _PayBalanceNotificationState extends State<PayBalanceNotification>
    with SingleTickerProviderStateMixin {
  int countdown = 8;
  Timer? timer;

  final Color primaryMint = const Color(0xFF2E7D32);
  final Color secondaryMint = const Color(0xFF1B5E20);
  final Color backgroundColor = const Color(0xFFF5F5F5);

  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (countdown == 1) {
        t.cancel();
        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const MyHome()),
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
      backgroundColor: backgroundColor,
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
                      value: (8 - countdown) / 8,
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
                  gradient: LinearGradient(
                    colors: [primaryMint, secondaryMint],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black12.withOpacity(0.2),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Payment Successful",
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildDetailRow(
                      "Amount Paid:",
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
                "Your payment has been processed successfully.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  color: primaryMint.withOpacity(0.85),
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                "Redirecting to Home in $countdown seconds...",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: Colors.grey[700]),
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
            style: const TextStyle(fontSize: 16, color: Colors.white70),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}
