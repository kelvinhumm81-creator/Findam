// ignore_for_file: prefer_const_constructors

import 'package:findamn/models/models.dart';
import 'package:findamn/pages/chat_page.dart';
import 'package:findamn/pages/item_detail_page.dart';
import 'package:findamn/services/services.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class Homepage extends StatefulWidget {
  const Homepage({super.key});

  @override
  State<Homepage> createState() => _HomepageState();
}

class _HomepageState extends State<Homepage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();

  String _displayName = 'User';
  String? _avatarUrl;
  List<Item> _allItems = [];
  List<Item> _filteredItems = [];
  bool _isLoading = true;
  String? _errorMessage;
  String _searchQuery = '';
  ItemStatus? _selectedStatus;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _tabController.addListener(_onTabChanged);
    _loadUserProfile();
    _loadItems();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onTabChanged() {
    setState(() {
      switch (_tabController.index) {
        case 0:
          _selectedStatus = null;
          break;
        case 1:
          _selectedStatus = ItemStatus.lost;
          break;
        case 2:
          _selectedStatus = ItemStatus.found;
          break;
        case 3:
          _selectedStatus = ItemStatus.claimed;
          break;
      }
      _filterItems();
    });
  }

  Future<void> _loadItems() async {
    try {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });

      final items = await ItemService.getItems(limit: 100);
      setState(() {
        _allItems = items;
        _filterItems();
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  void _filterItems() {
    setState(() {
      _filteredItems = _allItems.where((item) {
        if (_selectedStatus != null && item.status != _selectedStatus) {
          return false;
        }

        if (_searchQuery.isNotEmpty) {
          final query = _searchQuery.toLowerCase();
          return item.title.toLowerCase().contains(query) ||
              (item.description?.toLowerCase().contains(query) ?? false) ||
              item.category.toLowerCase().contains(query) ||
              (item.location?.toLowerCase().contains(query) ?? false);
        }

        return true;
      }).toList();
    });
  }

  void _onSearchChanged(String query) {
    setState(() {
      _searchQuery = query;
      _filterItems();
    });
  }

  Future<void> _loadUserProfile() async {
    try {
      final profile = await UserProfileService.getCurrentUserProfile();
      final currentUser = AuthService.getCurrentUser();
      final displayName =
          profile?.displayName ??
          (currentUser?.userMetadata?['display_name'] as String?) ??
          currentUser?.email?.split('@').first ??
          'User';

      setState(() {
        _displayName = displayName;
        _avatarUrl = profile?.avatarUrl;
      });
    } catch (_) {
      final currentUser = AuthService.getCurrentUser();
      setState(() {
        _displayName =
            currentUser?.userMetadata?['display_name'] as String? ??
            currentUser?.email?.split('@').first ??
            'User';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Color.fromARGB(255, 0, 120, 215),
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Hi $_displayName',
              style: TextStyle(
                fontSize: 20,
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 10),
            Text(
              'Find your missing items',
              style: TextStyle(fontSize: 16, color: Colors.white70),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.notifications, color: Colors.white),
            onPressed: () {},
          ),
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: _avatarUrl != null
                ? CircleAvatar(
                    backgroundImage: NetworkImage(
                      ImageUploadService.resolveImageUrl(_avatarUrl!),
                    ),
                  )
                : CircleAvatar(
                    backgroundColor: Colors.white24,
                    child: Text(
                      _displayName.isNotEmpty
                          ? _displayName[0].toUpperCase()
                          : 'U',
                      style: TextStyle(color: Colors.white),
                    ),
                  ),
          ),
        ],
      ),
      body: Column(
        children: [
          SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Search items...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: Colors.grey[200],
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _onSearchChanged('');
                        },
                      )
                    : null,
              ),
            ),
          ),
          SizedBox(height: 16),
          TabBar(
            controller: _tabController,
            labelColor: Color.fromARGB(255, 0, 120, 215),
            unselectedLabelColor: Colors.black54,
            indicatorColor: Color.fromARGB(255, 0, 120, 215),
            tabs: const [
              Tab(text: 'All'),
              Tab(text: 'Lost'),
              Tab(text: 'Found'),
              Tab(text: 'Claimed'),
            ],
          ),
          Expanded(
            child: _isLoading
                ? Center(child: CircularProgressIndicator())
                : _errorMessage != null
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(_errorMessage!),
                        SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: _loadItems,
                          child: Text('Retry'),
                        ),
                      ],
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _loadItems,
                    child: ItemGridView(items: _filteredItems),
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {},
        backgroundColor: Color.fromARGB(255, 0, 120, 215),
        child: Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}

class ItemGridView extends StatelessWidget {
  final List<Item> items;

  const ItemGridView({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) {
      return Center(
        child: Text(
          'No items found',
          style: TextStyle(fontSize: 16, color: Colors.grey),
        ),
      );
    }

    return GridView.builder(
      padding: EdgeInsets.all(16),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        childAspectRatio: 0.8,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        return ItemCard(item: items[index]);
      },
    );
  }
}

class ItemCard extends StatelessWidget {
  final Item item;

  const ItemCard({super.key, required this.item});

  void _makePhoneCall(String phoneNumber) async {
    final Uri launchUri = Uri(scheme: 'tel', path: phoneNumber);
    await launchUrl(launchUri);
  }

  void _launchWhatsApp(String phoneNumber) async {
    final Uri whatsappUri = Uri(
      scheme: 'https',
      host: 'api.whatsapp.com',
      path: '/send',
      queryParameters: {'phone': phoneNumber},
    );
    await launchUrl(whatsappUri);
  }

  Future<void> _openChat(BuildContext context) async {
    final currentUserId = AuthService.getCurrentUser()?.id;
    if (currentUserId == null || currentUserId == item.userId) return;

    final profile = await UserProfileService.getUserProfile(item.userId);
    if (!context.mounted) return;
    final receiverName = profile?.displayName?.isNotEmpty == true
        ? profile!.displayName!
        : 'Owner';

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatPage(
          itemId: item.id,
          receiverId: item.userId,
          receiverName: receiverName,
          itemTitle: item.title,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => ItemDetailPage(item: item)),
        );
      },
      child: Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.vertical(top: Radius.circular(10)),
                child: item.imageUrls.isNotEmpty
                    ? Image.network(
                        ImageUploadService.resolveImageUrl(
                          item.imageUrls.first,
                        ),
                        width: double.infinity,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            color: Colors.grey[300],
                            child: Icon(Icons.image_not_supported, size: 50),
                          );
                        },
                      )
                    : Container(
                        color: Colors.grey[300],
                        child: Icon(Icons.image, size: 50),
                      ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: TextStyle(fontWeight: FontWeight.bold),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: 4),
                  Text(
                    item.location ?? 'Unknown location',
                    style: TextStyle(color: Colors.grey, fontSize: 12),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: 4),
                  Text(
                    item.category,
                    style: TextStyle(color: Colors.blue, fontSize: 12),
                  ),
                  if (item.rewardAmount != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Reward: XAF ${item.rewardAmount!.toStringAsFixed(2)}',
                      style: const TextStyle(
                        color: Colors.green,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ],
                  SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        icon: Icon(Icons.message_sharp, color: Colors.green),
                        onPressed:
                            (item.status == ItemStatus.lost || item.status == ItemStatus.found) &&
                                AuthService.getCurrentUser()?.id != item.userId
                            ? () => _openChat(context)
                            : item.contactInfo != null
                            ? () => _launchWhatsApp(item.contactInfo!)
                            : null,
                      ),
                      IconButton(
                        icon: Icon(
                          Icons.phone,
                          color: Color.fromARGB(255, 0, 120, 215),
                        ),
                        onPressed: item.contactInfo != null
                            ? () => _makePhoneCall(item.contactInfo!)
                            : null,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
