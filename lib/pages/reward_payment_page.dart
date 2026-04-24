import 'package:flutter/material.dart';
import 'package:findamn/models/models.dart';
import 'package:findamn/services/services.dart';

class RewardPaymentPage extends StatefulWidget {
  const RewardPaymentPage({
    super.key,
    required this.item,
    required this.reward,
  });

  final Item item;
  final Reward reward;

  @override
  State<RewardPaymentPage> createState() => _RewardPaymentPageState();
}

class _RewardPaymentPageState extends State<RewardPaymentPage> {
  bool _isLoading = false;
  String? _errorMessage;
  PaymentTransaction? _transaction;

  Future<void> _startPayment() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result = await PaymentService.initiateRewardPayment(
        itemId: widget.item.id,
        amount: widget.reward.amount,
      );
      setState(() {
        _transaction = PaymentTransaction.fromJson(result['transaction'] as Map<String, dynamic>);
      });
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pay reward now'),
        backgroundColor: const Color.fromARGB(255, 0, 120, 215),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.item.title,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Text('Reward amount: XAF ${widget.reward.amount.toStringAsFixed(2)}', style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 8),
            const Text(
              'This will initiate a held Fapshi payment so the reward can be released after pickup confirmation.',
              style: TextStyle(fontSize: 14, height: 1.5),
            ),
            if (_errorMessage != null) ...[
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.red.shade100),
                ),
                child: Text(_errorMessage!, style: const TextStyle(color: Colors.red)),
              ),
            ],
            const Spacer(),
            if (_transaction != null) ...[
              Text('Payment transaction created', style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 10),
              Text('Status: ${_transaction!.status.toString().split('.').last}'),
              Text('Reference: ${_transaction!.fapshiReference ?? 'N/A'}'),
              const Spacer(),
            ],
            ElevatedButton(
              onPressed: _isLoading || _transaction != null ? null : _startPayment,
              style: ElevatedButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
                backgroundColor: const Color.fromARGB(255, 0, 120, 215),
              ),
              child: _isLoading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                    )
                  : Text(_transaction != null ? 'Payment initiated' : 'Initiate payment', style: const TextStyle(fontSize: 16)),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, _transaction != null),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.grey.shade200,
                foregroundColor: Colors.black,
                minimumSize: const Size.fromHeight(52),
              ),
              child: const Text('Back'),
            ),
          ],
        ),
      ),
    );
  }
}
