import 'package:flutter/material.dart';
import 'package:findamn/models/models.dart';
import 'package:findamn/services/services.dart';

class RewardPayoutPage extends StatefulWidget {
  const RewardPayoutPage({
    super.key,
    required this.item,
  });

  final Item item;

  @override
  State<RewardPayoutPage> createState() => _RewardPayoutPageState();
}

class _RewardPayoutPageState extends State<RewardPayoutPage> {
  bool _isLoading = true;
  bool _isInitiating = false;
  bool _isReleasing = false;
  String? _errorMessage;
  Reward? _reward;
  Claim? _approvedClaim;
  FindamUser? _claimantProfile;
  PaymentTransaction? _transaction;

  @override
  void initState() {
    super.initState();
    _loadPayoutData();
  }

  Future<void> _loadPayoutData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      _reward = await RewardService.getRewardByItemId(widget.item.id);
      if (_reward != null) {
        _transaction = await PaymentService.getTransactionByRewardId(_reward!.id);
      }

      final claims = await ClaimService.getClaimsForItem(widget.item.id);
      final approved = claims.where((claim) => claim.status == ClaimStatus.approved).toList();
      if (approved.isNotEmpty) {
        _approvedClaim = approved.first;
      }

      if (_approvedClaim != null) {
        _claimantProfile = await UserProfileService.getUserProfile(_approvedClaim!.claimantId);
      }
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _startPayment() async {
    if (_reward == null) return;

    setState(() {
      _isInitiating = true;
      _errorMessage = null;
    });

    try {
      final result = await PaymentService.initiateRewardPayment(
        itemId: widget.item.id,
        amount: _reward!.amount,
      );
      if (!mounted) return;
      setState(() {
        _transaction = PaymentTransaction.fromJson(result['transaction'] as Map<String, dynamic>);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Held payment initiated successfully.')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
      });
    } finally {
      if (!mounted) return;
      setState(() {
        _isInitiating = false;
      });
    }
  }

  Future<void> _handleRelease() async {
    if (_reward == null || _transaction == null) return;
    setState(() {
      _isReleasing = true;
      _errorMessage = null;
    });

    try {
      final result = await PaymentService.confirmPickup(
        transactionId: _transaction!.id,
      );
      if (!mounted) return;
      setState(() {
        _transaction = _transaction!.copyWith(
          status: TransactionStatus.released,
          payoutReference: result['payout_reference'] as String?,
          releasedAt: DateTime.now(),
        );
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Reward payout processed successfully.')),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
      });
    } finally {
      if (!mounted) return;
      setState(() {
        _isReleasing = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Reward payout',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: const Color.fromARGB(255, 0, 120, 215),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Review reward payout for "${widget.item.title}"',
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  if (_errorMessage != null) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.red.shade100),
                      ),
                      child: Text(
                        _errorMessage!,
                        style: const TextStyle(color: Colors.red, fontSize: 14),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  Card(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 2,
                    child: Padding(
                      padding: const EdgeInsets.all(18.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Reward overview', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 12),
                          _buildInfoRow('Amount', _reward != null ? 'XAF ${_reward!.amount.toStringAsFixed(2)}' : 'Not available'),
                          const SizedBox(height: 8),
                          _buildInfoRow('Status', _reward?.status.toString().split('.').last ?? 'pending'),
                          const SizedBox(height: 8),
                          _buildInfoRow('Payment method', _reward?.paymentMethod ?? 'MTN MoMo'),
                          const SizedBox(height: 8),
                          if (_transaction != null)
                            _buildInfoRow('Payment status', _transaction!.status.toString().split('.').last),
                          const SizedBox(height: 8),
                                  if (_transaction?.fapshiReference != null && _transaction!.fapshiReference!.isNotEmpty)
                            _buildInfoRow('Payment reference', _transaction!.fapshiReference!),
                          if (_transaction?.payoutReference != null && _transaction!.payoutReference!.isNotEmpty)
                            _buildInfoRow('Payout reference', _transaction!.payoutReference!),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Card(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 0,
                    color: Colors.blue.shade50,
                    child: Padding(
                      padding: const EdgeInsets.all(18.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Claimant details', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 12),
                          if (_approvedClaim == null)
                            const Text('No approved claim found for this item yet.', style: TextStyle(fontSize: 14))
                          else ...[
                            _buildInfoRow('Claimant ID', _approvedClaim!.claimantId),
                            const SizedBox(height: 8),
                            _buildInfoRow('Phone', _claimantProfile?.phone ?? 'Phone missing'),
                            const SizedBox(height: 8),
                            _buildInfoRow('Claim note', _approvedClaim!.description),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Important',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Review the amount and claimant phone number before releasing payout. Once released, the reward will be marked as completed.',
                    style: TextStyle(fontSize: 14, height: 1.5),
                  ),
                  const Spacer(),
                  if (_transaction == null && _approvedClaim != null)
                    ElevatedButton(
                      onPressed: _isInitiating ? null : _startPayment,
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                        backgroundColor: const Color.fromARGB(255, 0, 120, 215),
                      ),
                      child: _isInitiating
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                            )
                          : const Text(
                              'Initiate held payment',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                              ),
                            ),
                    )
                  else
                    ElevatedButton(
                      onPressed: _transaction == null || _transaction!.status != TransactionStatus.held || _isReleasing ? null : _handleRelease,
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                        backgroundColor: const Color.fromARGB(255, 0, 120, 215),
                      ),
                      child: _isReleasing
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                            )
                          : const Text('Release payout via MTN MoMo', style: TextStyle(fontSize: 16)),
                    ),
                ],
              ),
            ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
          child: Text(
            '$label:',
            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
          ),
        ),
        Expanded(
          flex: 3,
          child: Text(
            value,
            style: const TextStyle(fontSize: 14),
          ),
        ),
      ],
    );
  }
}
