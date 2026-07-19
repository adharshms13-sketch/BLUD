import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_application_1/Features/Home/Presentation/Screens/request_detail_sheet.dart';

class Donate extends StatefulWidget {
  const Donate({super.key});

  @override
  State<Donate> createState() => _DonateState();
}

class _DonateState extends State<Donate> with TickerProviderStateMixin {
  // ─── State ───────────────────────────────────────────────────────────────
  String? selectedBloodGroup;
  String? selectedPlace;
  bool _isRegistering = false;

  late final AnimationController _headerController;
  late final Animation<double> _headerFade;

  late Stream<QuerySnapshot<Map<String, dynamic>>> _requestsStreamVar;
  late Stream<QuerySnapshot> _campsStreamVar;

  StreamController<QuerySnapshot<Map<String, dynamic>>>? _requestsController;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _requestsPrimarySub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _requestsFallbackSub;

  void _cleanupRequestsStream() {
    _requestsPrimarySub?.cancel();
    _requestsPrimarySub = null;
    _requestsFallbackSub?.cancel();
    _requestsFallbackSub = null;
    _requestsController?.close();
    _requestsController = null;
  }

  // ─── Constants ───────────────────────────────────────────────────────────
  static const _kRed = Color(0xFFD32F2F);
  static const _kRedLight = Color(0xFFFF5252);
  static const _kBg = Color(0xFFF5F6FA);

  static const _bloodGroups = [
    'A+', 'A-', 'B+', 'B-', 'O+', 'O-', 'AB+', 'AB-',
  ];

  static const _districts = [
    'Thiruvananthapuram', 'Ernakulam', 'Kochi', 'Kozhikode', 'Thrissur',
    'Kollam', 'Alappuzha', 'Kottayam', 'Kannur', 'Palakkad',
    'Malappuram', 'Kasaragod', 'Pathanamthitta', 'Idukki', 'Mumbai',
  ];

  // ─── Lifecycle ────────────────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    _headerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _headerFade = CurvedAnimation(
      parent: _headerController,
      curve: Curves.easeOut,
    );
    _headerController.forward();
    _updateRequestsStream();
    _campsStreamVar = FirebaseFirestore.instance
        .collection('blood_camps')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  @override
  void dispose() {
    _headerController.dispose();
    _cleanupRequestsStream();
    super.dispose();
  }

  // ─── Firestore Stream ─────────────────────────────────────────────────────
  void _updateRequestsStream() {
    _cleanupRequestsStream();
    _requestsController = StreamController<QuerySnapshot<Map<String, dynamic>>>.broadcast();

    Query<Map<String, dynamic>> primaryRef =
        FirebaseFirestore.instance.collection('requests');
    Query<Map<String, dynamic>> fallbackRef =
        FirebaseFirestore.instance.collection('requests');

    if (selectedBloodGroup != null) {
      primaryRef = primaryRef.where('bloodGroup', isEqualTo: selectedBloodGroup);
      fallbackRef = fallbackRef.where('bloodGroup', isEqualTo: selectedBloodGroup);
    }
    if (selectedPlace != null) {
      primaryRef = primaryRef.where('place', isEqualTo: selectedPlace);
      fallbackRef = fallbackRef.where('place', isEqualTo: selectedPlace);
    }

    _requestsPrimarySub = primaryRef
        .orderBy('timestamp', descending: true)
        .snapshots()
        .listen(
      (data) {
        if (_requestsController != null && !_requestsController!.isClosed) {
          _requestsController!.add(data);
        }
      },
      onError: (error) {
        debugPrint("Firestore Requests primary stream failed, trying fallback. Error: $error");
        _requestsPrimarySub?.cancel();
        _requestsPrimarySub = null;

        _requestsFallbackSub = fallbackRef.snapshots().listen(
          (fallbackData) {
            if (_requestsController != null && !_requestsController!.isClosed) {
              _requestsController!.add(fallbackData);
            }
          },
          onError: (fallbackError) {
            debugPrint("Firestore Requests fallback stream failed. Error: $fallbackError");
            if (_requestsController != null && !_requestsController!.isClosed) {
              _requestsController!.addError(fallbackError);
            }
          },
        );
      },
    );

    _requestsStreamVar = _requestsController!.stream;
  }

  // ─── Actions ──────────────────────────────────────────────────────────────

  /// Opens the device dialler with the given phone number.
  Future<void> _callPhone(String phone) async {
    final uri = Uri(scheme: 'tel', path: phone);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      _showSnackBar('Could not launch dialler for $phone', isError: true);
    }
  }

  /// Registers the current user for a blood camp.
  Future<void> _registerForCamp(
    Map<String, dynamic> camp,
    String campId,
  ) async {
    if (_isRegistering) return;
    setState(() => _isRegistering = true);

    try {
      // Record the registration in Firestore.
      await FirebaseFirestore.instance
          .collection('blood_camps')
          .doc(campId)
          .collection('registrations')
          .add({
        'registeredAt': FieldValue.serverTimestamp(),
        'userId': FirebaseAuth.instance.currentUser?.uid,
      });

      _showSnackBar('Registered for ${camp['title']} successfully!');
    } on FirebaseException catch (e) {
      _showSnackBar(e.message ?? 'Registration failed', isError: true);
    } finally {
      if (mounted) setState(() => _isRegistering = false);
    }
  }

  void _clearFilters() {
    HapticFeedback.lightImpact();
    setState(() {
      selectedBloodGroup = null;
      selectedPlace = null;
      _updateRequestsStream();
    });
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.check_circle_outline,
              color: Colors.white,
              size: 18,
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: isError ? Colors.red.shade700 : Colors.green.shade700,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  /// Opens a bottom sheet with full details of a blood request.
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

  // ─── Build ────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kBg,
      appBar: _buildAppBar(),
      body: Column(
        children: [
          FadeTransition(opacity: _headerFade, child: _buildFilterSection()),
          _buildSectionHeader(
            icon: Icons.local_hospital_rounded,
            label: 'Live Blood Camps',
          ),
          _buildCampsList(),
          const SizedBox(height: 4),
          _buildSectionHeader(
            icon: Icons.volunteer_activism_rounded,
            label: 'Blood Requests',
          ),
          Expanded(child: _buildRequestsList()),
        ],
      ),
    );
  }

  // ─── AppBar ───────────────────────────────────────────────────────────────
  PreferredSizeWidget _buildAppBar() => AppBar(
        elevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        foregroundColor: Colors.white,
        title: const Text(
          'Donate Blood',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 20,
            letterSpacing: 0.3,
            color: Colors.white,
          ),
        ),
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [_kRed, _kRedLight],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search_rounded),
            tooltip: 'Search requests',
            onPressed: () {
              // TODO: implement search delegate
            },
          ),
        ],
      );

  // ─── Filter Section ───────────────────────────────────────────────────────
  Widget _buildFilterSection() {
    final hasFilters = selectedBloodGroup != null || selectedPlace != null;

    return Container(
      padding: EdgeInsets.fromLTRB(16, 16, 16, hasFilters ? 8 : 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.07),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _buildDropdown(
                  hint: 'Blood Group',
                  value: selectedBloodGroup,
                  items: _bloodGroups,
                  icon: Icons.bloodtype_rounded,
                  onChanged: (v) => setState(() {
                    selectedBloodGroup = v;
                    _updateRequestsStream();
                  }),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildDropdown(
                  hint: 'District',
                  value: selectedPlace,
                  items: _districts,
                  icon: Icons.location_city_rounded,
                  onChanged: (v) => setState(() {
                    selectedPlace = v;
                    _updateRequestsStream();
                  }),
                ),
              ),
            ],
          ),
          if (hasFilters)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: _clearFilters,
                icon: const Icon(Icons.cancel_rounded, size: 16),
                label: const Text('Clear filters'),
                style: TextButton.styleFrom(
                  foregroundColor: _kRed,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDropdown({
    required String hint,
    required String? value,
    required List<String> items,
    required IconData icon,
    required ValueChanged<String?> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F3FA),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: value != null ? _kRed.withOpacity(0.4) : Colors.transparent,
        ),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          icon: Icon(
            Icons.keyboard_arrow_down_rounded,
            color: value != null ? _kRed : Colors.grey,
          ),
          hint: Row(
            children: [
              Icon(icon, size: 16, color: Colors.grey),
              const SizedBox(width: 6),
              Text(
                hint,
                style: const TextStyle(fontSize: 13, color: Colors.grey),
              ),
            ],
          ),
          selectedItemBuilder: (_) => items
              .map(
                (e) => Row(
                  children: [
                    Icon(icon, size: 16, color: _kRed),
                    const SizedBox(width: 6),
                    Text(
                      e,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: _kRed,
                      ),
                    ),
                  ],
                ),
              )
              .toList(),
          items: items
              .map(
                (e) => DropdownMenuItem(
                  value: e,
                  child: Text(e, style: const TextStyle(fontSize: 14)),
                ),
              )
              .toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }

  // ─── Section Header ───────────────────────────────────────────────────────
  Widget _buildSectionHeader({
    required IconData icon,
    required String label,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: _kRed.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: _kRed, size: 18),
          ),
          const SizedBox(width: 10),
          Text(
            label,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.2,
            ),
          ),
        ],
      ),
    );
  }

  // ─── Camps List ───────────────────────────────────────────────────────────
  Widget _buildCampsList() => SizedBox(
        height: 230,
        child: StreamBuilder<QuerySnapshot>(
          stream: _campsStreamVar,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              debugPrint("Firestore Camps Stream Error: ${snapshot.error}");
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error_outline, color: Colors.red.shade300, size: 36),
                      const SizedBox(height: 8),
                      Text(
                        kDebugMode 
                            ? 'Failed to load camps:\n${snapshot.error}' 
                            : 'Failed to load camps',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.red.shade300, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              );
            }

            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(color: _kRed),
              );
            }

            if (!snapshot.hasData) {
              return const Center(
                child: CircularProgressIndicator(color: _kRed),
              );
            }

            final docs = snapshot.data!.docs;

            if (docs.isEmpty) {
              return _buildEmptyState(
                icon: Icons.event_busy_rounded,
                message: 'No blood camps scheduled',
              );
            }

            return ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: docs.length,
              itemBuilder: (_, i) {
                final camp = docs[i].data() as Map<String, dynamic>;
                final campId = docs[i].id;
                return _CampCard(
                  camp: camp,
                  isRegistering: _isRegistering,
                  onRegister: () => _registerForCamp(camp, campId),
                );
              },
            );
          },
        ),
      );

  // ─── Requests List ────────────────────────────────────────────────────────
  Widget _buildRequestsList() => StreamBuilder<
          QuerySnapshot<Map<String, dynamic>>>(
        stream: _requestsStreamVar,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: _kRed),
            );
          }

          if (snapshot.hasError) {
            final error = snapshot.error;
            debugPrint("Firestore Requests Stream Error: $error");
            if (error is FirebaseException) {
              debugPrint("Firestore Error Code: ${error.code}");
              debugPrint("Firestore Error Message: ${error.message}");
            }
            
            final displayMessage = kDebugMode
                ? 'Failed to load requests.\nError: $error'
                : 'Failed to load requests.\nCheck your connection.';

            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.wifi_off_rounded,
                    size: 64,
                    color: Colors.red.shade200,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    displayMessage,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.red.shade300,
                      fontSize: 15,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _kRed,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: () {
                      setState(() {
                        _updateRequestsStream();
                        _campsStreamVar = FirebaseFirestore.instance
                            .collection('blood_camps')
                            .orderBy('createdAt', descending: true)
                            .snapshots();
                      });
                    },
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          final now = DateTime.now();
          final docs = List<QueryDocumentSnapshot<Map<String, dynamic>>>.from(
            snapshot.data?.docs ?? [],
          ).where((doc) {
            final data = doc.data();
            final timestamp = data['timestamp'] as Timestamp?;
            if (timestamp == null) return true;
            
            final urgency = data['urgency'] as String?;
            final bool isUrgent = (data['isUrgent'] == true) || (urgency?.toLowerCase() == 'urgent');
            final diff = now.difference(timestamp.toDate());
            
            if (isUrgent) {
              return diff.inHours < 48;
            } else {
              return diff.inHours < 168;
            }
          }).toList();
          docs.sort((a, b) {
            final aData = a.data();
            final bData = b.data();
            final aTimestamp = aData['timestamp'] as Timestamp?;
            final bTimestamp = bData['timestamp'] as Timestamp?;
            if (aTimestamp == null && bTimestamp == null) return 0;
            if (aTimestamp == null) return 1;
            if (bTimestamp == null) return -1;
            return bTimestamp.compareTo(aTimestamp);
          });

          if (docs.isEmpty) {
            return _buildEmptyState(
              icon: Icons.search_off_rounded,
              message: selectedBloodGroup != null || selectedPlace != null
                  ? 'No requests match your filters'
                  : 'No blood requests yet',
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
            itemCount: docs.length,
            itemBuilder: (_, i) {
              final doc = docs[i];
              final data = doc.data();
              return _AnimatedRequestCard(
                index: i,
                data: data,
                onTap: () => _openRequestDetail(data, doc.id),
                onCall: () {
                  final phone = data['phone'] as String? ?? '';
                  if (phone.isNotEmpty) _callPhone(phone);
                },
              );
            },
          );
        },
      );

  // ─── Empty State ──────────────────────────────────────────────────────────
  Widget _buildEmptyState({
    required IconData icon,
    required String message,
    bool isError = false,
  }) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 64,
            color: isError ? Colors.red.shade200 : Colors.grey.shade300,
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isError ? Colors.red.shade300 : Colors.grey.shade500,
              fontSize: 15,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// Camp Card
// ═══════════════════════════════════════════════════════════════════════════
class _CampCard extends StatelessWidget {
  const _CampCard({
    required this.camp,
    required this.isRegistering,
    required this.onRegister,
  });

  final Map<String, dynamic> camp;
  final bool isRegistering;
  final VoidCallback onRegister;

  static const _kRed = Color(0xFFD32F2F);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 290,
      margin: const EdgeInsets.only(right: 14, bottom: 4),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: _kRed.withOpacity(0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Title row
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: _kRed.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.bloodtype_rounded,
                  color: _kRed,
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  camp['title'] ?? 'Blood Camp',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          _InfoRow(Icons.location_on_rounded, camp['place'] ?? ''),
          const SizedBox(height: 8),
          _InfoRow(Icons.map_rounded, camp['district'] ?? ''),
          const SizedBox(height: 8),
          _InfoRow(Icons.calendar_today_rounded, camp['date'] ?? ''),
          const SizedBox(height: 8),
          _InfoRow(Icons.access_time_rounded, camp['time'] ?? ''),


        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// Animated Request Card
// ═══════════════════════════════════════════════════════════════════════════
class _AnimatedRequestCard extends StatelessWidget {
  const _AnimatedRequestCard({
    required this.index,
    required this.data,
    required this.onTap,
    required this.onCall,
  });

  final int index;
  final Map<String, dynamic> data;
  final VoidCallback onTap;
  final VoidCallback onCall;

  static const _kRed = Color(0xFFD32F2F);

  @override
  Widget build(BuildContext context) {
    final name = data['name'] ?? 'No Name';
    final blood = data['bloodGroup'] ?? '?';
    final place = data['place'] ?? data['city'] ?? 'Not specified';
    final phone = data['phone'] ?? '';
    final Timestamp? ts =
        data['timestamp'] is Timestamp ? data['timestamp'] as Timestamp : null;
    final dateStr = ts != null
        ? DateFormat('dd MMM yyyy').format(ts.toDate())
        : 'No date';

    final urgency = data['urgency'] as String?;
    final bool isUrgent = (data['isUrgent'] == true) || (urgency?.toLowerCase() == 'urgent');

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 350 + index * 80),
      curve: Curves.easeOutCubic,
      builder: (_, v, child) => Opacity(
        opacity: v,
        child: Transform.translate(
          offset: Offset(0, 24 * (1 - v)),
          child: child,
        ),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: isUrgent
              ? Border.all(color: _kRed.withOpacity(0.35), width: 1.5)
              : null,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                // ── Blood badge
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 56,
                      height: 56,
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
                          fontSize: 15,
                        ),
                      ),
                    ),
                    if (isUrgent)
                      Positioned(
                        top: -4,
                        right: -4,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.orange.shade700,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'URGENT',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 8,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),

                const SizedBox(width: 14),

                // ── Details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 6),
                      _InfoRow(Icons.location_on_rounded, place),
                      const SizedBox(height: 4),
                      _InfoRow(Icons.access_time_rounded, dateStr),
                    ],
                  ),
                ),

                const SizedBox(width: 8),

                // ── Call button
                Column(
                  children: [
                    if (phone.isNotEmpty)
                      InkWell(
                        onTap: onCall,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Colors.green.shade50,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Icons.phone_rounded,
                            color: Colors.green.shade700,
                            size: 20,
                          ),
                        ),
                      ),
                    const SizedBox(height: 8),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: Colors.grey,
                      size: 20,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
// Shared Info Row
// ═══════════════════════════════════════════════════════════════════════════
class _InfoRow extends StatelessWidget {
  const _InfoRow(this.icon, this.text);
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 14, color: Colors.grey.shade500),
        const SizedBox(width: 5),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13,
              color: Colors.grey.shade700,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}