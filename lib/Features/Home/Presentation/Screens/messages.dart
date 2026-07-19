import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:provider/provider.dart';
import 'package:flutter_application_1/Features/Login/Presentation/Provider/auth_provider.dart';
import 'chat_screen.dart';

class Messages extends StatefulWidget {
  const Messages({super.key});

  @override
  State<Messages> createState() => _MessagesState();
}

class _MessagesState extends State<Messages>
    with SingleTickerProviderStateMixin {
  String _searchQuery = "";
  final TextEditingController _searchController = TextEditingController();
  bool _isSearchOpen = false;
  late AnimationController _listController;

  String? get uid => context.read<AppAuthProvider>().currentUserId;

  @override
  void initState() {
    super.initState();
    _listController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted) _listController.forward();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _listController.dispose();
    super.dispose();
  }

  Future<void> _deleteChat(String chatId) async {
    try {
      await FirebaseDatabase.instance.ref('liveChats').child(chatId).remove();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
                SizedBox(width: 10),
                Text(
                  'Chat deleted',
                  style: TextStyle(fontWeight: FontWeight.w500),
                ),
              ],
            ),
            backgroundColor: const Color(0xFF2E7D32),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            margin: const EdgeInsets.all(16),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  String _formatTime(dynamic timestamp) {
    if (timestamp is int) {
      final date = DateTime.fromMillisecondsSinceEpoch(timestamp);
      final now = DateTime.now();
      final diff = now.difference(date);
      if (diff.inMinutes < 1) return "Now";
      if (diff.inHours < 1) return "${diff.inMinutes}m";
      if (diff.inDays < 1)
        return "${date.hour}:${date.minute.toString().padLeft(2, '0')}";
      if (diff.inDays < 7) {
        const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
        return days[date.weekday - 1];
      }
      return "${date.day}/${date.month}";
    }
    return "";
  }

  @override
  Widget build(BuildContext context) {
    final userId = context.watch<AppAuthProvider>().currentUserId;

    if (userId == null) {
      return Scaffold(
        backgroundColor: const Color(0xFFF2F4F8),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.lock_outline_rounded,
                size: 56,
                color: Colors.grey.shade400,
              ),
              const SizedBox(height: 14),
              Text(
                "Please login first",
                style: TextStyle(fontSize: 16, color: Colors.grey.shade600),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF2F4F8),
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverAppBar(
            expandedHeight: _isSearchOpen ? 170 : 130,
            floating: true,
            pinned: true,
            elevation: 0,
            backgroundColor: const Color(0xFFc62828),
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xFFE53935), Color(0xFFB71C1C)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "Messages",
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 26,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                                  SizedBox(height: 4),
                                  Text(
                                    "Your conversations",
                                    style: TextStyle(
                                      color: Colors.white60,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Material(
                              color: Colors.white.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(12),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(12),
                                onTap: () => setState(() {
                                  _isSearchOpen = !_isSearchOpen;
                                  if (!_isSearchOpen) {
                                    _searchQuery = "";
                                    _searchController.clear();
                                  }
                                }),
                                child: Padding(
                                  padding: const EdgeInsets.all(10),
                                  child: Icon(
                                    _isSearchOpen
                                        ? Icons.close_rounded
                                        : Icons.search_rounded,
                                    color: Colors.white,
                                    size: 22,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (_isSearchOpen) ...[
                          const SizedBox(height: 14),
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: TextField(
                              controller: _searchController,
                              onChanged: (val) => setState(
                                () => _searchQuery = val.toLowerCase(),
                              ),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 15,
                              ),
                              cursorColor: Colors.white,
                              decoration: InputDecoration(
                                hintText: "Search by name or message...",
                                hintStyle: TextStyle(
                                  color: Colors.white.withOpacity(0.5),
                                ),
                                prefixIcon: Icon(
                                  Icons.search_rounded,
                                  color: Colors.white.withOpacity(0.6),
                                  size: 20,
                                ),
                                border: InputBorder.none,
                                contentPadding: const EdgeInsets.symmetric(
                                  vertical: 14,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
        body: StreamBuilder<DatabaseEvent>(
          stream: FirebaseDatabase.instance.ref('liveChats').onValue,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(color: Color(0xFFD32F2F)),
              );
            }

            if (!snapshot.hasData || snapshot.data?.snapshot.value == null) {
              return _emptyState();
            }

            final data = snapshot.data!.snapshot.value as Map<dynamic, dynamic>;
            final List<Map<dynamic, dynamic>> docs = [];

            data.forEach((key, value) {
              if (value is Map) {
                final chatData = Map<dynamic, dynamic>.from(value);
                chatData['id'] = key;
                if (chatData['participants'] != null) {
                  final participants = chatData['participants'];
                  if (participants is List && participants.contains(userId)) {
                    docs.add(chatData);
                  } else if (participants is Map &&
                      participants.containsValue(userId)) {
                    docs.add(chatData);
                  } else if (participants is String &&
                      participants.contains(userId)) {
                    docs.add(chatData);
                  }
                } else {
                  docs.add(chatData);
                }
              }
            });

            docs.sort(
              (a, b) => (b['timestamp'] as int? ?? 0).compareTo(
                a['timestamp'] as int? ?? 0,
              ),
            );

            final filtered = docs.where((doc) {
              final name = (doc['name'] ?? "").toString().toLowerCase();
              final lastMsg = (doc['lastMessage'] ?? "")
                  .toString()
                  .toLowerCase();
              return name.contains(_searchQuery) ||
                  lastMsg.contains(_searchQuery);
            }).toList();

            if (filtered.isEmpty) return _emptyState();

            return ListView.builder(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
              itemCount: filtered.length,
              itemBuilder: (context, index) {
                final chat = filtered[index];
                final chatId = chat['id'].toString();
                final fallbackName = chat['name']?.toString() ?? "";
                final lastMsg = chat['lastMessage']?.toString() ?? "";
                final timeStr = _formatTime(chat['timestamp']);

                final participants = chat['participants'];
                String otherUid = '';
                if (participants is List) {
                  otherUid = participants
                      .firstWhere((p) => p != userId, orElse: () => '')
                      .toString();
                } else if (participants is Map) {
                  otherUid = participants.values
                      .firstWhere((p) => p != userId, orElse: () => '')
                      .toString();
                } else if (participants is String) {
                  otherUid = participants
                      .split(',')
                      .firstWhere((p) => p.trim() != userId, orElse: () => '')
                      .trim();
                }

                // Staggered animation
                final start = (index * 0.1).clamp(0.0, 0.6);
                final end = (start + 0.4).clamp(0.0, 1.0);
                final anim = CurvedAnimation(
                  parent: _listController,
                  curve: Interval(start, end, curve: Curves.easeOutCubic),
                );

                return FadeTransition(
                  opacity: anim,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.2),
                      end: Offset.zero,
                    ).animate(anim),
                    child: Dismissible(
                      key: Key(chatId),
                      direction: DismissDirection.endToStart,
                      confirmDismiss: (_) => _confirmDelete(chatId),
                      background: Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFD32F2F),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 24),
                        child: const Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.delete_outline_rounded,
                              color: Colors.white,
                              size: 24,
                            ),
                            SizedBox(height: 4),
                            Text(
                              "Delete",
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.04),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: _ChatTileContent(
                            otherUid: otherUid,
                            fallbackName: fallbackName,
                            lastMsg: lastMsg,
                            timeStr: timeStr,
                            avatarColorFn: _avatarColor,
                            onTap: () async {
                              String resolvedName = fallbackName;
                              if (otherUid.isNotEmpty) {
                                final snap = await FirebaseDatabase.instance
                                    .ref('users')
                                    .child(otherUid)
                                    .child('name')
                                    .get();
                                if (snap.exists && snap.value != null) {
                                  resolvedName = snap.value.toString();
                                }
                              }
                              _openChat(chatId, resolvedName);
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }

  Color _avatarColor(String initial) {
    final colors = [
      const Color(0xFFE53935),
      const Color(0xFF1565C0),
      const Color(0xFF2E7D32),
      const Color(0xFFE65100),
      const Color(0xFF6A1B9A),
      const Color(0xFF00838F),
    ];
    return colors[initial.codeUnitAt(0) % colors.length];
  }

  Widget _emptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.chat_bubble_outline_rounded,
              size: 48,
              color: Colors.grey.shade400,
            ),
          ),
          const SizedBox(height: 20),
          Text(
            "No conversations yet",
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "Start chatting with blood donors",
            style: TextStyle(fontSize: 14, color: Colors.grey.shade400),
          ),
        ],
      ),
    );
  }

  Future<bool> _confirmDelete(String chatId) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          "Delete Chat",
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        content: const Text("This conversation will be permanently deleted."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              "Cancel",
              style: TextStyle(color: Colors.grey.shade600),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFD32F2F),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              "Delete",
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
    if (result == true) await _deleteChat(chatId);
    return result ?? false;
  }

  void _openChat(String chatId, String name) {
    Navigator.push(
      context,
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 350),
        pageBuilder: (_, __, ___) => ChatScreen(chatId: chatId, name: name),
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position:
                  Tween<Offset>(
                    begin: const Offset(0.04, 0),
                    end: Offset.zero,
                  ).animate(
                    CurvedAnimation(
                      parent: animation,
                      curve: Curves.easeOutCubic,
                    ),
                  ),
              child: child,
            ),
          );
        },
      ),
    );
  }
}

class _ChatTileContent extends StatelessWidget {
  final String otherUid;
  final String fallbackName;
  final String lastMsg;
  final String timeStr;
  final VoidCallback onTap;
  final Color Function(String) avatarColorFn;

  const _ChatTileContent({
    required this.otherUid,
    required this.fallbackName,
    required this.lastMsg,
    required this.timeStr,
    required this.onTap,
    required this.avatarColorFn,
  });

  @override
  Widget build(BuildContext context) {
    if (otherUid.isEmpty) {
      return _buildTile(fallbackName);
    }
    return FutureBuilder<DatabaseEvent>(
      future: FirebaseDatabase.instance
          .ref('users')
          .child(otherUid)
          .child('name')
          .once(),
      builder: (context, snapshot) {
        String displayName = fallbackName;
        if (snapshot.hasData && snapshot.data!.snapshot.value != null) {
          displayName = snapshot.data!.snapshot.value.toString();
        }
        return _buildTile(displayName);
      },
    );
  }

  Widget _buildTile(String displayName) {
    final initial = displayName.isNotEmpty ? displayName[0].toUpperCase() : "?";
    final avatarColor = avatarColorFn(initial);

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            // Avatar
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [avatarColor, avatarColor.withOpacity(0.7)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Center(
                child: Text(
                  initial,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 22,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            // Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          displayName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 16,
                            color: Color(0xFF263238),
                          ),
                        ),
                      ),
                      Text(
                        timeStr,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade400,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    lastMsg,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey.shade500,
                      height: 1.3,
                    ),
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
