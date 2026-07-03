import 'package:flutter/material.dart';
import '../Services/ApiService.dart';

class SignupPage extends StatefulWidget {
  const SignupPage({super.key});

  @override
  State<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends State<SignupPage> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();
  final ApiService _apiService = ApiService();

  bool _showPassword = false;
  bool _showConfirmPassword = false;
  bool _loading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleSignup() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final confirmPassword = _confirmPasswordController.text.trim();

    // Validation logic from React Native code
    if (email.isEmpty || password.isEmpty || confirmPassword.isEmpty) {
      _showMessageDialog("Error", "Please fill all fields");
      return;
    }

    if (password != confirmPassword) {
      _showMessageDialog("Error", "Passwords do not match");
      return;
    }

    setState(() => _loading = true);

    try {
      // Calling the ApiService register logic
      await _apiService.registerUser(email, password);

      if (!mounted) return;

      _showMessageDialog(
        "Success",
        "Account created successfully",
        onPressed: () => Navigator.pop(context), // Navigates back to Login
      );
    } catch (e) {
      String errorMsg = e.toString().replaceAll("Exception: ", "");
      _showMessageDialog("Signup Failed", errorMsg);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showMessageDialog(String title, String message, {VoidCallback? onPressed}) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: onPressed ?? () => Navigator.pop(ctx),
            child: const Text("OK", style: TextStyle(color: Color(0xFF263F99))),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F6FA),
      body: GestureDetector(
        onTap: () => FocusScope.of(context).unfocus(),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 30),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Logo Box
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: const Color(0xFF263F99),
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF263F99).withOpacity(0.25),
                          offset: const Offset(0, 6),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                    child: const Icon(Icons.memory, color: Colors.white, size: 30),
                  ),
                  const SizedBox(height: 16),

                  // App Titles
                  const Text(
                    "Computer Architecture Tool Kit",
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: Color(0xFF062B78)),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    "Learn computer architecture concepts interactively",
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11, color: Color(0xFF294475), letterSpacing: 0.2),
                  ),
                  const SizedBox(height: 24),

                  // Signup Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(18, 22, 18, 21),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.15),
                          offset: const Offset(0, 5),
                          blurRadius: 8,
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text("Create Account", style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: Color(0xFF061F4F))),
                        const SizedBox(height: 6),
                        const Text("Join us and start learning today", style: TextStyle(fontSize: 11, color: Color(0xFF42618F))),
                        const SizedBox(height: 22),

                        // Inputs
                        const Text("Email Address", style: labelStyle),
                        _buildInput(
                          controller: _emailController,
                          hint: "you@example.com",
                          icon: Icons.mail_outline,
                          keyboardType: TextInputType.emailAddress,
                        ),

                        const Text("Password", style: labelStyle),
                        _buildInput(
                          controller: _passwordController,
                          hint: "Create a strong password",
                          icon: Icons.lock_outline,
                          obscureText: !_showPassword,
                          isPassword: true,
                          onToggle: () => setState(() => _showPassword = !_showPassword),
                        ),

                        const Text("Confirm Password", style: labelStyle),
                        _buildInput(
                          controller: _confirmPasswordController,
                          hint: "Re-enter your password",
                          icon: Icons.check_circle_outline,
                          obscureText: !_showConfirmPassword,
                          isPassword: true,
                          onToggle: () => setState(() => _showConfirmPassword = !_showConfirmPassword),
                        ),

                        // Signup Button
                        SizedBox(
                          width: double.infinity,
                          height: 39,
                          child: ElevatedButton(
                            onPressed: _loading ? null : _handleSignup,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF263F99),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                              elevation: 0,
                            ),
                            child: _loading
                                ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                : const Text("Sign Up", style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700)),
                          ),
                        ),

                        const SizedBox(height: 24),

                        // Login Link
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text("Already have an account? ", style: TextStyle(fontSize: 12, color: Color(0xFF061F4F))),
                            GestureDetector(
                              onTap: () => Navigator.pop(context),
                              child: const Text("Login", style: TextStyle(fontSize: 12, color: Color(0xFF062B78), fontWeight: FontWeight.w800)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 22),
                  const Text("Educational Tool for Computer Architecture Students", style: TextStyle(fontSize: 9, color: Color(0xFF294475))),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInput({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    bool obscureText = false,
    bool isPassword = false,
    VoidCallback? onToggle,
    TextInputType? keyboardType,
  }) {
    return Container(
      height: 41,
      margin: const EdgeInsets.only(top: 8, bottom: 16),
      padding: const EdgeInsets.symmetric(horizontal: 11),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: const Color(0xFFB9C7DC)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: const Color(0xFF8AA0C2)),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              obscureText: obscureText,
              keyboardType: keyboardType,
              style: const TextStyle(fontSize: 13, color: Color(0xFF061F4F)),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: const TextStyle(color: Color(0xFF8AA0C2)),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          if (isPassword)
            GestureDetector(
              onTap: onToggle,
              child: Icon(
                obscureText ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                size: 20,
                color: const Color(0xFF8AA0C2),
              ),
            ),
        ],
      ),
    );
  }
}

const labelStyle = TextStyle(
  fontSize: 12,
  color: Color(0xFF061F4F),
  fontWeight: FontWeight.w500,
);