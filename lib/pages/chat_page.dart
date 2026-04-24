import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as path;
import 'package:url_launcher/url_launcher.dart';
import 'package:findamn/models/models.dart';
import 'package:findamn/pages/item_detail_page.dart';
import 'package:findamn/services/services.dart';

class ChatPage extends StatefulWidget {
  final String itemId;
  final String receiverId;
  final String receiverName;
  final String itemTitle;

  const ChatPage({
    super.key,
    required this.itemId,
    required this.receiverId,
    required this.receiverName,
    required this.itemTitle,
  });

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final TextEditingController _messageController = TextEditingController();
  late final ScrollController _scrollController;
  bool _isSending = false;
  String _messageText = '';
  Timer? _presenceTimer;
  Timer? _typingTimer;
  bool _isTyping = false;
  String? _currentUserId;

  static const Color _primaryColor = Color(0xFF0078D7);

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController();
    _currentUserId = AuthService.getCurrentUser()?.id;
    _setUserActive(true);
    _startPresenceHeartbeat();
    _messageController.addListener(_onTyping);
  }

  @override
  void dispose() {
    _presenceTimer?.cancel();
    _typingTimer?.cancel();
    _setTypingStatus(false);
    _setUserActive(false);
    _scrollController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _startPresenceHeartbeat() async {
    _presenceTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      _setUserActive(true);
    });
  }

  Future<void> _setUserActive(bool isActive) async {
    try {
      await UserProfileService.updateActiveStatus(isActive);
    } catch (_) {
      // ignore
    }
  }

  Future<void> _setTypingStatus(bool isTyping) async {
    if (_isTyping == isTyping) return;
    _isTyping = isTyping;
    try {
      await ChatService.setTypingStatus(widget.itemId, widget.receiverId, isTyping);
    } catch (_) {
      // ignore
    }
  }

  void _onTyping() {
    if (_messageController.text.isNotEmpty && !_isTyping) {
      _setTypingStatus(true);
    }
    _typingTimer?.cancel();
    _typingTimer = Timer(const Duration(seconds: 3), () {
      _setTypingStatus(false);
    });
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

  List<Widget> _buildConversationWidgets(List<ChatMessage> messages, String? currentUserId) {
    final widgets = <Widget>[];
    DateTime? lastDate;

    for (final message in messages) {
      final localCreatedAt = message.createdAt.toLocal();
      final messageDate = DateTime(
        localCreatedAt.year,
        localCreatedAt.month,
        localCreatedAt.day,
      );

      if (lastDate == null || messageDate != lastDate) {
        widgets.add(_buildDateSeparator(localCreatedAt));
        lastDate = messageDate;
      }

      final isMine = message.senderId == currentUserId;
      widgets.add(_buildChatBubble(message, isMine));
    }

    return widgets;
  }

  Widget _buildDateSeparator(DateTime timestamp) {
    final now = DateTime.now();
    final localTimestamp = timestamp.toLocal();
    final date = DateTime(localTimestamp.year, localTimestamp.month, localTimestamp.day);
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    String label;
    if (date == today) {
      label = 'Today';
    } else if (date == yesterday) {
      label = 'Yesterday';
    } else {
      label = '${timestamp.month}/${timestamp.day}/${timestamp.year}';
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.black54,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _sendMessage() async {
    final message = _messageController.text.trim();
    if (message.isEmpty) return;

    setState(() {
      _isSending = true;
    });

    try {
      await ChatService.sendMessage(
        itemId: widget.itemId,
        receiverId: widget.receiverId,
        message: message,
        messageType: ChatMessageType.text,
        encryptMessage: true,
      );
      _messageController.clear();
      _setTypingStatus(false);
      if (mounted) {
        setState(() {
          _messageText = '';
        });
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Send failed: $e')));
    } finally {
      if (mounted) {
        setState(() {
          _isSending = false;
        });
      }
    }
  }

  Future<void> _sendAttachment(
    Uint8List bytes,
    String fileName,
    String? extension,
    ChatMessageType messageType,
  ) async {
    setState(() {
      _isSending = true;
    });

    try {
      final uploadResult = await ChatService.uploadChatAttachment(
        widget.itemId,
        widget.receiverId,
        bytes,
        fileName,
        extension,
      );

      await ChatService.sendMessage(
        itemId: widget.itemId,
        receiverId: widget.receiverId,
        message: fileName,
        messageType: messageType,
        attachmentUrl: uploadResult.publicUrl,
        mimeType: uploadResult.mimeType,
        encryptMessage: false,
        encryptionIv: uploadResult.encryptionIv,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Attachment send failed: $e')));
    } finally {
      if (mounted) {
        setState(() {
          _isSending = false;
        });
      }
    }
  }

  Future<void> _openItemDetail() async {
    try {
      final item = await ItemService.getItemById(widget.itemId);
      if (item == null) return;
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ItemDetailPage(item: item),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to open item detail: $e')),
      );
    }
  }

  Future<void> _pickImage() async {
    final pickedFile = await ImagePicker().pickImage(
      source: ImageSource.gallery,
    );
    if (pickedFile == null) return;
    final bytes = await pickedFile.readAsBytes();
    await _sendAttachment(
      bytes,
      path.basename(pickedFile.path),
      path.extension(pickedFile.path).replaceFirst('.', ''),
      ChatMessageType.image,
    );
  }

  Future<void> _pickImageFromCamera() async {
    final pickedFile = await ImagePicker().pickImage(
      source: ImageSource.camera,
    );
    if (pickedFile == null) return;
    final bytes = await pickedFile.readAsBytes();
    await _sendAttachment(
      bytes,
      path.basename(pickedFile.path),
      path.extension(pickedFile.path).replaceFirst('.', ''),
      ChatMessageType.image,
    );
  }

  Future<void> _pickVideo() async {
    final pickedFile = await ImagePicker().pickVideo(
      source: ImageSource.gallery,
    );
    if (pickedFile == null) return;
    final bytes = await pickedFile.readAsBytes();
    await _sendAttachment(
      bytes,
      path.basename(pickedFile.path),
      path.extension(pickedFile.path).replaceFirst('.', ''),
      ChatMessageType.video,
    );
  }

  Future<void> _pickAudio() async {
    // audio picking requires file_picker; if not available, fall back to an error message.
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Audio file picking requires file_picker dependency.'),
      ),
    );
  }

  Future<void> _pickFile() async {
    // generic file picking requires file_picker; if not available, fall back to an error message.
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Generic file picking requires file_picker dependency.'),
      ),
    );
  }

  void _showEmojiPicker() {
    final emojis = [
      '😀', '😂', '😊', '😍', '🥰', '😘', '😉', '😎', '🤔', '😮',
      '😢', '😭', '😤', '😡', '🥺', '😴', '🤤', '🤗', '🤐', '🤨',
      '👍', '👎', '👌', '✌️', '🤞', '👏', '🙌', '🤝', '🙏', '💪',
      '❤️', '💔', '💕', '💖', '💗', '💘', '💙', '💚', '💛', '💜',
      '🖤', '🤍', '🤎', '💯', '🔥', '⭐', '✨', '💫', '🎉', '🎊',
    ];

    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        height: 300,
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Text('Select Emoji', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            Expanded(
              child: GridView.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 8,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                ),
                itemCount: emojis.length,
                itemBuilder: (context, index) {
                  return GestureDetector(
                    onTap: () {
                      Navigator.pop(context);
                      setState(() {
                        _messageText += emojis[index];
                      });
                    },
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(emojis[index], style: const TextStyle(fontSize: 24)),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAttachmentSheet() {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Attach', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildAttachmentOption(Icons.camera_alt, 'Camera', () {
                  Navigator.pop(context);
                  _pickImageFromCamera();
                }),
                _buildAttachmentOption(Icons.photo, 'Gallery', () {
                  Navigator.pop(context);
                  _pickImage();
                }),
                _buildAttachmentOption(Icons.videocam, 'Video', () {
                  Navigator.pop(context);
                  _pickVideo();
                }),
                _buildAttachmentOption(Icons.mic, 'Audio', () {
                  Navigator.pop(context);
                  _pickAudio();
                }),
                _buildAttachmentOption(Icons.insert_drive_file, 'File', () {
                  Navigator.pop(context);
                  _pickFile();
                }),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAttachmentOption(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: _primaryColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: _primaryColor, size: 30),
          ),
          const SizedBox(height: 8),
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF2F2F7),
      appBar: AppBar(
        backgroundColor: _primaryColor,
        iconTheme: const IconThemeData(color: Colors.white),
        elevation: 1,
        titleSpacing: 0,
        title: StreamBuilder<FindamUser?>(
          stream: UserProfileService.listenToUserProfile(widget.receiverId),
          builder: (context, snapshot) {
            final user = snapshot.data;
            final isActive = user != null &&
                user.isActive &&
                user.lastActiveAt != null &&
                DateTime.now().difference(user.lastActiveAt!).inSeconds < 30;
            return Row(
              children: [
                if (user?.avatarUrl?.isNotEmpty ?? false)
                  CircleAvatar(
                    radius: 18,
                    backgroundImage: NetworkImage(user!.avatarUrl!),
                  )
                else
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: Colors.white24,
                    child: Text(
                      widget.receiverName.isNotEmpty
                          ? widget.receiverName[0].toUpperCase()
                          : 'U',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Chat with ${widget.receiverName}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.itemTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: Colors.white70,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: isActive ? Colors.greenAccent.withOpacity(0.2) : Colors.white24,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          isActive ? 'Active now' : 'Offline',
                          style: TextStyle(
                            fontSize: 11,
                            color: isActive ? Colors.green.shade900 : Colors.white70,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: _openItemDetail,
            tooltip: 'View item',
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Container(
              color: const Color(0xFFF2F2F7),
              child: StreamBuilder<List<ChatMessage>>(
                stream: ChatService.listenToConversation(
                  widget.itemId,
                  _currentUserId ?? AuthService.getCurrentUser()?.id ?? '',
                  widget.receiverId,
                ),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(child: Text('Error: ${snapshot.error}'));
                  }

                  final messages = snapshot.data ?? [];
                  final currentUserId =
                      _currentUserId ?? AuthService.getCurrentUser()?.id;

                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    _scrollToBottom();
                  });

                  final conversationWidgets = _buildConversationWidgets(messages, currentUserId);

                  return ListView(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 20,
                    ),
                    children: conversationWidgets,
                  );
                },
              ),
            ),
          ),
          StreamBuilder<bool>(
            stream: ChatService.listenToTypingStatus(widget.itemId, widget.receiverId),
            builder: (context, snapshot) {
              final isTyping = snapshot.data ?? false;
              if (!isTyping) return const SizedBox.shrink();
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                color: const Color(0xFFF2F2F7),
                child: Row(
                  children: [
                    Text(
                      '${widget.receiverName} is typing...',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade600,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          Container(
            decoration: const BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black12,
                  blurRadius: 10,
                  offset: Offset(0, -2),
                ),
              ],
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    _buildAttachmentAction(
                      icon: Icons.add,
                      label: '',
                      onPressed: _showAttachmentSheet,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F2F6),
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _messageController,
                                onChanged: (value) {
                                  setState(() {
                                    _messageText = value;
                                  });
                                },
                                decoration: InputDecoration(
                                  hintText: 'Type a message...',
                                  border: InputBorder.none,
                                  suffixIcon: IconButton(
                                    icon: const Icon(
                                      Icons.emoji_emotions_outlined,
                                      color: Colors.grey,
                                    ),
                                    onPressed: _showEmojiPicker,
                                  ),
                                ),
                                minLines: 1,
                                maxLines: 4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _messageText.trim().isNotEmpty
                            ? _primaryColor
                            : Colors.grey.shade300,
                      ),
                      child: IconButton(
                        icon: _isSending
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(
                                Icons.send,
                                color: Colors.white,
                              ),
                        onPressed: _isSending || _messageText.trim().isEmpty
                            ? null
                            : _sendMessage,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAttachmentAction({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onPressed,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.grey.shade300),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: _primaryColor, size: 18),
            if (label.isNotEmpty) ...[
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.grey.shade800,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildChatBubble(ChatMessage message, bool isMine) {
    final bubbleGradient = isMine
        ? const LinearGradient(
            colors: [
              Color(0xFFD6E9FF),
              Color(0xFFB8D8FF),
            ],
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
          )
        : null;
    final bubbleColor = isMine ? const Color(0xFFD6E9FF) : Colors.white;
    final messageTextColor = Colors.black87;
    final timeColor = isMine ? Colors.blueGrey.shade700 : Colors.black45;
    final radius = BorderRadius.only(
      topLeft: const Radius.circular(16),
      topRight: const Radius.circular(16),
      bottomLeft: Radius.circular(isMine ? 16 : 4),
      bottomRight: Radius.circular(isMine ? 4 : 16),
    );
    final time = '${message.createdAt.toLocal().hour.toString().padLeft(2, '0')}:${message.createdAt.toLocal().minute.toString().padLeft(2, '0')}';
    final statusText = isMine
        ? (message.isRead ? 'Read' : 'Sent')
        : '';
    final statusColor = message.isRead ? Colors.blue.shade700 : Colors.grey.shade600;

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              margin: const EdgeInsets.symmetric(vertical: 6),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: bubbleColor,
                gradient: bubbleGradient,
                borderRadius: radius,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.04),
                    blurRadius: 5,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (message.messageType != ChatMessageType.text)
                    _buildAttachmentPreview(message),
                  if (message.messageType == ChatMessageType.text)
                    FutureBuilder<String>(
                      future: ChatService.decryptChatMessage(message),
                      builder: (context, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const Text('Decrypting...');
                        }
                        if (snapshot.hasError) {
                          return Text('Unable to decrypt message: ${snapshot.error}');
                        }
                        return Text(
                          snapshot.data ?? '',
                          style: TextStyle(
                            fontSize: 15,
                            color: messageTextColor,
                            height: 1.4,
                          ),
                        );
                      },
                    ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        time,
                        style: TextStyle(fontSize: 13, color: timeColor),
                      ),
                      if (isMine) ...[
                        const SizedBox(width: 6),
                        Icon(
                          Icons.done_all,
                          size: 14,
                          color: statusColor,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          statusText,
                          style: TextStyle(
                            fontSize: 12,
                            color: statusColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            Positioned(
              bottom: 6,
              right: isMine ? -6 : null,
              left: isMine ? null : -6,
              child: _buildBubbleTail(
                isMine,
                bubbleGradient != null ? const Color(0xFFB8D8FF) : bubbleColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBubbleTail(bool isMine, Color bubbleColor) {
    return CustomPaint(
      size: const Size(12, 12),
      painter: BubbleTailPainter(isMine: isMine, color: bubbleColor),
    );
  }

  Widget _buildAttachmentPreview(ChatMessage message) {
    if (message.attachmentUrl == null) {
      return const SizedBox.shrink();
    }

    if (message.messageType == ChatMessageType.image) {
      if (message.isEncrypted && message.encryptionIv != null) {
        return FutureBuilder<Uint8List>(
          future: ChatService.downloadEncryptedAttachment(
            message.attachmentUrl!,
            message.encryptionIv!,
            message.itemId,
            message.senderId,
            widget.receiverId,
          ),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const SizedBox(
                width: 120,
                height: 120,
                child: Center(child: CircularProgressIndicator()),
              );
            }
            if (snapshot.hasError) {
              return const Text('Failed to load image');
            }
            return GestureDetector(
              onTap: () {
                showDialog(
                  context: context,
                  builder: (_) => Dialog(
                    child: Image.memory(snapshot.data!),
                  ),
                );
              },
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.memory(
                  snapshot.data!,
                  width: 180,
                  height: 180,
                  fit: BoxFit.cover,
                ),
              ),
            );
          },
        );
      }
      return GestureDetector(
        onTap: () {
          showDialog(
            context: context,
            builder: (_) => Dialog(
              child: Image.network(ImageUploadService.resolveImageUrl(message.attachmentUrl!)),
            ),
          );
        },
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Image.network(
            ImageUploadService.resolveImageUrl(message.attachmentUrl!),
            width: 180,
            height: 180,
            fit: BoxFit.cover,
          ),
        ),
      );
    }

    // For other types, make them tappable to launch URL
    return GestureDetector(
      onTap: () async {
        final url = message.attachmentUrl!;
        if (await canLaunchUrl(Uri.parse(url))) {
          await launchUrl(Uri.parse(url));
        }
      },
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              message.messageType == ChatMessageType.video
                  ? Icons.videocam
                  : message.messageType == ChatMessageType.audio
                  ? Icons.mic
                  : Icons.insert_drive_file,
              size: 24,
              color: Colors.black54,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                path.basename(message.message),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 14),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class BubbleTailPainter extends CustomPainter {
  final bool isMine;
  final Color color;

  BubbleTailPainter({required this.isMine, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final path = Path();

    if (isMine) {
      // Right-pointing tail
      path.moveTo(0, 0);
      path.lineTo(12, 6);
      path.lineTo(0, 12);
      path.close();
    } else {
      // Left-pointing tail
      path.moveTo(12, 0);
      path.lineTo(0, 6);
      path.lineTo(12, 12);
      path.close();
    }

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
