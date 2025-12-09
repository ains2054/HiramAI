import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:borrowapp/view/home.dart';
import 'package:borrowapp/view/save_page.dart';

class InterestMoneyPage extends StatefulWidget {
  final double borrowedAmount;
  final DateTime borrowDate;

  const InterestMoneyPage({
    super.key,
    required this.borrowedAmount,
    required this.borrowDate,
  });

  @override
  State<InterestMoneyPage> createState() => _InterestMoneyPageState();
}



class _InterestMoneyPageState extends State<InterestMoneyPage> {
  late double _outstandingDebt;
  final double _interestRate = 0.10;
  final double _lateFeeRate = 0.05;

  @override
  void initState() {
    super.initState();
    _outstandingDebt = widget.borrowedAmount;
  }

  String get nextPaymentDueDate {
    final dueDate = widget.borrowDate.add(const Duration(days: 30));
    return DateFormat('MMMM dd, yyyy').format(dueDate);
  }

  @override
  Widget build(BuildContext context) {
    // Everything inside build belongs here
    final interest = _outstandingDebt * _interestRate;
    final potentialLateFee = _outstandingDebt * _lateFeeRate;
    final totalWithInterest = _outstandingDebt + interest;
    final totalWithLateFee = totalWithInterest + potentialLateFee;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Interest & Payment Details'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildInfoCard(
              title: 'Current Outstanding Balance',
              amount: _outstandingDebt,
              icon: Icons.account_balance_wallet,
              color: Colors.blue,
            ),
            const SizedBox(height: 16),
            _buildDetailCard(
              title: 'Interest Calculation',
              icon: Icons.calculate,
              color: Colors.purple,
              children: [
                _buildDetailRow('Principal Amount', _outstandingDebt),
                _buildDetailRow(
                    'Interest Rate (${(_interestRate * 100).toInt()}%)', interest),
                const Divider(),
                _buildDetailRow('Total with Interest', totalWithInterest,
                    isBold: true),
              ],
            ),
            const SizedBox(height: 24),
            _buildInfoCard(
              title: 'Next Payment Due Date',
              amount: null,
              icon: Icons.calendar_today,
              color: Colors.green,
              subtitle: nextPaymentDueDate,
            ),
            const SizedBox(height: 32),
            //make a payment
           SizedBox(
  width: double.infinity,
  child: ElevatedButton(
    onPressed: _outstandingDebt > 0
        ? () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const PayBalancePage()),
            );
          }
        : null, // disables button if no debt
    style: ElevatedButton.styleFrom(
      backgroundColor: Colors.green,
      padding: const EdgeInsets.symmetric(vertical: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
    ),
    child: const Text(
      'Make a Payment',
      style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Colors.white),
    ),
  ),
),

          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard({
    required String title,
    required double? amount,
    required IconData icon,
    required Color color,
    String? subtitle,
  }) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      color: Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (amount != null)
                    Text(
                      '₱${amount.toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    )
                  else if (subtitle != null)
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailCard({
    required String title,
    required IconData icon,
    required Color color,
    required List<Widget> children,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 20),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, double amount, {bool isBold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          Text(
            '₱${amount.toStringAsFixed(2)}',
            style: TextStyle(
              fontSize: 14,
              fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
              color: isBold ? Colors.green : null,
            ),
          ),
        ],
      ),
    );
  }
}