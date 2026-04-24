import 'package:flutter/material.dart';
import 'package:findamn/models/models.dart';
import 'package:findamn/services/services.dart';
import 'package:findamn/pages/item_detail_page.dart';
import 'package:findamn/upload/reupload.dart';
import 'package:findamn/upload/user_request.dart';
import 'package:line_awesome_flutter/line_awesome_flutter.dart';

void main() {
  runApp(const Requestpage());
}

class Requestpage extends StatelessWidget {
  const Requestpage({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: LibraryHomePage(),
    );
  }
}

class LibraryHomePage extends StatefulWidget {
  const LibraryHomePage({super.key});

  @override
  State<LibraryHomePage> createState() => _LibraryHomePageState();
}

class _LibraryHomePageState extends State<LibraryHomePage> {
  List<Item> _items = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadUserItems();
  }

  Future<void> _loadUserItems() async {
    try {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
      final userId = AuthService.getCurrentUser()?.id;
      if (userId == null) {
        throw Exception('No authenticated user');
      }
      final allItems = await ItemService.getItemsByUser(userId);
      _items = allItems
          .where((item) => item.status == ItemStatus.lost)
          .toList();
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 245, 248, 250),
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 0, 120, 215),
        title: const Center(
          child: Text(
            'Respond',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(
              LineAwesomeIcons.search_solid,
              color: Colors.white,
            ),
            onPressed: () {
              showSearch(context: context, delegate: ItemSearchDelegate(items: _items));
            },
          ),
          TextButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const UserRequestPage(),
                ),
              );
            },
            child: const Text(
              'My Request',
              style: TextStyle(color: Colors.white, fontSize: 16),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _errorMessage != null
            ? Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(_errorMessage!),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: _loadUserItems,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              )
            : _items.isEmpty
            ? const Center(child: Text('No uploads found for your account.'))
            : ListView.builder(
                itemCount: _items.length,
                itemBuilder: (context, index) {
                  return UserItemCard(item: _items[index]);
                },
              ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const reuploadpage()),
          ).then((_) => _loadUserItems());
        },
        backgroundColor: const Color.fromARGB(255, 0, 120, 215),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}

class UserItemCard extends StatelessWidget {
  final Item item;

  const UserItemCard({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    final imageUrl = item.imageUrls.isNotEmpty ? item.imageUrls.first : null;

    return InkWell(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (context) => ItemDetailPage(item: item)),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: const Color.fromRGBO(0, 0, 0, 0.06),
              blurRadius: 6,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                bottomLeft: Radius.circular(12),
              ),
              child: SizedBox(
                width: 110,
                height: 110,
                child: imageUrl != null
                    ? Image.network(
                        ImageUploadService.resolveImageUrl(imageUrl),
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Container(
                          color: Colors.grey[200],
                          child: const Icon(
                            Icons.broken_image,
                            color: Colors.grey,
                            size: 40,
                          ),
                        ),
                      )
                    : Container(
                        color: Colors.grey[200],
                        child: const Icon(
                          Icons.image,
                          color: Colors.grey,
                          size: 40,
                        ),
                      ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item.category,
                      style: const TextStyle(color: Colors.black54),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item.description ?? 'No description',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.black87),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ItemSearchDelegate extends SearchDelegate {
  final List<Item> items;

  ItemSearchDelegate({required this.items});

  @override
  List<Widget>? buildActions(BuildContext context) {
    return [
      IconButton(
        icon: const Icon(Icons.clear),
        onPressed: () {
          query = '';
        },
      ),
    ];
  }

  @override
  Widget? buildLeading(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back),
      onPressed: () {
        close(context, null);
      },
    );
  }

  @override
  Widget buildResults(BuildContext context) {
    final results = items.where((item) {
      return item.title.toLowerCase().contains(query.toLowerCase()) ||
             (item.description?.toLowerCase().contains(query.toLowerCase()) ?? false) ||
             item.category.toLowerCase().contains(query.toLowerCase());
    }).toList();

    return _buildList(context, results);
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    final suggestions = items.where((item) {
      return item.title.toLowerCase().contains(query.toLowerCase()) ||
             (item.description?.toLowerCase().contains(query.toLowerCase()) ?? false) ||
             item.category.toLowerCase().contains(query.toLowerCase());
    }).toList();

    return _buildList(context, suggestions);
  }

  Widget _buildList(BuildContext context, List<Item> filteredItems) {
    if (filteredItems.isEmpty) {
      return const Center(child: Text('No items found'));
    }

    return ListView.builder(
      itemCount: filteredItems.length,
      itemBuilder: (context, index) {
        return UserItemCard(item: filteredItems[index]);
      },
    );
  }
}
