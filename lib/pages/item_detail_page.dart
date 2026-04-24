import 'package:flutter/material.dart';
import 'package:findamn/models/models.dart';
import 'package:findamn/pages/chat_page.dart';
import 'package:findamn/pages/reward_payment_page.dart';
import 'package:findamn/pages/reward_payout_page.dart';
import 'package:findamn/services/services.dart';

class ItemDetailPage extends StatefulWidget {
  final Item item;

  const ItemDetailPage({super.key, required this.item});

  @override
  State<ItemDetailPage> createState() => _ItemDetailPageState();
}

class _ItemDetailPageState extends State<ItemDetailPage> {
  late Item _item;
  bool _isLoading = true;
  String? _errorMessage;
  List<Claim> _claims = [];
  Claim? _userClaim;
  Reward? _reward;
  PaymentTransaction? _transaction;
  bool _isOwner = false;
  bool _isReleasingReward = false;
  bool _isConfirmingPickup = false;

  @override
  void initState() {
    super.initState();
    _item = widget.item;
    _isOwner = AuthService.getCurrentUser()?.id == widget.item.userId;
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final refreshedItem = await ItemService.getItemById(_item.id);
      if (refreshedItem != null) {
        _item = refreshedItem;
      }

      if (_isOwner) {
        _claims = await ClaimService.getClaimsForItem(_item.id);
      } else {
        _userClaim = await ClaimService.getUserClaimForItem(_item.id);
      }

      if (_item.rewardAmount != null) {
        _reward = await RewardService.getRewardByItemId(_item.id);
        if (_reward != null) {
          _transaction = await PaymentService.getTransactionByRewardId(_reward!.id);
        }
      }
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _submitClaim() async {
    final descriptionController = TextEditingController();
    final proofController = TextEditingController();
    bool isSubmitting = false;

    final result = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            return Container(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
                left: 24,
                right: 24,
                top: 24,
              ),
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.8,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Header
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: const Color.fromARGB(255, 0, 120, 215).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.assignment_turned_in,
                          color: Color.fromARGB(255, 0, 120, 215),
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 16),
                      const Expanded(
                        child: Text(
                          'Claim this lost item',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            fontFamily: 'Inter',
                            color: Color.fromARGB(255, 0, 120, 215),
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(false),
                        icon: const Icon(Icons.close, color: Colors.grey),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Form
                  Flexible(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Description field
                          const Text(
                            'Claim Details',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              fontFamily: 'Inter',
                              color: Color.fromARGB(255, 0, 120, 215),
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: descriptionController,
                            maxLines: 4,
                            decoration: InputDecoration(
                              hintText: 'Explain why this item belongs to you...',
                              hintStyle: const TextStyle(
                                color: Colors.grey,
                                fontFamily: 'Inter',
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(color: Colors.grey.shade300),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: Color.fromARGB(255, 0, 120, 215),
                                  width: 2,
                                ),
                              ),
                              filled: true,
                              fillColor: Colors.grey.shade50,
                              contentPadding: const EdgeInsets.all(16),
                            ),
                            style: const TextStyle(fontFamily: 'Inter'),
                          ),
                          const SizedBox(height: 20),

                          // Proof field
                          const Text(
                            'Proof of Ownership (Optional)',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              fontFamily: 'Inter',
                              color: Color.fromARGB(255, 0, 120, 215),
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: proofController,
                            maxLines: 3,
                            decoration: InputDecoration(
                              hintText: 'Provide identifying details or evidence...',
                              hintStyle: const TextStyle(
                                color: Colors.grey,
                                fontFamily: 'Inter',
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(color: Colors.grey.shade300),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(
                                  color: Color.fromARGB(255, 0, 120, 215),
                                  width: 2,
                                ),
                              ),
                              filled: true,
                              fillColor: Colors.grey.shade50,
                              contentPadding: const EdgeInsets.all(16),
                            ),
                            style: const TextStyle(fontFamily: 'Inter'),
                          ),

                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.blue.shade50,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.blue.shade200),
                            ),
                            child: const Row(
                              children: [
                                Icon(
                                  Icons.info_outline,
                                  color: Color.fromARGB(255, 0, 120, 215),
                                  size: 20,
                                ),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Your claim will be reviewed by the item owner. Make sure to provide clear and detailed information.',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Color.fromARGB(255, 0, 120, 215),
                                      fontFamily: 'Inter',
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Buttons
                  Row(
                    children: [
                      Expanded(
                        child: TextButton(
                          onPressed: isSubmitting ? null : () => Navigator.of(context).pop(false),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: Text(
                            'Cancel',
                            style: TextStyle(
                              color: Colors.grey.shade600,
                              fontSize: 16,
                              fontWeight: FontWeight.w500,
                              fontFamily: 'Inter',
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: isSubmitting || descriptionController.text.trim().isEmpty
                              ? null
                              : () async {
                                  setState(() => isSubmitting = true);
                                  Navigator.of(context).pop(true);
                                },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color.fromARGB(255, 0, 120, 215),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 0,
                          ),
                          child: isSubmitting
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                  ),
                                )
                              : const Text(
                                  'Send Claim',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    fontFamily: 'Inter',
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    if (result != true) return;

    try {
      await ClaimService.submitClaim(
        itemId: _item.id,
        description: descriptionController.text.trim(),
        proofOfOwnership: proofController.text.trim().isNotEmpty
            ? proofController.text.trim()
            : null,
      );

      await ChatService.sendMessage(
        itemId: _item.id,
        receiverId: _item.userId,
        message:
            'I submitted a claim for this item: ${descriptionController.text.trim()}',
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Claim submitted. Redirecting to chat...'),
        ),
      );
      await _loadData();
      _openChat(_item.userId, 'Owner');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Claim failed: $e')));
    }
  }

  Future<void> _approveClaim(Claim claim) async {
    try {
      if (!mounted) return;
      await ClaimService.approveClaim(claimId: claim.id);
      await ChatService.sendMessage(
        itemId: _item.id,
        receiverId: claim.claimantId,
        message:
            'Your claim has been approved. Please confirm pickup when you arrive.',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Claim approved. Item moved to found items.'),
        ),
      );
      setState(() {
        _item = Item(
          id: _item.id,
          userId: _item.userId,
          title: _item.title,
          description: _item.description,
          category: _item.category,
          status: ItemStatus.found,
          location: _item.location,
          latitude: _item.latitude,
          longitude: _item.longitude,
          dateFound: _item.dateFound,
          dateLost: _item.dateLost,
          rewardAmount: _item.rewardAmount,
          contactInfo: _item.contactInfo,
          imageUrls: _item.imageUrls,
          createdAt: _item.createdAt,
          updatedAt: DateTime.now(),
        );
      });
      await _loadData();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Approve failed: $e')));
    }
  }

  Future<void> _confirmPickup(Claim claim) async {
    setState(() {
      _isConfirmingPickup = true;
    });

    try {
      await ClaimService.confirmPickup(claimId: claim.id);
      await ChatService.sendMessage(
        itemId: _item.id,
        receiverId: _item.userId,
        message: 'Pickup confirmed. I have received the item.',
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pickup confirmed. Item is now claimed.')),
      );
      setState(() {
        _item = Item(
          id: _item.id,
          userId: _item.userId,
          title: _item.title,
          description: _item.description,
          category: _item.category,
          status: ItemStatus.claimed,
          location: _item.location,
          latitude: _item.latitude,
          longitude: _item.longitude,
          dateFound: _item.dateFound,
          dateLost: _item.dateLost,
          rewardAmount: _item.rewardAmount,
          contactInfo: _item.contactInfo,
          imageUrls: _item.imageUrls,
          createdAt: _item.createdAt,
          updatedAt: DateTime.now(),
        );
      });
      await _loadData();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Pickup confirmation failed: $e')));
    } finally {
      if (!mounted) return;
      setState(() {
        _isConfirmingPickup = false;
      });
    }
  }

  Future<void> _releaseReward() async {
    if (_item.rewardAmount == null) return;

    setState(() {
      _isReleasingReward = true;
      _errorMessage = null;
    });

    try {
      Reward? reward = await RewardService.getRewardByItemId(_item.id);
      if (reward == null) {
        reward = await RewardService.createRewardRecord(
          itemId: _item.id,
          amount: _item.rewardAmount!,
        );
      }

      final releasedReward = await RewardService.releaseReward(
        rewardId: reward.id,
        provider: 'mtn_momo',
      );

      if (!mounted) return;
      setState(() {
        _reward = releasedReward;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Reward released successfully.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Reward release failed: $e')),
      );
    } finally {
      if (!mounted) return;
      setState(() {
        _isReleasingReward = false;
      });
    }
  }

  void _openChat(String receiverId, String receiverName) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChatPage(
          itemId: _item.id,
          receiverId: receiverId,
          receiverName: receiverName,
          itemTitle: _item.title,
        ),
      ),
    );
  }

  String _formatDate(DateTime dateTime) {
    final localDate = dateTime.toLocal();
    return '${localDate.day.toString().padLeft(2, '0')}/${localDate.month.toString().padLeft(2, '0')}/${localDate.year}';
  }

  void _openAvailableChat() {
    if (_userClaim != null) {
      _openChat(_item.userId, 'Owner');
      return;
    }

    if (_claims.isNotEmpty) {
      final firstClaim = _claims.first;
      _openChat(firstClaim.claimantId, 'Claimant');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Item details',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: const Color.fromARGB(255, 0, 120, 215),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          if (_userClaim != null || _claims.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.chat_bubble_outline, color: Colors.white),
              onPressed: _openAvailableChat,
              tooltip: 'Open chat',
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
          ? Center(child: Text(_errorMessage!))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withAlpha(10),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(16),
                          ),
                          child: _item.imageUrls.isNotEmpty
                              ? Image.network(
                                  ImageUploadService.resolveImageUrl(
                                    _item.imageUrls.first,
                                  ),
                                  width: double.infinity,
                                  height: 240,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) => Container(
                                    height: 240,
                                    color: Colors.grey[200],
                                    child: const Icon(Icons.broken_image, size: 60),
                                  ),
                                )
                              : Container(
                                  height: 240,
                                  color: Colors.grey[200],
                                  child: const Center(
                                    child: Icon(Icons.image, size: 70, color: Colors.grey),
                                  ),
                                ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Image details',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Updated ${_formatDate(_item.updatedAt)}',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                ],
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.blue.shade50,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  _item.category.toUpperCase(),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.blue,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    _item.title,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.2,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    _item.description ?? 'No description provided.',
                    style: TextStyle(
                      fontSize: 17,
                      height: 1.5,
                      color: Colors.grey[850],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      const Icon(Icons.location_on, color: Colors.blue),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _item.location ?? 'Location unknown',
                          style: const TextStyle(fontSize: 16, height: 1.4),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  if (_item.rewardAmount != null) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.green.shade100),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Reward details',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'Amount: XAF ${_item.rewardAmount!.toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Status: ${_reward != null ? _reward!.status.toString().split('.').last : 'pending'}',
                            style: const TextStyle(fontSize: 14),
                          ),
                          if (_reward?.transactionId != null && _reward!.transactionId!.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              'Transaction: ${_reward!.transactionId}',
                              style: const TextStyle(fontSize: 13, color: Colors.grey),
                            ),
                          ],
                          if (_isOwner &&
                              _item.rewardAmount != null &&
                              (_item.status == ItemStatus.found || _item.status == ItemStatus.claimed))
                            Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: ElevatedButton(
                                onPressed: () async {
                                  await Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => RewardPayoutPage(item: _item),
                                    ),
                                  );
                                  await _loadData();
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color.fromARGB(255, 0, 120, 215),
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                ),
                                child: const Text(
                                  'Open payout screen',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    fontFamily: 'Inter',
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],
                  if (!_isOwner &&
                      _item.status == ItemStatus.lost &&
                      _userClaim == null)
                    ElevatedButton(
                      onPressed: _submitClaim,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color.fromARGB(255, 0, 120, 215),
                      ),
                      child: const Text(
                        'Claim this item',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  if (_isOwner && _claims.isNotEmpty) ...[
                    const Text(
                      'Claims',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ..._claims.map((claim) {
                      return Card(
                        child: ListTile(
                          title: Text(claim.description),
                          subtitle: Text(
                            'Status: ${claim.status.toString().split('.').last}',
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(
                                  Icons.message,
                                  color: Colors.green,
                                ),
                                onPressed: () =>
                                    _openChat(claim.claimantId, 'Claimant'),
                              ),
                              if (claim.status == ClaimStatus.pending)
                                ElevatedButton(
                                  onPressed: () => _approveClaim(claim),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: const Color.fromARGB(255, 0, 120, 215),
                                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    elevation: 0,
                                  ),
                                  child: const Text(
                                    'Approve',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w500,
                                      fontFamily: 'Inter',
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      );
                    }),
                    const SizedBox(height: 10),
                  ],
                  if (!_isOwner && _userClaim != null) ...[
                    const Text(
                      'Your claim',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Card(
                      child: ListTile(
                        title: Text(_userClaim!.description),
                        subtitle: Text(
                          'Status: ${_userClaim!.status.toString().split('.').last}',
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        ElevatedButton(
                          onPressed: () => _openChat(_item.userId, 'Owner'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color.fromARGB(
                              255,
                              0,
                              120,
                              215,
                            ),
                          ),
                          child: const Text('Chat with owner'),
                        ),
                        const SizedBox(width: 12),
                        if (_userClaim!.status == ClaimStatus.approved)
                          ElevatedButton(
                            onPressed: _isConfirmingPickup ? null : () => _confirmPickup(_userClaim!),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color.fromARGB(
                                255,
                                0,
                                120,
                                215,
                              ),
                            ),
                            child: _isConfirmingPickup
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Text(
                                    'Confirm pickup',
                                    style: TextStyle(color: Colors.white),
                                  ),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}
