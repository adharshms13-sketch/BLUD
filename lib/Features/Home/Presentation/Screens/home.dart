import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_1/Features/Home/Presentation/Screens/bloodcamp.dart';
import 'package:flutter_application_1/Features/Home/Presentation/Screens/donate.dart';
import 'package:flutter_application_1/Features/Home/Presentation/Screens/messages.dart';
import 'package:flutter_application_1/Features/Home/Presentation/Screens/myrequests.dart';
import 'package:flutter_application_1/Features/Home/Presentation/Screens/profile.dart';
import 'package:flutter_application_1/Features/Home/Presentation/Screens/request.dart';
import 'package:flutter_application_1/Features/Home/Presentation/Screens/ocr_helper.dart';
import 'package:flutter_application_1/Features/Home/Presentation/Screens/app_background.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_application_1/Features/Home/Presentation/Screens/request_detail_sheet.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

/////////////////////////////////////////////////////////
/// MAIN HOME WITH BOTTOM NAV
/////////////////////////////////////////////////////////

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _currentIndex = 0;

  final List<Widget> _pages = [
    const HomeContent(),
    const Messages(),
    const Donate(),
    const Profile(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        selectedItemColor: Colors.redAccent,
        unselectedItemColor: Colors.white54,
        backgroundColor: const Color(0xFF2B0A0A),
        type: BottomNavigationBarType.fixed,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: "Home"),
          BottomNavigationBarItem(icon: Icon(Icons.chat), label: "Messages"),
          BottomNavigationBarItem(icon: Icon(Icons.favorite), label: "Donate"),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: "Profile"),
        ],
      ),
    );
  }
}

/////////////////////////////////////////////////////////
/// HOME CONTENT
/////////////////////////////////////////////////////////

class HomeContent extends StatefulWidget {
  const HomeContent({super.key});

  @override
  State<HomeContent> createState() => _HomeContentState();
}

class _HomeContentState extends State<HomeContent>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;

  DateTime? verifiedEligibleDate;
  bool isVerifying = false;

  Stream<QuerySnapshot>? _urgentRequestsStream;
  Stream<QuerySnapshot>? _donationsStream;

  StreamController<QuerySnapshot>? _urgentController;
  StreamSubscription<QuerySnapshot>? _urgentPrimarySub;
  StreamSubscription<QuerySnapshot>? _urgentFallbackSub;

  StreamController<QuerySnapshot>? _donationsController;
  StreamSubscription<QuerySnapshot>? _donationsPrimarySub;
  StreamSubscription<QuerySnapshot>? _donationsFallbackSub;

  Future<void> _callPhone(String phone) async {
    final uri = Uri(scheme: 'tel', path: phone);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      debugPrint('Could not launch dialler for $phone');
    }
  }

  void _openRequestDetail(
    Map<String, dynamic> data,
    String docId,
  ) {
    final name = data['name'] ?? 'No Name';
    final blood = data['bloodGroup'] ?? 'Unknown';
    final place = data['place'] ?? data['city'] ?? 'Not specified';
    final phone = data['phone'] ?? '';
    final notes = data['notes'] ?? '';
    final Timestamp? ts =
        data['timestamp'] is Timestamp ? data['timestamp'] as Timestamp : null;
    final requesterId = data['userId'] as String?;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => RequestDetailSheet(
        name: name,
        blood: blood,
        place: place,
        phone: phone,
        notes: notes,
        date: ts != null
            ? DateFormat('dd MMM yyyy, hh:mm a').format(ts.toDate())
            : 'No Date',
        recipientId: requesterId,
        onCall: phone.isNotEmpty ? () => _callPhone(phone) : null,
      ),
    );
  }

  void _initStreams() {
    _initUrgentStream();
    _initDonationsStream();
  }
  /////////////////////////////////////////////////////////
  /// LOAD VERIFIED CERTIFICATE
  /////////////////////////////////////////////////////////

  Future<void> _loadVerifiedCertificate() async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;

      if (uid == null) return;

      final doc = await FirebaseFirestore.instance
          .collection('verifiedCertificates')
          .doc(uid)
          .get();

      /////////////////////////////////////////////////////////
      /// DOCUMENT EXISTS
      /////////////////////////////////////////////////////////

      if (doc.exists) {
        final data = doc.data();

        if (data != null && data['eligibleDate'] != null) {
          final eligibleDate = DateTime.parse(data['eligibleDate']);

          setState(() {
            verifiedEligibleDate = eligibleDate;
          });
        }
      }
    } catch (e) {
      debugPrint("LOAD CERTIFICATE ERROR: $e");
    }
  }

  void _initUrgentStream() {
    _cleanupUrgentStream();
    _urgentController = StreamController<QuerySnapshot>.broadcast();

    _urgentPrimarySub = FirebaseFirestore.instance
        .collection('requests')
        .where('isUrgent', isEqualTo: true)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .listen(
          (data) {
            if (_urgentController != null && !_urgentController!.isClosed) {
              _urgentController!.add(data);
            }
          },
          onError: (error) {
            debugPrint(
              "Firestore Urgent Requests primary stream failed, trying fallback. Error: $error",
            );
            _urgentPrimarySub?.cancel();
            _urgentPrimarySub = null;

            _urgentFallbackSub = FirebaseFirestore.instance
                .collection('requests')
                .where('isUrgent', isEqualTo: true)
                .snapshots()
                .listen(
                  (fallbackData) {
                    if (_urgentController != null &&
                        !_urgentController!.isClosed) {
                      _urgentController!.add(fallbackData);
                    }
                  },
                  onError: (fallbackError) {
                    debugPrint(
                      "Firestore Urgent Requests fallback stream failed. Error: $fallbackError",
                    );
                    if (_urgentController != null &&
                        !_urgentController!.isClosed) {
                      _urgentController!.addError(fallbackError);
                    }
                  },
                );
          },
        );

    _urgentRequestsStream = _urgentController!.stream;
  }

  void _initDonationsStream() {
    _cleanupDonationsStream();
    _donationsController = StreamController<QuerySnapshot>.broadcast();

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      debugPrint(
        "Warning: No authenticated user found during _initDonationsStream initialization.",
      );
      _donationsStream = _donationsController!.stream;
      return;
    }

    _donationsPrimarySub = FirebaseFirestore.instance
        .collection('donations')
        .where('userId', isEqualTo: uid)
        .orderBy('timestamp', descending: true)
        .snapshots()
        .listen(
          (data) {
            if (_donationsController != null &&
                !_donationsController!.isClosed) {
              _donationsController!.add(data);
            }
          },
          onError: (error) {
            debugPrint(
              "Firestore Donations primary stream failed, trying fallback. Error: $error",
            );
            _donationsPrimarySub?.cancel();
            _donationsPrimarySub = null;

            _donationsFallbackSub = FirebaseFirestore.instance
                .collection('donations')
                .where('userId', isEqualTo: uid)
                .snapshots()
                .listen(
                  (fallbackData) {
                    if (_donationsController != null &&
                        !_donationsController!.isClosed) {
                      _donationsController!.add(fallbackData);
                    }
                  },
                  onError: (fallbackError) {
                    debugPrint(
                      "Firestore Donations fallback stream failed. Error: $fallbackError",
                    );
                    if (_donationsController != null &&
                        !_donationsController!.isClosed) {
                      _donationsController!.addError(fallbackError);
                    }
                  },
                );
          },
        );

    _donationsStream = _donationsController!.stream;
  }

  void _cleanupUrgentStream() {
    _urgentPrimarySub?.cancel();
    _urgentPrimarySub = null;
    _urgentFallbackSub?.cancel();
    _urgentFallbackSub = null;
    _urgentController?.close();
    _urgentController = null;
  }

  void _cleanupDonationsStream() {
    _donationsPrimarySub?.cancel();
    _donationsPrimarySub = null;
    _donationsFallbackSub?.cancel();
    _donationsFallbackSub = null;
    _donationsController?.close();
    _donationsController = null;
  }

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );

    _animationController.forward();
    _initStreams();
    _loadVerifiedCertificate();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _cleanupUrgentStream();
    _cleanupDonationsStream();
    super.dispose();
  }

  /////////////////////////////////////////////////////////
  /// CERTIFICATE VERIFICATION
  /////////////////////////////////////////////////////////

  Future<void> _verifyCertificate() async {
    try {
      setState(() {
        isVerifying = true;
      });

      /////////////////////////////////////////////////////////
      /// SELECT IMAGE OR FILE
      /////////////////////////////////////////////////////////

      final picker = ImagePicker();

      final XFile? image = await showModalBottomSheet<XFile>(
        context: context,
        builder: (context) {
          return SafeArea(
            child: Wrap(
              children: [
                ListTile(
                  leading: const Icon(Icons.camera_alt),
                  title: const Text("Open Camera"),
                  onTap: () async {
                    final file = await picker.pickImage(
                      source: ImageSource.camera,
                      imageQuality: 80,
                    );

                    Navigator.pop(context, file);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.photo),
                  title: const Text("Choose from Gallery"),
                  onTap: () async {
                    final file = await picker.pickImage(
                      source: ImageSource.gallery,
                      imageQuality: 80,
                    );

                    Navigator.pop(context, file);
                  },
                ),
              ],
            ),
          );
        },
      );

      if (image == null) {
        setState(() {
          isVerifying = false;
        });
        return;
      }

      /////////////////////////////////////////////////////////
      /// OCR
      /////////////////////////////////////////////////////////

      final result = await processCertificate(context, image);

      if (result == null) {
        setState(() {
          isVerifying = false;
        });
        return;
      }

      final donationDate = result.donationDate;
      final extractedText = result.text;

      /////////////////////////////////////////////////////////
      /// 90 DAYS
      /////////////////////////////////////////////////////////

      final eligibleDate = donationDate.add(const Duration(days: 90));

      verifiedEligibleDate = eligibleDate;

      /////////////////////////////////////////////////////////
      /// FIRESTORE SAVE
      /////////////////////////////////////////////////////////

      final uid = FirebaseAuth.instance.currentUser!.uid;

      await FirebaseFirestore.instance
          .collection('verifiedCertificates')
          .doc(uid)
          .set({
            "donationDate": donationDate.toIso8601String(),

            "eligibleDate": eligibleDate.toIso8601String(),

            "ocrText": extractedText,

            "verifiedAt": FieldValue.serverTimestamp(),
          });

      await FirebaseFirestore.instance
          .collection('donations')
          .add({
            "userId": uid,
            "timestamp": Timestamp.fromDate(donationDate),
            "certificateVerified": true,
          });

      /////////////////////////////////////////////////////////
      /// SUCCESS
      /////////////////////////////////////////////////////////

      setState(() {
        isVerifying = false;
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.green,
          content: Text(
            "Verified successfully.\n"
            "Eligible again on "
            "${eligibleDate.day}/"
            "${eligibleDate.month}/"
            "${eligibleDate.year}",
          ),
        ),
      );
    } catch (e) {
      setState(() {
        isVerifying = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: Colors.red,
          content: Text("Verification failed: $e"),
        ),
      );
    }
  }

  /////////////////////////////////////////////////////////
  /// ANIMATION
  /////////////////////////////////////////////////////////

  Widget _buildAnimatedWidget(Widget child, int index) {
    final start = (index * 0.15).clamp(0.0, 1.0);
    final end = (start + 0.4).clamp(0.0, 1.0);

    return SlideTransition(
      position: Tween<Offset>(begin: const Offset(0, 0.2), end: Offset.zero)
          .animate(
            CurvedAnimation(
              parent: _animationController,
              curve: Interval(start, end, curve: Curves.easeOutCubic),
            ),
          ),
      child: FadeTransition(
        opacity: Tween<double>(begin: 0, end: 1).animate(
          CurvedAnimation(
            parent: _animationController,
            curve: Interval(start, end, curve: Curves.easeIn),
          ),
        ),
        child: child,
      ),
    );
  }

  /////////////////////////////////////////////////////////
  /// BUILD
  /////////////////////////////////////////////////////////

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: AppBackground(
        child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildAnimatedWidget(
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Welcome back",
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      "Save Lives, Donate Blood",
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                0,
              ),

              const SizedBox(height: 30),

              _buildAnimatedWidget(_donate(context), 1),

              const SizedBox(height: 30),

              _buildAnimatedWidget(_stats(), 2),

              const SizedBox(height: 30),

              _buildAnimatedWidget(
                const Row(
                  children: [
                    Icon(Icons.bolt_rounded, color: Colors.orange),
                    SizedBox(width: 8),
                    Text(
                      "Urgent Requests",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                3,
              ),

              const SizedBox(height: 16),

              _buildAnimatedWidget(_buildUrgentRequests(), 4),
            ],
          ),
          ),
        ),
      ),
    );
  }

  /////////////////////////////////////////////////////////
  /// DONATE ACTIONS
  /////////////////////////////////////////////////////////

  Widget _donate(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.15)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildActionItem(
            icon: Icons.water_drop_rounded,
            label: "Request",
            color: Colors.red,
            onTap: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const Request()),
              );
            },
          ),
          _buildActionItem(
            icon: Icons.assignment,
            label: "History",
            color: Colors.blue,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const Myrequests()),
              );
            },
          ),
          _buildActionItem(
            icon: Icons.local_hospital_rounded,
            label: "Camps",
            color: Colors.green,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const Bloodcamp()),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildActionItem({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color),
          ),
          const SizedBox(height: 10),
          Text(label, style: const TextStyle(color: Colors.white70)),
        ],
      ),
    );
  }

  /////////////////////////////////////////////////////////
  /// STATS
  /////////////////////////////////////////////////////////

  Widget _stats() {
    return StreamBuilder<QuerySnapshot>(
      stream: _donationsStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          final error = snapshot.error;
          debugPrint("Firestore Donations Stream Error: $error");
          if (error is FirebaseException) {
            debugPrint("Firestore Error Code: ${error.code}");
            debugPrint("Firestore Error Message: ${error.message}");
          }

          final displayErrorText = kDebugMode ? "Error" : "Verify";

          return Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFE54D53), Color(0xFFC62828)],
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      "Your Impact",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(
                        Icons.refresh,
                        color: Colors.white,
                        size: 20,
                      ),
                      tooltip: "Retry loading stats",
                      onPressed: () {
                        setState(() {
                          _initDonationsStream();
                        });
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _statsItem("Donations", "0", Icons.favorite),
                    _statsItem("Lives Saved", "0", Icons.people),
                    GestureDetector(
                      onTap: _verifyCertificate,
                      child: _statsItem(
                        "Next Eligible",
                        displayErrorText,
                        Icons.verified,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: Colors.white),
          );
        }

        if (!snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: Colors.white),
          );
        }

        final docs = List<QueryDocumentSnapshot>.from(snapshot.data!.docs);
        docs.sort((a, b) {
          final aData = a.data() as Map<String, dynamic>?;
          final bData = b.data() as Map<String, dynamic>?;
          final aTimestamp = aData?['timestamp'] as Timestamp?;
          final bTimestamp = bData?['timestamp'] as Timestamp?;
          if (aTimestamp == null && bTimestamp == null) return 0;
          if (aTimestamp == null) return 1;
          if (bTimestamp == null) return -1;
          return bTimestamp.compareTo(aTimestamp);
        });

        final donations = docs.length;

        final livesSaved = donations * 3;

        DateTime? lastDonation;

        if (docs.isNotEmpty) {
          final timestamp = docs.first['timestamp'];

          if (timestamp != null) {
            lastDonation = (timestamp as Timestamp).toDate();
          }
        }

        final daysLeft = _calculateDaysLeft(lastDonation);

        return Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFFE54D53), Color(0xFFC62828)],
            ),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                "Your Impact",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 24),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _statsItem("Donations", "$donations", Icons.favorite),

                  _statsItem("Lives Saved", "$livesSaved", Icons.people),

                  GestureDetector(
                    onTap: _verifyCertificate,
                    child: _statsItem(
                      "Next Eligible",
                      daysLeft == 0 ? "Verify" : "${daysLeft}d",
                      Icons.verified,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _statsItem(String title, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: Colors.white),

        const SizedBox(height: 8),

        isVerifying
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
            : Text(
                value,
                style: const TextStyle(
                  fontSize: 22,
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),

        const SizedBox(height: 4),

        Text(title, style: const TextStyle(color: Colors.white70)),
      ],
    );
  }

  /////////////////////////////////////////////////////////
  /// DAYS LEFT
  /////////////////////////////////////////////////////////

  int _calculateDaysLeft(DateTime? lastDonation) {
    if (verifiedEligibleDate != null) {
      final days = verifiedEligibleDate!.difference(DateTime.now()).inDays;

      return days > 0 ? days : 0;
    }

    if (lastDonation == null) return 0;

    final nextDate = lastDonation.add(const Duration(days: 90));

    final days = nextDate.difference(DateTime.now()).inDays;

    return days > 0 ? days : 0;
  }

  /////////////////////////////////////////////////////////
  /// URGENT REQUESTS
  /////////////////////////////////////////////////////////

  Widget _buildUrgentRequests() {
    return StreamBuilder<QuerySnapshot>(
      stream: _urgentRequestsStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          final error = snapshot.error;
          debugPrint("Firestore Urgent Requests Stream Error: $error");
          if (error is FirebaseException) {
            debugPrint("Firestore Error Code: ${error.code}");
            debugPrint("Firestore Error Message: ${error.message}");
          }
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.red.shade100),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Icon(Icons.error_outline, color: Colors.red.shade700),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        kDebugMode
                            ? "Failed to load urgent requests: ${error.toString()}"
                            : "Failed to load urgent requests. Check connection.",
                        style: TextStyle(
                          color: Colors.red.shade800,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: () {
                    setState(() {
                      _initUrgentStream();
                    });
                  },
                  icon: const Icon(Icons.refresh, size: 16),
                  label: const Text("Retry", style: TextStyle(fontSize: 12)),
                ),
              ],
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: Colors.red),
          );
        }

        final now = DateTime.now();
        final docs = List<QueryDocumentSnapshot>.from(snapshot.data?.docs ?? []).where((doc) {
          final requestData = doc.data() as Map<String, dynamic>?;
          if (requestData == null) return false;
          final timestamp = requestData['timestamp'] as Timestamp?;
          if (timestamp == null) return true;
          
          final urgency = requestData['urgency'] as String?;
          final bool isUrgent = (requestData['isUrgent'] == true) || (urgency?.toLowerCase() == 'urgent');
          final diff = now.difference(timestamp.toDate());
          
          if (isUrgent) {
            return diff.inHours < 48;
          } else {
            return diff.inHours < 168;
          }
        }).toList();

        if (docs.isEmpty) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.02),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                Icon(
                  Icons.check_circle_outline_rounded,
                  color: Colors.green.shade300,
                  size: 40,
                ),
                const SizedBox(height: 12),
                const Text(
                  "No Urgent Requests!",
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: Color(0xFF2D3142),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "Everyone is currently safe and sound.",
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
                ),
              ],
            ),
          );
        }

        docs.sort((a, b) {
          final aData = a.data() as Map<String, dynamic>?;
          final bData = b.data() as Map<String, dynamic>?;
          final aTimestamp = aData?['timestamp'] as Timestamp?;
          final bTimestamp = bData?['timestamp'] as Timestamp?;
          if (aTimestamp == null && bTimestamp == null) return 0;
          if (aTimestamp == null) return 1;
          if (bTimestamp == null) return -1;
          return bTimestamp.compareTo(aTimestamp);
        });

        return SizedBox(
          height: 155,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final request = docs[index].data() as Map<String, dynamic>;
              final bloodGroup = request['bloodGroup'] ?? 'N/A';
              final place = request['place'] ?? 'N/A';
              final hospital = request['hospital'] ?? 'N/A';
              final name = request['name'] ?? 'No Name';

              return GestureDetector(
                onTap: () => _openRequestDetail(request, docs[index].id),
                child: Container(
                  width: 280,
                  margin: const EdgeInsets.only(right: 14, bottom: 4),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(22),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.04),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.red.shade50,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              bloodGroup,
                              style: const TextStyle(
                                color: Colors.red,
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              "URGENT REQUEST",
                              style: TextStyle(
                                color: Colors.red.shade700,
                                fontWeight: FontWeight.w800,
                                fontSize: 11,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        name,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF2D3142),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on_rounded,
                            size: 14,
                            color: Colors.grey,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              place,
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey.shade600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            Icons.local_hospital_rounded,
                            size: 14,
                            color: Colors.grey,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              hospital,
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey.shade600,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
