import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_application_1/Features/Home/Presentation/Screens/profile.dart';
import 'package:provider/provider.dart';

import 'package:flutter_application_1/Features/Login/Domain/Entity/user_entity.dart';
import 'package:flutter_application_1/Features/Login/Presentation/Provider/auth_provider.dart';

class Newuser extends StatefulWidget {
  const Newuser({super.key});

  @override
  State<Newuser> createState() => _NewuserState();
}

class _NewuserState extends State<Newuser> with SingleTickerProviderStateMixin {
  /// 🔥 CONTROLLERS
  final TextEditingController phoneController = TextEditingController();

  final TextEditingController ageController = TextEditingController();

  final TextEditingController fullNameController = TextEditingController();

  final TextEditingController emailController = TextEditingController();

  final TextEditingController bloodGroupController = TextEditingController();

  final TextEditingController passwordController = TextEditingController();

  final _formKey = GlobalKey<FormState>();

  bool isChecked = false;

  bool obscurePassword = true;

  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();

    phoneController.dispose();
    ageController.dispose();
    fullNameController.dispose();
    emailController.dispose();
    bloodGroupController.dispose();
    passwordController.dispose();

    super.dispose();
  }

  /// 🔥 REGISTER USER
  Future<void> registerUser() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (!isChecked) {
      _showErrorSnackBar("Please accept Terms & Conditions");

      return;
    }

    final age = int.tryParse(ageController.text.trim());

    if (age == null) {
      _showErrorSnackBar("Enter valid age");

      return;
    }

    final provider = context.read<AppAuthProvider>();

    final user = UserEntity(
      name: fullNameController.text.trim(),

      email: emailController.text.trim(),

      password: passwordController.text.trim(),

      age: age,

      bloodGroup: bloodGroupController.text.trim(),

      phone: phoneController.text.trim(),
    );

    try {
      /// 🔥 REGISTER + SAVE USER
      await provider.register(user, passwordController.text.trim());

      /// 🔥 CHECK LOGIN
      if (provider.currentUserId == null) {
        _showErrorSnackBar("Registration failed");

        return;
      }

      if (!mounted) return;

      /// ✅ SUCCESS
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text("Signup Successful!"),

          backgroundColor: Colors.green,

          behavior: SnackBarBehavior.floating,

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );

      /// ✅ GO TO PROFILE PAGE
      Navigator.pushReplacement(
        context,

        MaterialPageRoute(builder: (_) => const Profile()),
      );
    } catch (e) {
      print("ERROR: $e");

      _showErrorSnackBar(e.toString().replaceAll("Exception: ", ""));
    }
  }

  /// 🔥 ERROR SNACKBAR
  void _showErrorSnackBar(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),

        backgroundColor: Colors.red,

        behavior: SnackBarBehavior.floating,

        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  /// 🔥 ANIMATION
  Widget _buildAnimatedItem(Widget child, int index) {
    final start = (index * 0.08).clamp(0.0, 1.0);

    final end = (start + 0.4).clamp(0.0, 1.0);

    return SlideTransition(
      position: Tween<Offset>(begin: const Offset(0, 0.5), end: Offset.zero)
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

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppAuthProvider>();

    return Scaffold(
      extendBodyBehindAppBar: true,

      appBar: AppBar(
        title: const Text(
          "Join & Save Lives",

          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),

        backgroundColor: Colors.transparent,

        elevation: 0,

        iconTheme: const IconThemeData(color: Colors.white),
      ),

      body: Stack(
        children: [
          /// 🔥 BACKGROUND
          Container(
            decoration: const BoxDecoration(
              image: DecorationImage(
                fit: BoxFit.cover,

                image: NetworkImage(
                  "https://images.unsplash.com/photo-1615461066841-6116e61058f4?q=80&w=1000&auto=format&fit=crop",
                ),
              ),
            ),
          ),

          /// 🔥 BLUR
          Positioned.fill(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),

              child: Container(color: Colors.black.withOpacity(0.5)),
            ),
          ),

          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 16,
                ),

                child: Form(
                  key: _formKey,

                  child: Column(
                    children: [
                      /// 🔥 FULL NAME
                      _buildAnimatedItem(
                        _buildTextField(
                          controller: fullNameController,

                          icon: Icons.person,

                          label: "Full Name",

                          validator: (v) =>
                              v != null && v.isNotEmpty ? null : "Enter name",
                        ),

                        0,
                      ),

                      const SizedBox(height: 16),

                      /// 🔥 EMAIL
                      _buildAnimatedItem(
                        _buildTextField(
                          controller: emailController,

                          icon: Icons.email,

                          label: "Email",

                          keyboardType: TextInputType.emailAddress,

                          validator: (v) => v != null && v.contains("@")
                              ? null
                              : "Enter valid email",
                        ),

                        1,
                      ),

                      const SizedBox(height: 16),

                      /// 🔥 AGE + BLOOD GROUP
                      _buildAnimatedItem(
                        Row(
                          children: [
                            Expanded(
                              flex: 2,

                              child: _buildTextField(
                                controller: ageController,

                                icon: Icons.cake,

                                label: "Age",

                                keyboardType: TextInputType.number,

                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],

                                validator: (v) {
                                  final age = int.tryParse(v ?? "");

                                  if (age == null) {
                                    return "Invalid";
                                  }

                                  if (age < 18) {
                                    return "18+";
                                  }

                                  return null;
                                },
                              ),
                            ),

                            const SizedBox(width: 16),

                            Expanded(flex: 3, child: _buildDropdownField()),
                          ],
                        ),

                        2,
                      ),

                      const SizedBox(height: 16),

                      /// 🔥 PHONE
                      _buildAnimatedItem(
                        _buildTextField(
                          controller: phoneController,

                          icon: Icons.phone,

                          label: "Phone",

                          keyboardType: TextInputType.phone,

                          maxLength: 10,

                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],

                          validator: (v) {
                            if (v == null || v.length != 10) {
                              return "Enter valid phone";
                            }

                            return null;
                          },
                        ),

                        3,
                      ),

                      const SizedBox(height: 16),

                      /// 🔥 PASSWORD
                      _buildAnimatedItem(
                        _buildTextField(
                          controller: passwordController,

                          icon: Icons.lock,

                          label: "Password",

                          obscureText: obscurePassword,

                          suffixIcon: IconButton(
                            icon: Icon(
                              obscurePassword
                                  ? Icons.visibility_off
                                  : Icons.visibility,

                              color: Colors.white70,
                            ),

                            onPressed: () {
                              setState(() {
                                obscurePassword = !obscurePassword;
                              });
                            },
                          ),

                          validator: (v) {
                            if (v == null || v.length < 6) {
                              return "Min 6 characters";
                            }

                            return null;
                          },
                        ),

                        4,
                      ),

                      const SizedBox(height: 16),

                      /// 🔥 TERMS
                      Row(
                        children: [
                          Checkbox(
                            value: isChecked,

                            activeColor: Colors.red,

                            onChanged: (v) {
                              setState(() {
                                isChecked = v ?? false;
                              });
                            },
                          ),

                          const Expanded(
                            child: Text(
                              "I agree to Terms & Conditions",

                              style: TextStyle(color: Colors.white),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 25),

                      /// 🔥 SIGNUP BUTTON
                      SizedBox(
                        width: double.infinity,

                        height: 55,

                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red,

                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),

                          onPressed: provider.isLoading ? null : registerUser,

                          child: provider.isLoading
                              ? const CircularProgressIndicator(
                                  color: Colors.white,
                                )
                              : const Text(
                                  "Sign Up",

                                  style: TextStyle(
                                    color: Colors.white,

                                    fontSize: 18,

                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// 🔥 TEXTFIELD
  Widget _buildTextField({
    required TextEditingController controller,

    required IconData icon,

    required String label,

    bool obscureText = false,

    TextInputType? keyboardType,

    Widget? suffixIcon,

    int? maxLength,

    List<TextInputFormatter>? inputFormatters,

    String? Function(String?)? validator,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),

        borderRadius: BorderRadius.circular(16),

        border: Border.all(color: Colors.white.withOpacity(0.3)),
      ),

      child: TextFormField(
        controller: controller,

        obscureText: obscureText,

        keyboardType: keyboardType,

        maxLength: maxLength,

        inputFormatters: inputFormatters,

        style: const TextStyle(color: Colors.white),

        decoration: InputDecoration(
          counterText: "",

          prefixIcon: Icon(icon, color: Colors.white70),

          suffixIcon: suffixIcon,

          labelText: label,

          labelStyle: const TextStyle(color: Colors.white70),

          border: InputBorder.none,

          contentPadding: const EdgeInsets.symmetric(
            horizontal: 20,
            vertical: 18,
          ),
        ),

        validator: validator,
      ),
    );
  }

  /// 🔥 BLOOD GROUP DROPDOWN
  Widget _buildDropdownField() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),

      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),

        borderRadius: BorderRadius.circular(16),

        border: Border.all(color: Colors.white.withOpacity(0.3)),
      ),

      child: DropdownButtonHideUnderline(
        child: DropdownButtonFormField<String>(
          decoration: const InputDecoration(border: InputBorder.none),

          dropdownColor: const Color(0xFF333333),

          hint: const Text(
            "Blood Group",

            style: TextStyle(color: Colors.white70),
          ),

          style: const TextStyle(color: Colors.white),

          items: [
            "A+",
            "A-",
            "B+",
            "B-",
            "O+",
            "O-",
            "AB+",
            "AB-",
          ].map((bg) => DropdownMenuItem(value: bg, child: Text(bg))).toList(),

          onChanged: (value) {
            bloodGroupController.text = value ?? "";
          },

          validator: (value) {
            if (value == null || value.isEmpty) {
              return "Select blood group";
            }

            return null;
          },
        ),
      ),
    );
  }
}
