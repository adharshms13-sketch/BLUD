import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class ConductCampPage extends StatefulWidget {
  const ConductCampPage({super.key});

  @override
  State<ConductCampPage> createState() => _ConductCampPageState();
}

class _ConductCampPageState extends State<ConductCampPage> {
  final _formKey = GlobalKey<FormState>();

  final TextEditingController titleController = TextEditingController();

  final TextEditingController placeController = TextEditingController();

  final TextEditingController dateController = TextEditingController();

  bool isLoading = false;

  String? selectedDistrict;

  String? selectedStartTime;
  String? selectedEndTime;

  final List<String> districts = [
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

  final List<String> timeSlots = [
    "06:00 AM",
    "07:00 AM",
    "08:00 AM",
    "09:00 AM",
    "10:00 AM",
    "11:00 AM",
    "12:00 PM",
    "01:00 PM",
    "02:00 PM",
    "03:00 PM",
    "04:00 PM",
    "05:00 PM",
    "06:00 PM",
    "07:00 PM",
    "08:00 PM",
  ];

  @override
  void dispose() {
    titleController.dispose();
    placeController.dispose();
    dateController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,

      initialDate: DateTime.now(),

      firstDate: DateTime.now(),

      lastDate: DateTime.now().add(const Duration(days: 365)),
    );

    if (picked != null) {
      dateController.text =
          "${picked.day}/"
          "${picked.month}/"
          "${picked.year}";
    }
  }

  Future<void> _createCamp() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (selectedDistrict == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Please select district")));

      return;
    }

    if (selectedStartTime == null || selectedEndTime == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Please select time")));

      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      await FirebaseFirestore.instance.collection('blood_camps').add({
        'title': titleController.text.trim(),

        'place': placeController.text.trim(),

        'district': selectedDistrict,

        'date': dateController.text.trim(),

        'startTime': selectedStartTime,

        'endTime': selectedEndTime,

        'time':
            "$selectedStartTime - "
            "$selectedEndTime",

        'createdAt': FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Camp Created Successfully"),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("Error: $e")));
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FE),

      appBar: AppBar(
        backgroundColor: Colors.red,

        elevation: 0,

        title: const Text(
          "Conduct Blood Camp",

          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),

        child: Form(
          key: _formKey,

          child: Column(
            children: [
              // HEADER
              Container(
                width: double.infinity,

                padding: const EdgeInsets.all(20),

                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Colors.red, Color(0xFFFF5252)],
                  ),

                  borderRadius: BorderRadius.circular(20),
                ),

                child: const Column(
                  children: [
                    Icon(Icons.local_hospital, color: Colors.white, size: 50),

                    SizedBox(height: 12),

                    Text(
                      "Organize A Blood Donation Camp",

                      textAlign: TextAlign.center,

                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 25),

              // CAMP NAME
              _field(titleController, "Camp Name", Icons.event),

              const SizedBox(height: 16),

              // PLACE
              _field(placeController, "Place", Icons.location_on),

              const SizedBox(height: 16),

              // DISTRICT
              DropdownButtonFormField<String>(
                initialValue: selectedDistrict,

                decoration: InputDecoration(
                  hintText: "Select District",

                  prefixIcon: const Icon(Icons.map),

                  filled: true,

                  fillColor: Colors.white,

                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),

                    borderSide: BorderSide.none,
                  ),
                ),

                items: districts.map((district) {
                  return DropdownMenuItem(
                    value: district,

                    child: Text(district),
                  );
                }).toList(),

                onChanged: (value) {
                  setState(() {
                    selectedDistrict = value;
                  });
                },
              ),

              const SizedBox(height: 16),

              // DATE
              GestureDetector(
                onTap: _pickDate,

                child: AbsorbPointer(
                  child: _field(dateController, "Date", Icons.calendar_today),
                ),
              ),

              const SizedBox(height: 16),

              // START TIME
              DropdownButtonFormField<String>(
                initialValue: selectedStartTime,

                decoration: InputDecoration(
                  hintText: "Start Time",

                  prefixIcon: const Icon(Icons.access_time),

                  filled: true,

                  fillColor: Colors.white,

                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),

                    borderSide: BorderSide.none,
                  ),
                ),

                items: timeSlots.map((time) {
                  return DropdownMenuItem(value: time, child: Text(time));
                }).toList(),

                onChanged: (value) {
                  setState(() {
                    selectedStartTime = value;
                  });
                },
              ),

              const SizedBox(height: 16),

              // END TIME
              DropdownButtonFormField<String>(
                initialValue: selectedEndTime,

                decoration: InputDecoration(
                  hintText: "End Time",

                  prefixIcon: const Icon(Icons.timer_off),

                  filled: true,

                  fillColor: Colors.white,

                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),

                    borderSide: BorderSide.none,
                  ),
                ),

                items: timeSlots.map((time) {
                  return DropdownMenuItem(value: time, child: Text(time));
                }).toList(),

                onChanged: (value) {
                  setState(() {
                    selectedEndTime = value;
                  });
                },
              ),

              const SizedBox(height: 30),

              // BUTTON
              SizedBox(
                width: double.infinity,

                child: ElevatedButton.icon(
                  onPressed: isLoading ? null : _createCamp,

                  icon: isLoading
                      ? const SizedBox(
                          height: 18,
                          width: 18,

                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.add),

                  label: Text(isLoading ? "Creating..." : "Create Camp"),

                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,

                    foregroundColor: Colors.white,

                    padding: const EdgeInsets.symmetric(vertical: 16),

                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(TextEditingController controller, String hint, IconData icon) {
    return TextFormField(
      controller: controller,

      validator: (value) {
        if (value == null || value.trim().isEmpty) {
          return "Required field";
        }

        return null;
      },

      decoration: InputDecoration(
        hintText: hint,

        prefixIcon: Icon(icon),

        filled: true,

        fillColor: Colors.white,

        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),

          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}
