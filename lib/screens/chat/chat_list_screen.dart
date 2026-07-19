import 'dart:convert'; // 🔥 Base64 Image Decode කරන්න
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

import 'chat_room_screen.dart';

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({Key? key}) : super(key: key);

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final String? currentUserId = FirebaseAuth.instance.currentUser?.uid;

  // 🔥 Search වලට ඕනේ කරන Variables
  bool _isSearching = false;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _showNewChatDialog() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text("Start a New Chat", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance.collection('users').snapshots(),
                  builder: (context, snapshot) {
                    if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

                    var users = snapshot.data!.docs.where((doc) => doc.id != currentUserId).toList();
                    if (users.isEmpty) return const Center(child: Text("No other users found."));

                    return ListView.builder(
                      itemCount: users.length,
                      itemBuilder: (context, index) {
                        var userData = users[index].data() as Map<String, dynamic>;
                        String receiverId = users[index].id;
                        String name = userData['name'] ?? 'Unknown';
                        String role = userData['role'] ?? 'Employee';

                        ImageProvider? profileImage;
                        String? base64String = userData['profileImageBase64'];
                        if (base64String != null && base64String.isNotEmpty) {
                          try {
                            profileImage = MemoryImage(base64Decode(base64String));
                          } catch (e) {}
                        }

                        return ListTile(
                          leading: CircleAvatar(
                            backgroundColor: const Color(0xFF4A72FF).withOpacity(0.2),
                            backgroundImage: profileImage,
                            child: profileImage == null ? const Icon(Icons.person, color: Color(0xFF4A72FF)) : null,
                          ),
                          title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text(role, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                          onTap: () {
                            Navigator.pop(context);
                            _startDirectChat(receiverId, name);
                          },
                        );
                      },
                    );
                  },
                ),
              )
            ],
          ),
        );
      },
    );
  }

  void _showCreateGroupDialog() {
    String groupName = "";
    List<String> selectedUsers = [];

    showModalBottomSheet(
      context: context,
      backgroundColor: Theme.of(context).cardColor,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom, left: 20, right: 20, top: 20),
              child: SizedBox(
                height: MediaQuery.of(context).size.height * 0.7,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Center(child: Text("Create Team Group", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
                    const SizedBox(height: 20),

                    TextField(
                      decoration: InputDecoration(
                        hintText: "Group Name",
                        filled: true,
                        fillColor: Theme.of(context).brightness == Brightness.dark ? Colors.white10 : Colors.grey.shade100,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                        prefixIcon: const Icon(Icons.group, color: Color(0xFF4A72FF)),
                      ),
                      onChanged: (val) => groupName = val,
                    ),
                    const SizedBox(height: 16),
                    const Text("Select Members", style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),

                    Expanded(
                      child: StreamBuilder<QuerySnapshot>(
                        stream: FirebaseFirestore.instance.collection('users').snapshots(),
                        builder: (context, snapshot) {
                          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                          var users = snapshot.data!.docs.where((doc) => doc.id != currentUserId).toList();

                          if (users.isEmpty) return const Center(child: Text("No other users available."));

                          return ListView.builder(
                            itemCount: users.length,
                            itemBuilder: (context, index) {
                              var userData = users[index].data() as Map<String, dynamic>;
                              String userId = users[index].id;
                              String name = userData['name'] ?? 'Unknown';
                              String role = userData['role'] ?? 'Employee';

                              ImageProvider? profileImage;
                              String? base64String = userData['profileImageBase64'];
                              if (base64String != null && base64String.isNotEmpty) {
                                try {
                                  profileImage = MemoryImage(base64Decode(base64String));
                                } catch (e) {}
                              }

                              bool isSelected = selectedUsers.contains(userId);

                              return CheckboxListTile(
                                value: isSelected,
                                activeColor: const Color(0xFF4A72FF),
                                title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
                                subtitle: Text(role, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                                secondary: CircleAvatar(
                                  backgroundColor: const Color(0xFF4A72FF).withOpacity(0.2),
                                  backgroundImage: profileImage,
                                  child: profileImage == null ? const Icon(Icons.person, color: Color(0xFF4A72FF)) : null,
                                ),
                                onChanged: (bool? val) {
                                  setModalState(() {
                                    if (val == true) {
                                      selectedUsers.add(userId);
                                    } else {
                                      selectedUsers.remove(userId);
                                    }
                                  });
                                },
                              );
                            },
                          );
                        },
                      ),
                    ),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF4A72FF),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        onPressed: () async {
                          if (groupName.trim().isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please enter a group name')));
                            return;
                          }
                          if (selectedUsers.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Select at least one member')));
                            return;
                          }

                          selectedUsers.add(currentUserId!);

                          DocumentReference groupRef = await FirebaseFirestore.instance.collection('groups').add({
                            'name': groupName.trim(),
                            'members': selectedUsers,
                            'adminId': currentUserId,
                            'lastMessage': 'Group created',
                            'lastMessageTime': FieldValue.serverTimestamp(),
                            'createdAt': FieldValue.serverTimestamp(),
                          });

                          Navigator.pop(context);

                          Navigator.push(context, MaterialPageRoute(builder: (_) => ChatRoomScreen(
                            chatId: groupRef.id,
                            chatName: groupName.trim(),
                            isGroup: true,
                          )));
                        },
                        child: const Text("Create Group", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _startDirectChat(String receiverId, String receiverName) async {
    List<String> ids = [currentUserId!, receiverId];
    ids.sort();
    String chatId = ids.join("_");

    DocumentReference chatRef = FirebaseFirestore.instance.collection('chats').doc(chatId);
    DocumentSnapshot chatSnap = await chatRef.get();

    if (!chatSnap.exists) {
      await chatRef.set({
        'participants': [currentUserId, receiverId],
        'lastMessage': 'Chat started',
        'lastMessageTime': FieldValue.serverTimestamp(),
        'unread_$currentUserId': 0,
        'unread_$receiverId': 0,
      });
    }

    if (!mounted) return;
    Navigator.push(context, MaterialPageRoute(builder: (_) => ChatRoomScreen(
      chatId: chatId,
      chatName: receiverName,
      isGroup: false,
      receiverId: receiverId,
    )));
  }

  // 🔥 Chat එකක් මකන එක
  Future<bool> _confirmDelete(BuildContext context, bool isGroup) async {
    return await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove Chat'),
        content: Text(isGroup ? 'Do you want to leave this group?' : 'Do you want to delete this chat permanently?'),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Remove', style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    ) ?? false;
  }

  @override
  Widget build(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    Color primaryText = isDark ? Colors.white : Colors.black;
    Color secondaryText = isDark ? Colors.grey.shade400 : Colors.grey.shade600;
    Color cardColor = isDark ? const Color(0xFF1E1E2C) : Colors.white;

    bool isGroupTab = _tabController.index == 1;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      floatingActionButton: FloatingActionButton(
        backgroundColor: isGroupTab ? Colors.orangeAccent : const Color(0xFF4A72FF),
        onPressed: isGroupTab ? _showCreateGroupDialog : _showNewChatDialog,
        child: Icon(isGroupTab ? Icons.group_add : Icons.chat_bubble_outline, color: Colors.white),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 🔥 Search Bar එක හදපු තැන
              Padding(
                padding: const EdgeInsets.only(left: 32, right: 32, top: 40, bottom: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (!_isSearching)
                      Text('Chat Portal', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: primaryText))
                    else
                      Expanded(
                        child: TextField(
                          controller: _searchController,
                          autofocus: true,
                          style: TextStyle(color: primaryText),
                          decoration: InputDecoration(
                            hintText: 'Search chats...',
                            hintStyle: TextStyle(color: secondaryText),
                            border: InputBorder.none,
                          ),
                          onChanged: (value) {
                            setState(() {
                              _searchQuery = value.toLowerCase();
                            });
                          },
                        ),
                      ),
                    IconButton(
                      icon: Icon(_isSearching ? Icons.close : Icons.search, color: primaryText),
                      onPressed: () {
                        setState(() {
                          _isSearching = !_isSearching;
                          if (!_isSearching) {
                            _searchController.clear();
                            _searchQuery = '';
                          }
                        });
                      },
                    )
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Container(
                  height: 45,
                  decoration: BoxDecoration(color: isDark ? const Color(0xFF2A2A3D) : Colors.grey.shade200, borderRadius: BorderRadius.circular(12)),
                  child: TabBar(
                    controller: _tabController,
                    indicatorSize: TabBarIndicatorSize.tab,
                    indicator: BoxDecoration(color: const Color(0xFF4A72FF), borderRadius: BorderRadius.circular(12)),
                    labelColor: Colors.white,
                    unselectedLabelColor: secondaryText,
                    dividerColor: Colors.transparent,
                    tabs: const [Tab(text: 'Direct Messages'), Tab(text: 'Team Groups')],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildDirectMessagesTab(cardColor, primaryText, secondaryText, isDark),
                    _buildGroupsTab(cardColor, primaryText, secondaryText, isDark),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDirectMessagesTab(Color cardColor, Color primaryText, Color secondaryText, bool isDark) {
    if (currentUserId == null) return const Center(child: Text("Not Logged In"));

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('chats').where('participants', arrayContains: currentUserId).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return const Center(child: Text("No direct messages yet."));

        List<QueryDocumentSnapshot> docs = snapshot.data!.docs.toList();
        docs.sort((a, b) {
          var aData = a.data() as Map<String, dynamic>;
          var bData = b.data() as Map<String, dynamic>;
          Timestamp? aTime = aData['lastMessageTime'] as Timestamp?;
          Timestamp? bTime = bData['lastMessageTime'] as Timestamp?;
          if (aTime == null && bTime == null) return 0;
          if (aTime == null) return 1;
          if (bTime == null) return -1;
          return bTime.compareTo(aTime);
        });

        return ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            var data = docs[index].data() as Map<String, dynamic>;
            String chatId = docs[index].id;
            List participants = data['participants'] ?? [];
            String otherUserId = participants.firstWhere((id) => id != currentUserId, orElse: () => '');

            String lastMessage = data['lastMessage'] ?? '';
            Timestamp? time = data['lastMessageTime'] as Timestamp?;
            String timeStr = time != null ? DateFormat('hh:mm a').format(time.toDate()) : '';

            int unreadCount = data['unread_$currentUserId'] ?? 0;

            return FutureBuilder<DocumentSnapshot>(
              future: FirebaseFirestore.instance.collection('users').doc(otherUserId).get(),
              builder: (context, userSnap) {
                if (!userSnap.hasData) return const SizedBox.shrink();

                var userData = userSnap.data!.data() as Map<String, dynamic>? ?? {};
                String name = userData['name'] ?? 'Unknown';

                // 🔥 Search Filter එක
                if (_searchQuery.isNotEmpty && !name.toLowerCase().contains(_searchQuery)) {
                  return const SizedBox.shrink();
                }

                ImageProvider? profileImage;
                String? base64String = userData['profileImageBase64'];
                if (base64String != null && base64String.isNotEmpty) {
                  try {
                    profileImage = MemoryImage(base64Decode(base64String));
                  } catch (e) {}
                }

                return Dismissible(
                  key: Key(chatId),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 20),
                    decoration: BoxDecoration(color: Colors.redAccent, borderRadius: BorderRadius.circular(16)),
                    child: const Icon(Icons.delete, color: Colors.white),
                  ),
                  confirmDismiss: (direction) => _confirmDelete(context, false),
                  onDismissed: (direction) {
                    FirebaseFirestore.instance.collection('chats').doc(chatId).delete();
                  },
                  child: _buildCustomChatTile(
                      name: name,
                      lastMessage: lastMessage,
                      time: timeStr,
                      unreadCount: unreadCount,
                      profileImage: profileImage,
                      cardColor: cardColor,
                      primaryText: primaryText,
                      secondaryText: secondaryText,
                      isDark: isDark,
                      onTap: () {
                        FirebaseFirestore.instance.collection('chats').doc(chatId).set({
                          'unread_$currentUserId': 0,
                        }, SetOptions(merge: true));

                        Navigator.push(context, MaterialPageRoute(builder: (_) => ChatRoomScreen(
                          chatId: chatId,
                          chatName: name,
                          isGroup: false,
                          receiverId: otherUserId,
                        )));
                      }
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildGroupsTab(Color cardColor, Color primaryText, Color secondaryText, bool isDark) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('groups').where('members', arrayContains: currentUserId).snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return const Center(child: Text("You are not in any groups."));

        List<QueryDocumentSnapshot> docs = snapshot.data!.docs.toList();
        docs.sort((a, b) {
          var aData = a.data() as Map<String, dynamic>;
          var bData = b.data() as Map<String, dynamic>;
          Timestamp? aTime = aData['lastMessageTime'] as Timestamp?;
          Timestamp? bTime = bData['lastMessageTime'] as Timestamp?;
          if (aTime == null && bTime == null) return 0;
          if (aTime == null) return 1;
          if (bTime == null) return -1;
          return bTime.compareTo(aTime);
        });

        // 🔥 Search Filter එක Groups වලට
        if (_searchQuery.isNotEmpty) {
          docs = docs.where((doc) {
            String name = (doc.data() as Map<String, dynamic>)['name'] ?? '';
            return name.toLowerCase().contains(_searchQuery);
          }).toList();
        }

        if (docs.isEmpty) return const Center(child: Text("No groups found."));

        return ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            var data = docs[index].data() as Map<String, dynamic>;
            String groupId = docs[index].id;
            String name = data['name'] ?? 'Group';
            String lastMessage = data['lastMessage'] ?? '';
            Timestamp? time = data['lastMessageTime'] as Timestamp?;
            String timeStr = time != null ? DateFormat('hh:mm a').format(time.toDate()) : '';

            int unreadCount = data['unread_$currentUserId'] ?? 0;

            return Dismissible(
              key: Key(groupId),
              direction: DismissDirection.endToStart,
              background: Container(
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: 20),
                decoration: BoxDecoration(color: Colors.redAccent, borderRadius: BorderRadius.circular(16)),
                child: const Icon(Icons.exit_to_app, color: Colors.white),
              ),
              confirmDismiss: (direction) => _confirmDelete(context, true),
              onDismissed: (direction) {
                // Group එකෙන් අයින් වෙන එක (Delete වෙනුවට arrayRemove පාවිච්චි කරනවා)
                FirebaseFirestore.instance.collection('groups').doc(groupId).update({
                  'members': FieldValue.arrayRemove([currentUserId])
                });
              },
              child: _buildCustomChatTile(
                  name: name,
                  lastMessage: lastMessage,
                  time: timeStr,
                  unreadCount: unreadCount,
                  isGroup: true,
                  cardColor: cardColor,
                  primaryText: primaryText,
                  secondaryText: secondaryText,
                  isDark: isDark,
                  onTap: () {
                    FirebaseFirestore.instance.collection('groups').doc(groupId).set({
                      'unread_$currentUserId': 0,
                    }, SetOptions(merge: true));

                    Navigator.push(context, MaterialPageRoute(builder: (_) => ChatRoomScreen(
                      chatId: groupId,
                      chatName: name,
                      isGroup: true,
                    )));
                  }
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildCustomChatTile({
    required String name,
    required String lastMessage,
    required String time,
    required int unreadCount,
    bool isGroup = false,
    ImageProvider? profileImage, // 🔥 මේක අලුතින් එකතු කළා
    required Color cardColor,
    required Color primaryText,
    required Color secondaryText,
    required bool isDark,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: isDark ? Colors.white10 : Colors.black.withOpacity(0.05)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor: isGroup ? Colors.orangeAccent.withOpacity(0.2) : const Color(0xFF4A72FF).withOpacity(0.2),
                  backgroundImage: profileImage,
                  child: profileImage == null
                      ? Icon(isGroup ? Icons.group : Icons.person, color: isGroup ? Colors.orangeAccent : const Color(0xFF4A72FF))
                      : null,
                ),
                const SizedBox(width: 16),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: primaryText)),
                      const SizedBox(height: 4),
                      Text(
                          lastMessage,
                          style: TextStyle(fontSize: 13, color: unreadCount > 0 ? primaryText : secondaryText, fontWeight: unreadCount > 0 ? FontWeight.bold : FontWeight.normal),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 8),

                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(time, style: TextStyle(fontSize: 11, color: unreadCount > 0 ? const Color(0xFF25D366) : secondaryText, fontWeight: unreadCount > 0 ? FontWeight.bold : FontWeight.normal)),
                    if (unreadCount > 0) ...[
                      const SizedBox(height: 6),
                      Container(
                        alignment: Alignment.center,
                        constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFF25D366),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          unreadCount.toString(),
                          style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                          textAlign: TextAlign.center,
                        ),
                      )
                    ]
                  ],
                )
              ],
            ),
          ),
        ),
      ),
    );
  }
}