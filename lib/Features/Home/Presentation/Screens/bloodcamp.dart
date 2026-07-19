import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_application_1/Features/Home/Presentation/Screens/conductcamp.dart';

class Bloodcamp extends StatefulWidget {
  const Bloodcamp({super.key});

  @override
  State<Bloodcamp> createState() => _BloodcampState();
}

class _BloodcampState extends State<Bloodcamp> {
  String selectedDistrict = "All";

  final List<String> districts = [
    "All",
    "Thiruvananthapuram",
    "Kollam",
    "Pathanamthitta",
    "Alappuzha",
    "Kottayam",
    "Idukki",
    "Ernakulam",
    "Thrissur",
    "Palakkad",
    "Malappuram",
    "Kozhikode",
    "Wayanad",
    "Kannur",
    "Kasaragod",
  ];

  late Stream<QuerySnapshot<Map<String, dynamic>>> _campsStream;
  StreamController<QuerySnapshot<Map<String, dynamic>>>? _campsController;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _campsPrimarySub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _campsFallbackSub;

  void _cleanupCampsStream() {
    _campsPrimarySub?.cancel();
    _campsPrimarySub = null;
    _campsFallbackSub?.cancel();
    _campsFallbackSub = null;
    _campsController?.close();
    _campsController = null;
  }

  @override
  void initState() {
    super.initState();
    _updateCampsStream();
  }

  @override
  void dispose() {
    _cleanupCampsStream();
    super.dispose();
  }

  DateTime? _parseTimestamp(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  void _updateCampsStream() {
    _cleanupCampsStream();
    _campsController = StreamController<QuerySnapshot<Map<String, dynamic>>>.broadcast();

    Query<Map<String, dynamic>> primaryRef = FirebaseFirestore.instance.collection('blood_camps');
    Query<Map<String, dynamic>> fallbackRef = FirebaseFirestore.instance.collection('blood_camps');

    if (selectedDistrict != "All") {
      primaryRef = primaryRef.where('district', isEqualTo: selectedDistrict);
      fallbackRef = fallbackRef.where('district', isEqualTo: selectedDistrict);
    }

    _campsPrimarySub = primaryRef
        .orderBy('createdAt', descending: true)
        .snapshots()
        .listen(
      (data) {
        if (_campsController != null && !_campsController!.isClosed) {
          _campsController!.add(data);
        }
      },
      onError: (error) {
        debugPrint("Firestore camps primary stream failed, trying fallback. Error: $error");
        _campsPrimarySub?.cancel();
        _campsPrimarySub = null;

        _campsFallbackSub = fallbackRef.snapshots().listen(
          (fallbackData) {
            if (_campsController != null && !_campsController!.isClosed) {
              _campsController!.add(fallbackData);
            }
          },
          onError: (fallbackError) {
            debugPrint("Firestore camps fallback stream failed. Error: $fallbackError");
            if (_campsController != null && !_campsController!.isClosed) {
              _campsController!.addError(fallbackError);
            }
          },
        );
      },
    );

    _campsStream = _campsController!.stream;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FE),

      /// 🔴 APPBAR
      appBar: AppBar(
        backgroundColor: Colors.red,
        elevation: 0,
        title: const Text(
          "Blood Donation Camps",
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),

        actions: [
          IconButton(
            icon: const Icon(Icons.add_business),
            color: Colors.white,

            /// ➕ CREATE CAMP
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      const ConductCampPage(),
                ),
              );
            },
          ),
        ],
      ),

      body: Column(
        children: [

          /// 🔽 FILTER DROPDOWN
          Container(
            margin: const EdgeInsets.all(16),

            padding:
                const EdgeInsets.symmetric(
              horizontal: 16,
            ),

            decoration: BoxDecoration(
              color: Colors.white,

              borderRadius:
                  BorderRadius.circular(16),

              boxShadow: [
                BoxShadow(
                  color: Colors.black
                      .withOpacity(0.05),

                  blurRadius: 10,
                ),
              ],
            ),

            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: selectedDistrict,

                isExpanded: true,

                icon:
                    const Icon(Icons.filter_list),

                items:
                    districts.map((district) {

                  return DropdownMenuItem(
                    value: district,

                    child: Text(district),
                  );
                }).toList(),

                onChanged: (value) {

                  setState(() {
                    selectedDistrict =
                        value ?? "All";
                    _updateCampsStream();
                  });
                },
              ),
            ),
          ),

          /// 📋 CAMP LIST
          Expanded(
            child: StreamBuilder<
                QuerySnapshot<
                    Map<String, dynamic>>>(
              stream: _campsStream,

              builder: (context, snapshot) {

                /// ⏳ LOADING
                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child:
                        CircularProgressIndicator(
                      color: Colors.red,
                    ),
                  );
                }

                /// ❌ ERROR
                if (snapshot.hasError) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.error_outline,
                          size: 60,
                          color: Colors.red.shade300,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          "Failed to load camps",
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey.shade800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 32),
                          child: Text(
                            "Error: ${snapshot.error}",
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                          ),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: () {
                            setState(() {
                              _updateCampsStream();
                            });
                          },
                          icon: const Icon(Icons.refresh),
                          label: const Text("Retry"),
                        ),
                      ],
                    ),
                  );
                }

                /// 📭 EMPTY
                if (!snapshot.hasData ||
                    snapshot.data!.docs.isEmpty) {
                  return const Center(
                    child: Text(
                      "No camps found",
                      style: TextStyle(
                        fontSize: 16,
                      ),
                    ),
                  );
                }

                final camps = List<QueryDocumentSnapshot<Map<String, dynamic>>>.from(snapshot.data!.docs);
                camps.sort((a, b) {
                  final aData = a.data();
                  final bData = b.data();
                  final aTime = _parseTimestamp(aData['createdAt']);
                  final bTime = _parseTimestamp(bData['createdAt']);
                  if (aTime == null && bTime == null) return 0;
                  if (aTime == null) return 1;
                  if (bTime == null) return -1;
                  return bTime.compareTo(aTime);
                });

                return ListView.builder(
                  padding:
                      const EdgeInsets.symmetric(
                    horizontal: 16,
                  ),

                  itemCount: camps.length,

                  itemBuilder:
                      (context, index) {

                    final data =
                        camps[index].data();

                    return TweenAnimationBuilder<
                        double>(
                      tween: Tween(
                        begin: 0,
                        end: 1,
                      ),

                      duration: Duration(
                        milliseconds:
                            300 + (index * 100),
                      ),

                      curve: Curves.easeOutQuart,

                      builder:
                          (
                            context,
                            value,
                            child,
                          ) {

                        return Transform.translate(
                          offset: Offset(
                            0,
                            30 * (1 - value),
                          ),

                          child: Opacity(
                            opacity: value,
                            child: child,
                          ),
                        );
                      },

                      /// ❤️ CARD
                      child: Container(
                        margin:
                            const EdgeInsets.only(
                          bottom: 16,
                        ),

                        padding:
                            const EdgeInsets.all(
                          18,
                        ),

                        decoration: BoxDecoration(
                          color: Colors.white,

                          borderRadius:
                              BorderRadius.circular(
                            22,
                          ),

                          boxShadow: [
                            BoxShadow(
                              color: Colors.black
                                  .withOpacity(
                                0.05,
                              ),

                              blurRadius: 10,
                            ),
                          ],
                        ),

                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment
                                  .start,

                          children: [

                            /// 🩸 TITLE
                            Row(
                              children: [

                                Container(
                                  padding:
                                      const EdgeInsets
                                          .all(
                                    12,
                                  ),

                                  decoration:
                                      BoxDecoration(
                                    color: Colors
                                        .red
                                        .shade50,

                                    borderRadius:
                                        BorderRadius
                                            .circular(
                                      14,
                                    ),
                                  ),

                                  child: const Icon(
                                    Icons.bloodtype,
                                    color:
                                        Colors.red,
                                  ),
                                ),

                                const SizedBox(
                                    width: 12),

                                Expanded(
                                  child: Text(
                                    data['title'] ??
                                        "",

                                    style:
                                        const TextStyle(
                                      fontSize: 18,

                                      fontWeight:
                                          FontWeight
                                              .bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(
                                height: 18),

                            /// 📍 PLACE
                            _infoRow(
                              Icons.location_on,
                              data['place'] ??
                                  "",
                            ),

                            const SizedBox(
                                height: 10),

                            /// 🗺️ DISTRICT
                            _infoRow(
                              Icons.map,
                              data['district'] ??
                                  "",
                            ),

                            const SizedBox(
                                height: 10),

                            /// 📅 DATE
                            _infoRow(
                              Icons.calendar_today,
                              data['date'] ?? "",
                            ),

                            const SizedBox(
                                height: 10),

                            /// ⏰ TIME
                            _infoRow(
                              Icons.access_time,
                              data['time'] ?? "",
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// 🔥 INFO ROW
  Widget _infoRow(
    IconData icon,
    String text,
  ) {

    return Row(
      children: [

        Icon(
          icon,
          color: Colors.red,
          size: 18,
        ),

        const SizedBox(width: 10),

        Expanded(
          child: Text(
            text,

            style: TextStyle(
              color: Colors.grey.shade700,

              fontWeight:
                  FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}