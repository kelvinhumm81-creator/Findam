import 'package:flutter/material.dart';

void main() {
  runApp(const MyApp());
}

// Entry point of the app
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: const UserRequestPage(),
    );
  }
}

class UserRequestPage extends StatelessWidget {
  const UserRequestPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 245, 248, 250),
      appBar: AppBar(
        backgroundColor: const Color.fromARGB(255, 0, 120, 215),
        title: const Text(
          'My Request',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionTitle(title: 'Documents', icon: Icons.file_copy),
            VerticalListSection(items: getDocuments()),

            const SizedBox(height: 15),

            const SectionTitle(title: 'Jewelries', icon: Icons.diamond),
            VerticalListSection(items: getJewelries()),

            const SizedBox(height: 15),

            const SectionTitle(title: 'Electronics', icon: Icons.devices),
            VerticalListSection(items: getElectronics()),
          ],
        ),
      ),
    );
  }

  static List<Map<String, String>> getDocuments() {
    return [
      {'title': 'License', 'subtitle': 'Tiko | Roy | 675675781'},
      {'title': 'ID Card', 'subtitle': 'Limbe | Linus | 658670681'},
      {'title': 'Birth Certificate', 'subtitle': 'Buea | Promise | 670456576'},
      {'title': 'Passport', 'subtitle': 'Douala | Rose | 68043456'},
    ];
  }

  static List<Map<String, String>> getJewelries() {
    return [
      {'title': 'Ring', 'subtitle': 'Douala | Mikel | 679895608'},
      {'title': 'Shoes', 'subtitle': 'Buea | Lyen | 654567681'},
      {'title': 'Bags', 'subtitle': 'Bamenda | Nathan | 657850681'},
    ];
  }

  static List<Map<String, String>> getElectronics() {
    return [
      {'title': 'Camera', 'subtitle': 'Mutengene | Marcus | 672555681'},
      {'title': 'Earpods', 'subtitle': 'Tiko | Martha | 6542334681'},
      {'title': 'Smartwatch', 'subtitle': 'Kumba | Esther | 675645642'},
      {'title': 'Phone', 'subtitle': 'Mamfe | Peterson | 657565445'},
    ];
  }
}

class SectionTitle extends StatelessWidget {
  final String title;
  final IconData icon;

  const SectionTitle({super.key, required this.title, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: const Color.fromARGB(255, 0, 120, 215), size: 24),
        const SizedBox(width: 8),
        Text(
          title,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
      ],
    );
  }
}

class VerticalListSection extends StatelessWidget {
  final List<Map<String, String>> items;

  const VerticalListSection({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      shrinkWrap: true, // Ensures it takes only the required space
      physics: const ClampingScrollPhysics(), // Improves performance
      itemCount: items.length,
      itemBuilder: (context, index) {
        return ItemCard(key: ValueKey(index), item: items[index]);
      },
    );
  }
}

class ItemCard extends StatelessWidget {
  final Map<String, String> item;

  const ItemCard({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity, // Full width
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.blueGrey.withValues(alpha: 0.3)), // Light border
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 6,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            item['title']!,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            item['subtitle']!,
            style: const TextStyle(fontSize: 14, color: Colors.black54),
          ),
        ],
      ),
    );
  }
}
