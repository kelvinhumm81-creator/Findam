import 'package:flutter/material.dart';
import 'package:findamn/models/models.dart';
import 'package:findamn/services/services.dart';

class RewardPreviewPage extends StatefulWidget {
  const RewardPreviewPage({
    super.key,
    required this.title,
    required this.category,
    required this.location,
    required this.description,
    required this.status,
    required this.imagePath,
    required this.rewardAmount,
  });

  final String title;
  final String category;
  final String location;
  final String description;
  final ItemStatus status;
  final String imagePath;
  final double? rewardAmount;

  @override
  State<RewardPreviewPage> createState() => _RewardPreviewPageState();
}

class _RewardPreviewPageState extends State<RewardPreviewPage> {
  bool _isPosting = false;

  Future<void> _confirmPost() async {
    setState(() {
      _isPosting = true;
    });

    try {
      await ItemService.createItem(
        title: widget.title,
        category: widget.category,
        status: widget.status,
        location: widget.location,
        description: widget.description,
        dateFound: widget.status == ItemStatus.found ? DateTime.now() : null,
        dateLost: widget.status == ItemStatus.lost ? DateTime.now() : null,
        rewardAmount: widget.rewardAmount,
        contactInfo: AuthService.getCurrentUser()?.email,
        imageUrls: [widget.imagePath],
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Your item has been posted with reward details.')),
      );
      Navigator.pop(context, true);
    } catch (error) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Post failed: $error')),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isPosting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 0, 120, 215),
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text('Review reward details', style: TextStyle(color: Colors.white)),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Review before posting',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              const Text(
                'Confirm your missing item details and reward amount. This reward will be available for MTN MoMo payout once a finder claim is approved and released.',
                style: TextStyle(fontSize: 15, height: 1.5, color: Colors.black87),
              ),
              const SizedBox(height: 20),
              Card(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.0)),
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(18.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Chip(label: Text(widget.category.toUpperCase())),
                          const SizedBox(width: 10),
                          Text(widget.location, style: const TextStyle(color: Colors.grey)),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(widget.description, style: const TextStyle(fontSize: 15, height: 1.4)),
                      const SizedBox(height: 20),
                      if (widget.rewardAmount != null) ...[
                        const Text(
                          'Reward payment',
                          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 16),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'XAF ${widget.rewardAmount!.toStringAsFixed(2)}',
                          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.green),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'This amount will be paid through MTN MoMo once this item is claimed and your approval is confirmed.',
                          style: TextStyle(fontSize: 14, height: 1.5),
                        ),
                      ],
                      if (widget.status == ItemStatus.lost) ...[
                        const SizedBox(height: 18),
                        Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: Colors.blue.shade50,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Colors.blue.shade100),
                          ),
                          padding: const EdgeInsets.all(14),
                          child: const Text(
                            'Your missing item will be visible to the community with a clear reward indication. The finder can request payment after a claim is approved.',
                            style: TextStyle(fontSize: 14, height: 1.5),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _isPosting ? null : () => Navigator.pop(context, false),
                      child: const Text('Edit details'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _isPosting ? null : _confirmPost,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color.fromARGB(255, 0, 120, 215),
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: _isPosting
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                            )
                          : const Text(
                              'Confirm and post',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
