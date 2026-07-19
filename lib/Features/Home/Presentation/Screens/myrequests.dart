import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'request.dart';
import 'package:provider/provider.dart';
import 'package:flutter_application_1/Features/Login/Presentation/Provider/auth_provider.dart';

class Myrequests extends StatefulWidget {
  const Myrequests({super.key});

  @override
  State<Myrequests> createState() => _MyrequestsState();
}

class _MyrequestsState extends State<Myrequests> {
  Stream<QuerySnapshot>? _myRequestsStream;
  String? _cachedUserId;
  StreamController<QuerySnapshot>? _streamController;
  StreamSubscription<QuerySnapshot>? _primarySub;
  StreamSubscription<QuerySnapshot>? _fallbackSub;

  int _limit = 10;
  bool _hasMore = true;
  bool _isLoadingMore = false;
  late ScrollController _scrollController;

  @override
  void initState() {
    super.initState();
    _scrollController = ScrollController()..addListener(_scrollListener);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final currentUserId = Provider.of<AppAuthProvider>(context).currentUserId;
    if (currentUserId != null && currentUserId != _cachedUserId) {
      _limit = 10;
      _hasMore = true;
      _updateStream(currentUserId);
    }
  }

  void _scrollListener() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200) {
      _loadMore();
    }
  }

  void _loadMore() {
    if (_isLoadingMore || !_hasMore || _cachedUserId == null) return;
    setState(() {
      _isLoadingMore = true;
    });
    _limit += 10;
    _updateStream(_cachedUserId!);
  }

  DateTime? parseTimestamp(dynamic value) {
    if (value == null) return null;
    if (value is Timestamp) return value.toDate();
    if (value is int) return DateTime.fromMillisecondsSinceEpoch(value);
    if (value is String) {
      return DateTime.tryParse(value);
    }
    return null;
  }

  void _updateStream(String userId) {
    _cachedUserId = userId;
    _cleanupStream();

    _streamController = StreamController<QuerySnapshot>.broadcast();
    
    _primarySub = FirebaseFirestore.instance
        .collection("requests")
        .where("userId", isEqualTo: userId)
        .orderBy("timestamp", descending: true)
        .limit(_limit)
        .snapshots()
        .listen(
      (data) {
        if (mounted) {
          setState(() {
            _isLoadingMore = false;
          });
        }
        if (_streamController != null && !_streamController!.isClosed) {
          _streamController!.add(data);
          _hasMore = data.docs.length >= _limit;
        }
      },
      onError: (error) {
        debugPrint("Firestore MyRequests primary stream failed, trying fallback. Error: $error");
        if (mounted) {
          setState(() {
            _isLoadingMore = false;
          });
        }
        _primarySub?.cancel();
        _primarySub = null;
        
        _fallbackSub = FirebaseFirestore.instance
            .collection("requests")
            .where("userId", isEqualTo: userId)
            .limit(_limit)
            .snapshots()
            .listen(
          (fallbackData) {
            if (mounted) {
              setState(() {
                _isLoadingMore = false;
              });
            }
            if (_streamController != null && !_streamController!.isClosed) {
              _streamController!.add(fallbackData);
              _hasMore = fallbackData.docs.length >= _limit;
            }
          },
          onError: (fallbackError) {
            debugPrint("Firestore MyRequests fallback stream failed. Error: $fallbackError");
            if (mounted) {
              setState(() {
                _isLoadingMore = false;
              });
            }
            if (_streamController != null && !_streamController!.isClosed) {
              _streamController!.addError(fallbackError);
            }
          },
        );
      },
    );

    _myRequestsStream = _streamController!.stream;
  }

  void _cleanupStream() {
    _primarySub?.cancel();
    _primarySub = null;
    _fallbackSub?.cancel();
    _fallbackSub = null;
    _streamController?.close();
    _streamController = null;
  }

  @override
  void dispose() {
    _cleanupStream();
    super.dispose();
  }

  Future<void> refreshPage() async {
    setState(() {
      if (_cachedUserId != null) {
        _updateStream(_cachedUserId!);
      }
    });
  }

  /// DELETE REQUEST
  Future<void> deleteRequest(String docId) async {
    final confirm = await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Delete Request"),
          content: const Text("Are you sure you want to delete this request?"),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context, false);
              },
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () {
                Navigator.pop(context, true);
              },
              child: const Text(
                "Delete",
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        );
      },
    );

    if (confirm == true) {
      await FirebaseFirestore.instance
          .collection("requests")
          .doc(docId)
          .delete();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Request deleted"),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  /// VIEW DETAILS
  void showRequestDetails(Map<String, dynamic> data) {
    String formattedDate = "Not available";
    final dt = parseTimestamp(data['timestamp']);
    if (dt != null) {
      formattedDate =
          "${dt.day}/${dt.month}/${dt.year}  ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}";
    }

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 60,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              ),
              const SizedBox(height: 25),
              Text(
                "${data['bloodGroup']} Blood Request",
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 20),
              detailRow(Icons.person, "For", data['bloodFor'] ?? "N/A"),
              detailRow(Icons.location_on, "City", data['place'] ?? "N/A"),
              detailRow(
                Icons.local_hospital,
                "Hospital",
                data['hospital'] ?? "N/A",
              ),
              detailRow(Icons.phone, "Phone", data['phone'] ?? "N/A"),
              detailRow(Icons.calendar_today, "Age", data['age'].toString()),
              const Divider(height: 32),
              const Text(
                "Request History",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor: Colors.red.shade50,
                    child: const Icon(Icons.history, color: Colors.red),
                  ),
                  const SizedBox(width: 14),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Request Submitted",
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        formattedDate,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  Widget detailRow(IconData icon, String title, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: Colors.red.shade50,
            child: Icon(icon, color: Colors.red),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),

      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.red,
        foregroundColor: Colors.white,
        centerTitle: true,
        title: const Text(
          "My Requests",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),

      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Colors.red,
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const Request()),
          );
        },
        icon: const Icon(Icons.add, color: Colors.white),
        label: const Text("New Request", style: TextStyle(color: Colors.white)),
      ),

      body: Builder(
        builder: (context) {
          final currentUserId = context.watch<AppAuthProvider>().currentUserId;
          return currentUserId == null
              ? const Center(
                  child: Text(
                    "User not logged in",
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                )
              : RefreshIndicator(
                  color: Colors.red,
                  onRefresh: refreshPage,
                  child: StreamBuilder<QuerySnapshot>(
                    stream: _myRequestsStream,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        final error = snapshot.error;
                        debugPrint("Firestore MyRequests Stream Error: $error");
                        if (error is FirebaseException) {
                          debugPrint("Firestore Error Code: ${error.code}");
                          debugPrint(
                            "Firestore Error Message: ${error.message}",
                          );
                        }

                        return ListView(
                          children: [
                            SizedBox(
                              height: MediaQuery.of(context).size.height * 0.7,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.error_outline,
                                    size: 90,
                                    color: Colors.red.shade200,
                                  ),
                                  const SizedBox(height: 20),
                                  const Text(
                                    "Error Loading Requests",
                                    style: TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 32,
                                    ),
                                    child: Text(
                                      kDebugMode
                                          ? "Error details: $error"
                                          : "Unable to retrieve requests. Please check your connection or try again later.",
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 20),
                                  ElevatedButton.icon(
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: Colors.red,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 24,
                                        vertical: 12,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    onPressed: refreshPage,
                                    icon: const Icon(Icons.refresh),
                                    label: const Text("Retry"),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        );
                      }

                      if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
                        return const Center(
                          child: CircularProgressIndicator(color: Colors.red),
                        );
                      }

                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                        return ListView(
                          children: [
                            SizedBox(
                              height: MediaQuery.of(context).size.height * 0.7,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.bloodtype,
                                    size: 90,
                                    color: Colors.red.shade200,
                                  ),
                                  const SizedBox(height: 20),
                                  const Text(
                                    "No Requests Yet",
                                    style: TextStyle(
                                      fontSize: 24,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    "Your blood requests will appear here",
                                    style: TextStyle(
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        );
                      }

                      final requests = List<QueryDocumentSnapshot>.from(snapshot.data!.docs);
                      requests.sort((a, b) {
                        final aData = a.data() as Map<String, dynamic>?;
                        final bData = b.data() as Map<String, dynamic>?;
                        final aTime = parseTimestamp(aData?['timestamp']);
                        final bTime = parseTimestamp(bData?['timestamp']);
                        if (aTime == null && bTime == null) return 0;
                        if (aTime == null) return 1;
                        if (bTime == null) return -1;
                        return bTime.compareTo(aTime);
                      });

                      return ListView(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(16),
                        children: [
                          /// REQUEST COUNT
                          Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Colors.red, Color(0xFFFF6B6B)],
                              ),
                              borderRadius: BorderRadius.circular(24),
                            ),
                            child: Row(
                              children: [
                                const CircleAvatar(
                                  radius: 28,
                                  backgroundColor: Colors.white,
                                  child: Icon(
                                    Icons.favorite,
                                    color: Colors.red,
                                    size: 30,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      "${requests.length} Requests",
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 22,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    const Text(
                                      "Track your blood requests",
                                      style: TextStyle(color: Colors.white70),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),

                          const SizedBox(height: 20),

                          /// REQUESTS
                          ...requests.map((request) {
                            final data = request.data() as Map<String, dynamic>;

                            final bool isUrgent = (data['isUrgent'] == true) || (data['isUrgent']?.toString().toLowerCase() == 'true');

                            return GestureDetector(
                              onTap: () {
                                showRequestDetails(data);
                              },
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 18),
                                padding: const EdgeInsets.all(18),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(22),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withOpacity(0.05),
                                      blurRadius: 12,
                                      offset: const Offset(0, 5),
                                    ),
                                  ],
                                ),
                                child: Column(
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 16,
                                            vertical: 10,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.red.shade50,
                                            borderRadius: BorderRadius.circular(
                                              30,
                                            ),
                                          ),
                                          child: Text(
                                            data['bloodGroup'] ?? "",
                                            style: const TextStyle(
                                              color: Colors.red,
                                              fontWeight: FontWeight.bold,
                                              fontSize: 18,
                                            ),
                                          ),
                                        ),
                                        const Spacer(),
                                        if (isUrgent)
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 12,
                                              vertical: 7,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.red,
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                            ),
                                            child: const Text(
                                              "URGENT",
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),

                                    const SizedBox(height: 18),

                                    infoRow(
                                      Icons.location_on,
                                      data['place'] ?? "",
                                    ),
                                    infoRow(
                                      Icons.person,
                                      data['bloodFor'] ?? "",
                                    ),
                                    infoRow(
                                      Icons.local_hospital,
                                      data['hospital'] ?? "",
                                    ),

                                    const SizedBox(height: 12),

                                    Row(
                                      children: [
                                        Expanded(
                                          child: ElevatedButton.icon(
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor:
                                                  Colors.red.shade50,
                                              elevation: 0,
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(14),
                                              ),
                                            ),
                                            onPressed: () {
                                              showRequestDetails(data);
                                            },
                                            icon: const Icon(
                                              Icons.visibility,
                                              color: Colors.red,
                                            ),
                                            label: const Text(
                                              "View",
                                              style: TextStyle(
                                                color: Colors.red,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ),

                                        const SizedBox(width: 12),

                                        Expanded(
                                          child: ElevatedButton.icon(
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: Colors.red,
                                              elevation: 0,
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(14),
                                              ),
                                            ),
                                            onPressed: () {
                                              deleteRequest(request.id);
                                            },
                                            icon: const Icon(
                                              Icons.delete,
                                              color: Colors.white,
                                            ),
                                            label: const Text(
                                              "Delete",
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                          if (_isLoadingMore)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 16),
                              child: Center(
                                child: CircularProgressIndicator(color: Colors.red),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                );
        },
      ),
    );
  }

  Widget infoRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, color: Colors.red, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}
