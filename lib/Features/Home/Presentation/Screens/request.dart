import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:flutter_application_1/Features/Login/Presentation/Provider/auth_provider.dart';

class Request extends StatefulWidget {
  const Request({super.key});

  @override
  State<Request> createState() => _RequestState();
}

class _RequestState extends State<Request> with TickerProviderStateMixin {
  String? selectedBloodFor;
  String? selectedCity;
  String? selectedBloodGroup;

  bool showMoreDetails = false;
  bool isUrgent = false;
  bool _isSubmitting = false;

  final TextEditingController nameController = TextEditingController();
  final TextEditingController ageController = TextEditingController();
  final TextEditingController hospitalController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();

  final List<String> bloodGroups = [
    "A+",
    "A-",
    "B+",
    "B-",
    "AB+",
    "AB-",
    "O+",
    "O-",
  ];

  final List<String> keralaCities = [
    "Thiruvananthapuram",
    "Kochi",
    "Kozhikode",
    "Thrissur",
    "Kollam",
    "Alappuzha",
    "Kottayam",
    "Kannur",
    "Palakkad",
    "Malappuram",
    "Kasaragod",
    "Pathanamthitta",
    "Idukki",
    "Mumbai",
  ];

  @override
  void dispose() {
    nameController.dispose();
    ageController.dispose();
    hospitalController.dispose();
    phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,

      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,

        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),

        centerTitle: true,

        title: const Text(
          "Request for Blood",
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),

        actions: [
          IconButton(
            icon: const Icon(Icons.search, color: Colors.black),
            onPressed: () {},
          ),
        ],
      ),

      body: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0.0, end: 1.0),
        duration: const Duration(milliseconds: 800),
        curve: Curves.easeOutCubic,
        builder: (context, value, child) {
          return Transform.translate(
            offset: Offset(0, 40 * (1 - value)),
            child: Opacity(opacity: value, child: child),
          );
        },
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),

          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,

            children: [
              /// Blood For
              const Text(
                "Blood for",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),

              const SizedBox(height: 8),

              _dropdownField(
                value: selectedBloodFor,
                hint: "Friend",
                items: ["Myself", "Friend", "Family"],
                onChanged: (val) => setState(() => selectedBloodFor = val),
              ),

              const SizedBox(height: 20),

              /// City Preference
              const Text(
                "City Preference",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),

              const SizedBox(height: 8),

              _dropdownField(
                value: selectedCity,
                hint: "Select your city",
                items: keralaCities,
                onChanged: (val) => setState(() => selectedCity = val),
              ),

              const SizedBox(height: 20),

              /// Urgent Section
              /// Urgent Section
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.red.shade100),
                ),
                child: Row(
                  children: [
                    /// Question
                    const Expanded(
                      child: Text(
                        "Is this an urgent blood request?",
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 15,
                        ),
                      ),
                    ),

                    /// Previous Switch Button
                    Switch(
                      value: isUrgent,
                      activeThumbColor: Colors.red,
                      onChanged: (value) {
                        setState(() {
                          isUrgent = value;
                        });
                      },
                    ),

                    const SizedBox(width: 8),

                    /// Info Button
                    GestureDetector(
                      onTap: () {
                        showDialog(
                          context: context,
                          builder: (_) => Dialog(
                            backgroundColor: Colors.transparent,
                            insetPadding: const EdgeInsets.symmetric(
                              horizontal: 28,
                              vertical: 24,
                            ),

                            child: Container(
                              width: MediaQuery.of(context).size.width * 0.78,

                              padding: const EdgeInsets.all(22),

                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(28),

                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.red.withOpacity(0.15),
                                    blurRadius: 25,
                                    offset: const Offset(0, 10),
                                  ),
                                ],
                              ),

                              child: Column(
                                mainAxisSize: MainAxisSize.min,

                                children: [
                                  /// Top Blood Icon
                                  Container(
                                    width: 75,
                                    height: 75,

                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Colors.red.shade50,
                                    ),

                                    child: Icon(
                                      Icons.bloodtype,
                                      color: Colors.red.shade400,
                                      size: 42,
                                    ),
                                  ),

                                  const SizedBox(height: 18),

                                  /// Title
                                  Text(
                                    "Urgent Blood Request",
                                    textAlign: TextAlign.center,

                                    style: TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.red.shade400,
                                    ),
                                  ),

                                  const SizedBox(height: 16),

                                  /// Description
                                  const Text(
                                    "This request will be marked as HIGH PRIORITY.\n\n"
                                    "Use this option only for serious medical emergencies "
                                    "where blood is needed immediately.\n\n"
                                    "⚠ Blood is expected within 24 hours.\n\n"
                                    "⏳ Requests automatically expire after 48 hours "
                                    "and must be renewed again.",

                                    textAlign: TextAlign.center,

                                    style: TextStyle(
                                      fontSize: 15,
                                      height: 1.6,
                                      color: Colors.black87,
                                    ),
                                  ),

                                  const SizedBox(height: 24),

                                  /// Button
                                  SizedBox(
                                    width: double.infinity,
                                    height: 50,

                                    child: ElevatedButton(
                                      onPressed: () => Navigator.pop(context),

                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: Colors.red,
                                        elevation: 0,

                                        shape: RoundedRectangleBorder(
                                          borderRadius: BorderRadius.circular(
                                            16,
                                          ),
                                        ),
                                      ),

                                      child: const Text(
                                        "UNDERSTOOD",

                                        style: TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                          letterSpacing: 1,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                      child: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: Colors.red.shade400,
                          shape: BoxShape.circle,
                        ),
                        child: const Center(
                          child: Text(
                            "i",
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              /// Add More Details
              Center(
                child: TextButton.icon(
                  onPressed: () =>
                      setState(() => showMoreDetails = !showMoreDetails),

                  icon: Text(
                    "Add More Details",
                    style: TextStyle(
                      color: Colors.red.shade400,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  label: Icon(
                    showMoreDetails
                        ? Icons.keyboard_arrow_up
                        : Icons.keyboard_arrow_down,
                    color: Colors.red.shade400,
                  ),
                ),
              ),

              if (showMoreDetails) ...[
                const SizedBox(height: 10),

                _inputField("Patient Name", nameController, Icons.person),

                const SizedBox(height: 10),

                _inputField(
                  "Age",
                  ageController,
                  Icons.calendar_today,
                  TextInputType.number,
                ),

                const SizedBox(height: 10),

                _inputField(
                  "Hospital",
                  hospitalController,
                  Icons.local_hospital,
                ),

                const SizedBox(height: 10),

                _inputField(
                  "Phone",
                  phoneController,
                  Icons.phone,
                  TextInputType.phone,
                ),
              ],

              const SizedBox(height: 20),

              /// Blood Group
              const Text(
                "Select Blood Group",
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),

              const SizedBox(height: 20),

              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: bloodGroups.length,

                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 20,
                  childAspectRatio: 0.8,
                ),

                itemBuilder: (context, index) {
                  final group = bloodGroups[index];
                  final isSelected = group == selectedBloodGroup;

                  return GestureDetector(
                    onTap: () => setState(() => selectedBloodGroup = group),

                    child: Center(
                      child: Transform.rotate(
                        angle: 3.141592653589793 / 4,
                        child: Container(
                          width: 54,
                          height: 54,
                          decoration: BoxDecoration(
                            color: isSelected
                                ? Colors.red.shade400
                                : Colors.white,
                            borderRadius: const BorderRadius.only(
                              topLeft: Radius.circular(0),
                              topRight: Radius.circular(27),
                              bottomLeft: Radius.circular(27),
                              bottomRight: Radius.circular(27),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: isSelected
                                    ? Colors.red.withOpacity(0.4)
                                    : Colors.black.withOpacity(0.05),
                                blurRadius: 6,
                                offset: const Offset(2, 2),
                              ),
                            ],
                            border: Border.all(
                              color: isSelected
                                  ? Colors.red.shade400
                                  : Colors.red.shade100,
                              width: 1,
                            ),
                          ),
                          child: Align(
                            alignment: const Alignment(0.1, 0.1),
                            child: Transform.rotate(
                              angle: -3.141592653589793 / 4,
                              child: Text(
                                group,
                                style: TextStyle(
                                  color: isSelected
                                      ? Colors.white
                                      : Colors.red.shade400,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),

              const SizedBox(height: 40),

              /// Submit Button
              SizedBox(
                width: double.infinity,
                height: 55,

                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _submit,

                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFE54D53),

                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),

                    elevation: 0,
                  ),

                  child: _isSubmitting
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text(
                          "SUBMIT",
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            letterSpacing: 1.2,
                          ),
                        ),
                ),
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  Widget _inputField(
    String label,
    TextEditingController controller,
    IconData icon, [
    TextInputType type = TextInputType.text,
  ]) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: TextField(
        controller: controller,
        keyboardType: type,
        decoration: InputDecoration(
          hintText: label,
          hintStyle: TextStyle(color: Colors.grey.shade500),
          filled: true,
          fillColor: Colors.transparent,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 16,
          ),
          border: InputBorder.none,
        ),
      ),
    );
  }

  Widget _dropdownField({
    required String? value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
    required String hint,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
        border: Border.all(color: Colors.grey.shade200),
      ),

      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,

          hint: Text(hint, style: TextStyle(color: Colors.grey.shade600)),

          isExpanded: true,
          icon: const Icon(Icons.keyboard_arrow_down),

          items: items
              .map((e) => DropdownMenuItem(value: e, child: Text(e)))
              .toList(),

          onChanged: onChanged,
        ),
      ),
    );
  }

  Future<void> _submit() async {
    // ── Validation ──
    if (selectedBloodFor == null ||
        selectedCity == null ||
        selectedBloodGroup == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please select blood for, city and blood group"),
        ),
      );
      return;
    }

    // ── Auth check ──
    final currentUserId = context.read<AppAuthProvider>().currentUserId;
    if (currentUserId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("You must be logged in to submit a request"),
        ),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      await FirebaseFirestore.instance.collection('requests').add({
        "userId": currentUserId,
        "bloodFor": selectedBloodFor,
        "place": selectedCity,
        "bloodGroup": selectedBloodGroup,
        "name": nameController.text.trim(),
        "age": ageController.text.trim(),
        "hospital": hospitalController.text.trim(),
        "phone": phoneController.text.trim(),
        "isUrgent": isUrgent,
        "timestamp": FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Request submitted successfully"),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context, "success");
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error: $e")));
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }
}
