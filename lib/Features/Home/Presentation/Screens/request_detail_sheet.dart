import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:provider/provider.dart';
import 'package:flutter_application_1/Features/Login/Presentation/Provider/auth_provider.dart';
import 'package:flutter_application_1/Features/Home/Presentation/Screens/chat_screen.dart';

class RequestDetailSheet extends StatelessWidget {
  const RequestDetailSheet({
    super.key,
    required this.name,
    required this.blood,
    required this.place,
    required this.phone,
    required this.notes,
    required this.date,
    required this.recipientId,
    this.onCall,
  });

  final String name, blood, place, phone, notes, date;
  final String? recipientId;
  final VoidCallback? onCall;

  static const _kRed = Color(0xFFD32F2F);

  Future<void> _startLiveChat(
    BuildContext context,
    String currentUserId,
    String targetId,
    String fallbackName,
  ) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const Center(
        child: CircularProgressIndicator(color: _kRed),
      ),
    );

    final navigator = Navigator.of(context);

    try {
      final recipientSnapshot = await FirebaseDatabase.instance
          .ref('users')
          .child(targetId)
          .child('name')
          .get();
      final recipientName = recipientSnapshot.value?.toString() ?? fallbackName;

      final String chatId = currentUserId.compareTo(targetId) < 0
          ? '${currentUserId}_$targetId'
          : '${targetId}_$currentUserId';

      final chatRef = FirebaseDatabase.instance.ref('liveChats').child(chatId);
      final snapshot = await chatRef.get();

      if (!snapshot.exists) {
        await chatRef.set({
          'participants': [currentUserId, targetId],
          'name': recipientName,
          'lastMessage': 'Chat started',
          'timestamp': ServerValue.timestamp,
        });
      }

      if (context.mounted) {
        navigator.pop(); // Dismiss loading dialog
        navigator.pop(); // Dismiss bottom sheet
        
        navigator.push(
          MaterialPageRoute(
            builder: (_) => ChatScreen(chatId: chatId, name: recipientName),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        navigator.pop(); // Dismiss loading dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not start live chat: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AppAuthProvider>(context, listen: false);
    final currentUserId = authProvider.currentUserId;
    final bool canMessage = recipientId != null && 
                            currentUserId != null && 
                            recipientId != currentUserId;

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(
        24,
        8,
        24,
        MediaQuery.of(context).viewInsets.bottom + 32,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(bottom: 20),
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(4),
            ),
          ),

          // Blood badge + name
          Row(
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: _kRed.withOpacity(0.08),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(
                  blood,
                  style: const TextStyle(
                    color: _kRed,
                    fontWeight: FontWeight.w800,
                    fontSize: 20,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Blood Group: $blood',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),
          const Divider(height: 1),
          const SizedBox(height: 20),

          // Details grid
          _detailRow(Icons.location_on_rounded, 'Location', place),
          const SizedBox(height: 14),
          _detailRow(Icons.phone_rounded, 'Phone', phone.isNotEmpty ? phone : 'Not provided'),
          const SizedBox(height: 14),
          _detailRow(Icons.calendar_today_rounded, 'Requested on', date),
          if (notes.isNotEmpty) ...[
            const SizedBox(height: 14),
            _detailRow(Icons.notes_rounded, 'Notes', notes),
          ],

          const SizedBox(height: 28),

          // Action buttons
          Row(
            children: [
              if (onCall != null)
                Expanded(
                  child: _ActionButton(
                    icon: Icons.phone_rounded,
                    label: 'Call',
                    color: Colors.green.shade700,
                    bgColor: Colors.green.shade50,
                    onTap: () {
                      Navigator.pop(context);
                      onCall!();
                    },
                  ),
                ),
              if (onCall != null && canMessage)
                const SizedBox(width: 12),
              if (canMessage)
                Expanded(
                  child: _ActionButton(
                    icon: Icons.chat_bubble_rounded,
                    label: 'Message',
                    color: Colors.blue.shade700,
                    bgColor: Colors.blue.shade50,
                    onTap: () async {
                      await _startLiveChat(context, currentUserId, recipientId!, name);
                    },
                  ),
                ),
              if (onCall == null && !canMessage)
                const Expanded(
                  child: Center(
                    child: Text(
                      'No contact details available',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _detailRow(IconData icon, String label, String value) => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: _kRed),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Colors.grey.shade500,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      );
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.color,
    required this.bgColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color color, bgColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          alignment: Alignment.center,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
