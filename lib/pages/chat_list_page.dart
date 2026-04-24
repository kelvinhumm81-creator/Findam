import 'package:flutter/material.dart';
import 'package:findamn/pages/chat_page.dart';
import 'package:findamn/services/services.dart';

class ChatListPage extends StatefulWidget {
  const ChatListPage({super.key});

  @override
  State<ChatListPage> createState() => _ChatListPageState();
}

class _ChatListPageState extends State<ChatListPage> {
  late Future<List<ChatThread>> _conversationFuture;

  @override
  void initState() {
    super.initState();
    _conversationFuture = ChatService.getConversationThreads();
  }

  Future<void> _refresh() async {
    setState(() {
      _conversationFuture = ChatService.getConversationThreads();
    });
    await _conversationFuture;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F6FB),
      appBar: AppBar(
        title: const Text(
          'Chats',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
        backgroundColor: const Color(0xFF0078D7),
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 0,
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () async {
              final threads = await _conversationFuture;
              final result = await showSearch(
                context: context,
                delegate: ChatSearchDelegate(threads: threads),
              );
              if (result != null) {
                // Handle result if needed
              }
            },
            tooltip: 'Search chats',
          ),
        ],
      ),
      body: FutureBuilder<List<ChatThread>>(
        future: _conversationFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text(
                  'Unable to load chats: ${snapshot.error}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 15, color: Colors.black87),
                ),
              ),
            );
          }

          final threads = snapshot.data ?? [];
          if (threads.isEmpty) {
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 24),
                children: [
                  const SizedBox(height: 120),
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 16,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: const [
                        Icon(Icons.chat_bubble_outline, size: 64, color: Color(0xFF0078D7)),
                        SizedBox(height: 20),
                        Text(
                          'No chats yet',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 12),
                        Text(
                          'Start a conversation from an item to see your chats here.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 15, color: Colors.black54, height: 1.5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
              itemCount: threads.length,
              separatorBuilder: (_, __) => const SizedBox(height: 14),
              itemBuilder: (context, index) {
                final thread = threads[index];
                final initials = thread.otherUserName
                    .trim()
                    .split(' ')
                    .where((p) => p.isNotEmpty)
                    .map((word) => word[0].toUpperCase())
                    .take(2)
                    .join();
                return Material(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ChatPage(
                            itemId: thread.itemId,
                            receiverId: thread.otherUserId,
                            receiverName: thread.otherUserName,
                            itemTitle: thread.itemTitle,
                          ),
                        ),
                      );
                    },
                    onLongPress: () async {
                      try {
                        if (thread.isPinned) {
                          await ChatService.unpinThread(thread.itemId, thread.otherUserId);
                        } else {
                          await ChatService.pinThread(thread.itemId, thread.otherUserId);
                        }
                        setState(() {
                          _refresh();
                        });
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(thread.isPinned ? 'Unpinned' : 'Pinned')),
                        );
                      } catch (e) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Failed to ${thread.isPinned ? 'unpin' : 'pin'}: $e')),
                        );
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.04),
                            blurRadius: 12,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Row(
                        children: [
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              if (thread.otherUserAvatarUrl.isNotEmpty)
                                CircleAvatar(
                                  radius: 28,
                                  backgroundImage: NetworkImage(thread.otherUserAvatarUrl),
                                  backgroundColor: const Color(0xFFDCF1FF),
                                )
                              else
                                CircleAvatar(
                                  radius: 28,
                                  backgroundColor: const Color(0xFFDCF1FF),
                                  child: Text(
                                    initials.isEmpty ? 'U' : initials,
                                    style: const TextStyle(
                                      color: Color(0xFF0078D7),
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                ),
                              if (thread.unreadCount > 0)
                                Positioned(
                                  right: -4,
                                  top: -4,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF0078D7),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: Colors.white, width: 2),
                                    ),
                                    child: Text(
                                      thread.unreadCount > 99
                                          ? '99+'
                                          : '${thread.unreadCount}',
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  thread.otherUserName,
                                  style: const TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF0078D7).withOpacity(0.08),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Text(
                                    thread.itemTitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13,
                                      color: Color(0xFF0078D7),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  thread.lastMessage,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.grey[700],
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _formatTime(thread.lastActivity),
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: Colors.black45,
                                ),
                              ),
                              if (thread.unreadCount > 0)
                                Container(
                                  margin: const EdgeInsets.only(top: 8),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF0078D7),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    thread.unreadCount > 99
                                        ? '99+'
                                        : '${thread.unreadCount}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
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
              },
            ),
          );
        },
      ),
    );
  }

  String _formatTime(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);
    if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m';
    }
    if (difference.inHours < 24) {
      return '${difference.inHours}h';
    }
    return '${timestamp.month}/${timestamp.day}/${timestamp.year}';
  }
}

class ChatSearchDelegate extends SearchDelegate {
  final List<ChatThread> threads;

  ChatSearchDelegate({required this.threads});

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
    final results = threads.where((thread) {
      return thread.otherUserName.toLowerCase().contains(query.toLowerCase()) ||
             thread.itemTitle.toLowerCase().contains(query.toLowerCase()) ||
             thread.lastMessage.toLowerCase().contains(query.toLowerCase());
    }).toList();

    return _buildList(context, results);
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    final suggestions = threads.where((thread) {
      return thread.otherUserName.toLowerCase().contains(query.toLowerCase()) ||
             thread.itemTitle.toLowerCase().contains(query.toLowerCase()) ||
             thread.lastMessage.toLowerCase().contains(query.toLowerCase());
    }).toList();

    return _buildList(context, suggestions);
  }

  TextSpan _highlightText(String text) {
    final lowerText = text.toLowerCase();
    final lowerQuery = query.toLowerCase();
    if (query.isEmpty || !lowerText.contains(lowerQuery)) {
      return TextSpan(text: text, style: const TextStyle(color: Colors.black87));
    }

    final spans = <TextSpan>[];
    int start = 0;
    int index;
    while ((index = lowerText.indexOf(lowerQuery, start)) != -1) {
      if (index > start) {
        spans.add(TextSpan(text: text.substring(start, index), style: const TextStyle(color: Colors.black87)));
      }
      spans.add(TextSpan(
        text: text.substring(index, index + query.length),
        style: const TextStyle(color: Color(0xFF0078D7), fontWeight: FontWeight.bold),
      ));
      start = index + query.length;
    }
    if (start < text.length) {
      spans.add(TextSpan(text: text.substring(start), style: const TextStyle(color: Colors.black87)));
    }

    return TextSpan(children: spans);
  }

  Widget _buildList(BuildContext context, List<ChatThread> filteredThreads) {
    if (filteredThreads.isEmpty) {
      return const Center(child: Text('No chats found'));
    }

    return ListView.separated(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      itemCount: filteredThreads.length,
      separatorBuilder: (_, __) => const SizedBox(height: 14),
      itemBuilder: (context, index) {
        final thread = filteredThreads[index];
        final initials = thread.otherUserName
            .trim()
            .split(' ')
            .where((p) => p.isNotEmpty)
            .map((word) => word[0].toUpperCase())
            .take(2)
            .join();
        return Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () {
              close(context, thread);
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ChatPage(
                    itemId: thread.itemId,
                    receiverId: thread.otherUserId,
                    receiverName: thread.otherUserName,
                    itemTitle: thread.itemTitle,
                  ),
                ),
              );
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 12,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      if (thread.otherUserAvatarUrl.isNotEmpty)
                        CircleAvatar(
                          radius: 28,
                          backgroundImage: NetworkImage(thread.otherUserAvatarUrl),
                          backgroundColor: const Color(0xFFDCF1FF),
                        )
                      else
                        CircleAvatar(
                          radius: 28,
                          backgroundColor: const Color(0xFFDCF1FF),
                          child: Text(
                            initials.isEmpty ? 'U' : initials,
                            style: const TextStyle(
                              color: Color(0xFF0078D7),
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                        ),
                      if (thread.unreadCount > 0)
                        Positioned(
                          right: -4,
                          top: -4,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0078D7),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                            child: Text(
                              thread.unreadCount > 99
                                  ? '99+'
                                  : '${thread.unreadCount}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        RichText(
                          text: _highlightText(thread.otherUserName),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0078D7).withOpacity(0.08),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            thread.itemTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              color: Color(0xFF0078D7),
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        RichText(
                          text: _highlightText(thread.lastMessage),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _formatTime(thread.lastActivity),
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.black45,
                        ),
                      ),
                      if (thread.hasUnread)
                        Container(
                          margin: const EdgeInsets.only(top: 8),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0078D7),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text(
                            'New',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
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
      },
    );
  }

  String _formatTime(DateTime timestamp) {
    final now = DateTime.now();
    final difference = now.difference(timestamp);
    if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m';
    }
    if (difference.inHours < 24) {
      return '${difference.inHours}h';
    }
    return '${timestamp.month}/${timestamp.day}/${timestamp.year}';
  }
}
