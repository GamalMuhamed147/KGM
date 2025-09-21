import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:intl/intl.dart';
import 'package:emoji_picker_flutter/emoji_picker_flutter.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';


class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final ImagePicker _picker = ImagePicker();
  bool _showEmojiPicker = false;
  String? username;
  bool _isTyping = false;

  @override
  void initState() {
    super.initState();
    _fetchUsername();
    _markMessagesAsRead();
  }
  Future<void> _requestCameraPermission() async {
    final cameraStatus = await Permission.camera.status;
    if (!cameraStatus.isGranted) {
      await Permission.camera.request();
    }

    final photosStatus = await Permission.photos.status;
    if (!photosStatus.isGranted) {
      await Permission.photos.request();
    }
  }

  Future<void> _fetchUsername() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final userDoc = await FirebaseFirestore.instance
        .collection('users')
        .where('email', isEqualTo: user.email)
        .limit(1)
        .get();

    setState(() {
      username = userDoc.docs.isNotEmpty
          ? userDoc.docs.first['username'] ?? user.email
          : user.email;
    });
  }

  void _sendMessage() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || _controller.text.trim().isEmpty) return;

    await FirebaseFirestore.instance.collection('messages').add({
      'text': _controller.text.trim(),
      'sender': username ?? user.email,
      'timestamp': FieldValue.serverTimestamp(),
      'isRead': false,
    });

    _controller.clear();
    _setTyping(false);
    _scrollToBottom();
    setState(() => _showEmojiPicker = false);
  }

  Future<void> _pickAndSendImage() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    await _requestCameraPermission();

    final pickedFile = await _picker.pickImage(source: ImageSource.camera);
    if (pickedFile == null) return;

    final file = File(pickedFile.path);
    final bytes = await file.readAsBytes();

    // ✅ تصغير حجم الصورة
    final originalImage = img.decodeImage(bytes);
    if (originalImage == null) return;

    final resizedImage = img.copyResize(originalImage, width: 800);

    final tempDir = await getTemporaryDirectory();
    final resizedFile = File('${tempDir.path}/${DateTime.now().millisecondsSinceEpoch}.jpg');
    await resizedFile.writeAsBytes(img.encodeJpg(resizedImage, quality: 70));

    // ✅ أولاً: أضف رسالة مؤقتة في Firestore
    final docRef = await FirebaseFirestore.instance.collection('messages').add({
      'imageUrl': null,
      'sender': username ?? user.email,
      'timestamp': FieldValue.serverTimestamp(),
      'isRead': false,
      'isUploading': true,
    });

    try {
      // ✅ ثانياً: ارفع الصورة إلى Firebase Storage
      final fileName = resizedFile.path.split('/').last;
      final storageRef = FirebaseStorage.instance.ref().child('chat_images/$fileName');
      final uploadTask = await storageRef.putFile(resizedFile);
      final imageUrl = await uploadTask.ref.getDownloadURL();

      // ✅ ثالثاً: حدّث الرسالة برابط الصورة
      await docRef.update({
        'imageUrl': imageUrl,
        'isUploading': FieldValue.delete(),
      });

      print('📸 Uploaded image: $imageUrl');
    } catch (e) {
      print('❌ Failed to upload image: $e');
      await docRef.delete(); // امسح الرسالة المؤقتة لو حصل خطأ
    }

    _scrollToBottom();
  }



  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 300), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  String formatTime(Timestamp? timestamp) {
    if (timestamp == null) return '';
    final date = timestamp.toDate();
    return DateFormat('hh:mm a').format(date);
  }

  String formatDate(Timestamp? timestamp) {
    if (timestamp == null) return '';
    final date = timestamp.toDate();
    return DateFormat('d MMM yyyy').format(date);
  }

  void _setTyping(bool typing) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    _isTyping = typing;
    await FirebaseFirestore.instance.collection('typing').doc(user.uid).set({
      'typing': typing,
      'username': username ?? user.email,
    });
  }

  void _markMessagesAsRead() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final unreadMessages = await FirebaseFirestore.instance
        .collection('messages')
        .where('isRead', isEqualTo: false)
        .get();

    for (var doc in unreadMessages.docs) {
      if (doc['sender'] != (username ?? user.email)) {
        doc.reference.update({'isRead': true});
      }
    }
  }

  String _getUserImageFilename(String sender) {
    final name = sender.toLowerCase().replaceAll(' ', '');
    switch (name) {
      case 'jamal':
      case 'user_jamal':
        return 'user_jamal.png';
      case 'abdo':
      case 'user_abdo':
        return 'user_abdo.png';
      case 'abukhaled':
      case 'user_abukhaled':
        return 'user_abuKhaled.png';
      case 'nour':
        return 'user_nour.png';
      case 'sherif':
        return 'user_sherif.png';
      case 'shoeb':
        return 'user_shoeb.png';
      case 'waleed':
        return 'user_waleed.png';
      case 'watheq':
        return 'user_watheq.png';
      case 'khaled':
        return 'user_khaled.png';
      default:
        return 'logo.png';
    }
  }

  void _showMessageOptions({
    required String messageId,
    required String messageText,
    required bool isMe,
  }) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Wrap(
        children: [
          ListTile(
            leading: const Icon(Icons.copy),
            title: const Text('Copy'),
            onTap: () {
              Navigator.pop(context);
              Clipboard.setData(ClipboardData(text: messageText));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Message copied')),
              );
            },
          ),
          if (isMe)
            ListTile(
              leading: const Icon(Icons.edit),
              title: const Text('Edit'),
              onTap: () {
                Navigator.pop(context);
                _editMessage(messageId, messageText);
              },
            ),
          if (isMe)
            ListTile(
              leading: const Icon(Icons.delete),
              title: const Text('Delete'),
              onTap: () async {
                Navigator.pop(context);
                await FirebaseFirestore.instance
                    .collection('messages')
                    .doc(messageId)
                    .delete();
              },
            ),
          if (!isMe) const Divider(),
          if (!isMe)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Text("React", style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          if (!isMe)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: ['👍', '❤️', '😂', '😮', '😢', '😡'].map((emoji) {
                return IconButton(
                  onPressed: () async {
                    if (username == null) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Please wait... loading username')),
                      );
                      return;
                    }

                    Navigator.pop(context);
                    final docRef = FirebaseFirestore.instance.collection('messages').doc(messageId);
                    final snapshot = await docRef.get();

                    final currentReactions = Map<String, dynamic>.from(
                      snapshot.data()?['reactions'] ?? {},
                    );

                    final userReactedWithSameEmoji = currentReactions[username] == emoji;

                    if (userReactedWithSameEmoji) {
                      currentReactions.remove(username);
                    } else {
                      currentReactions[username!] = emoji;
                    }

                    await docRef.set({
                      'reactions': currentReactions,
                    }, SetOptions(merge: true));

                    print('User $username reacted with $emoji');
                  },
                  icon: Text(emoji, style: const TextStyle(fontSize: 24)),
                );
              }).toList(),
            )
        ],
      ),
    );
  }

  void _editMessage(String messageId, String currentText) {
    final editController = TextEditingController(text: currentText);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Message'),
        content: TextField(
          controller: editController,
          maxLines: null,
          decoration: const InputDecoration(hintText: 'Edit your message'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              final newText = editController.text.trim();
              if (newText.isNotEmpty) {
                await FirebaseFirestore.instance
                    .collection('messages')
                    .doc(messageId)
                    .update({'text': newText});
              }
              Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('KGM Chat'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(20),
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('typing').snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const SizedBox(height: 20);
              final typingUsers = snapshot.data!.docs.where((doc) =>
              doc['typing'] == true && doc['username'] != username);
              if (typingUsers.isNotEmpty) {
                final typingUser = typingUsers.first['username'];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    '$typingUser is typing...',
                    style: const TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                );
              }
              return const SizedBox(height: 20);
            },
          ),
        ),
      ),
      body: Container(
        color: Colors.grey[200],
        child: Column(
          children: [
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('messages')
                    .orderBy('timestamp', descending: false)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final messages = snapshot.data!.docs;
                  String? lastDate;

                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    _scrollToBottom();
                  });

                  return ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(12),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final data =
                      messages[index].data() as Map<String, dynamic>;
                      final isMe = data['sender'] == username;
                      final timestamp = data['timestamp'] as Timestamp?;
                      final dateStr = formatDate(timestamp);
                      final timeStr = formatTime(timestamp);

                      List<Widget> widgets = [];

                      if (lastDate != dateStr) {
                        lastDate = dateStr;
                        widgets.add(
                          Center(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Text(
                                dateStr,
                                style: const TextStyle(
                                  color: Colors.grey,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                        );
                      }

                      widgets.add(
                        Align(
                          alignment: isMe
                              ? Alignment.centerRight
                              : Alignment.centerLeft,
                          child: GestureDetector(
                            onLongPress: () => _showMessageOptions(
                              messageId: messages[index].id,
                              messageText: data['text'] ?? '',
                              isMe: isMe,
                            ),
                            child: Container(
                              margin: const EdgeInsets.symmetric(vertical: 6),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 8),
                              decoration: BoxDecoration(
                                color: isMe
                                    ? Colors.blue[200]
                                    : Colors.grey[100],
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (!isMe)
                                    CircleAvatar(
                                      radius: 16,
                                      backgroundImage: AssetImage(
                                          'lib/assets/${_getUserImageFilename(data['sender'])}'),
                                    ),
                                  if (!isMe) const SizedBox(width: 8),
                                  Flexible(
                                    child: Column(
                                      crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                      children: [
                                        if (!isMe)
                                          Text(
                                            data['sender'] ?? '',
                                            style: const TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 12),
                                          ),
                                        if (data['isUploading'] == true)
                                          Padding(
                                            padding: const EdgeInsets.only(top: 8),
                                            child: SizedBox(
                                              width: 200,
                                              height: 150,
                                              child: Center(child: CircularProgressIndicator()),
                                            ),
                                          )
                                        else if (data['imageUrl'] != null)
                                          Padding(
                                            padding: const EdgeInsets.only(top: 8),
                                            child: Image.network(
                                              data['imageUrl'],
                                              width: 200,
                                              fit: BoxFit.cover,
                                            ),
                                          )
                                        else
                                          Text(data['text'] ?? ''),
                                        if (data.containsKey('reactions') && data['reactions'] != null)
                                          Padding(
                                            padding: const EdgeInsets.only(top: 6),
                                            child: Wrap(
                                              spacing: 6,
                                              children: () {
                                                final reactions = Map<String, dynamic>.from(data['reactions']);
                                                final Map<String, List<String>> grouped = {};

                                                reactions.forEach((user, emoji) {
                                                  if (!grouped.containsKey(emoji)) {
                                                    grouped[emoji] = [];
                                                  }
                                                  grouped[emoji]!.add(user);
                                                });

                                                return grouped.entries.map((entry) {
                                                  final emoji = entry.key;
                                                  final users = entry.value;
                                                  final reactedByMe = username != null && users.contains(username);

                                                  return GestureDetector(
                                                    onTap: () async {
                                                      final docRef = FirebaseFirestore.instance.collection('messages').doc(
                                                        (data as DocumentSnapshot).id,
                                                      );

                                                      if (reactedByMe) {
                                                        reactions.remove(username);
                                                      } else {
                                                        reactions[username!] = emoji;
                                                      }

                                                      await docRef.set({'reactions': reactions}, SetOptions(merge: true));
                                                    },
                                                    child: Container(
                                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                                      decoration: BoxDecoration(
                                                        color: reactedByMe ? Colors.orange[100] : Colors.white,
                                                        borderRadius: BorderRadius.circular(16),
                                                        border: Border.all(color: Colors.grey.shade300),
                                                      ),
                                                      child: Text('$emoji ${users.length}'),
                                                    ),
                                                  );
                                                }).toList();
                                              }(),
                                            ),
                                          ),


                                        const SizedBox(height: 4),
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              timeStr,
                                              style: const TextStyle(
                                                  fontSize: 10,
                                                  color: Colors.black54),
                                            ),
                                            if (isMe)
                                              Icon(
                                                data['isRead'] == true
                                                    ? Icons.done_all
                                                    : Icons.check,
                                                size: 16,
                                                color: data['isRead'] == true
                                                    ? Colors.blue
                                                    : Colors.black45,
                                              )
                                          ],
                                        )
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: widgets,
                      );
                    },
                  );
                },
              ),
            ),
            const Divider(height: 1),
            if (_showEmojiPicker)
              SizedBox(
                height: 250,
                child: EmojiPicker(
                  onEmojiSelected: (category, emoji) {
                    _controller.text += emoji.emoji;
                  },
                  config: const Config(
                    columns: 7,
                    emojiSizeMax: 32,
                    bgColor: Color(0xFFF2F2F2),
                    indicatorColor: Colors.blue,
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.camera_alt),
                    onPressed: _pickAndSendImage,
                  ),
                  IconButton(
                    icon: const Icon(Icons.emoji_emotions_outlined),
                    onPressed: () => setState(() => _showEmojiPicker = !_showEmojiPicker),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      maxLines: null,
                      onChanged: (val) => _setTyping(val.isNotEmpty),
                      decoration: const InputDecoration(
                        hintText: 'Type a message...',
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.send),
                    onPressed: _sendMessage,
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
