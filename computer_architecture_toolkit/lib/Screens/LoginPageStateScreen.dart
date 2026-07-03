import 'package:flutter/material.dart';
import '../Services/ApiService.dart';
import '../models/User.dart';
import 'Dashboard.dart';
import 'SignupPageStateScreen.dart';       // Ensure this path is correct

class LoginPage extends StatefulWidget {
  // Update to take a User object instead of dynamic
  final Function(User)? onLogin;

  const LoginPage({super.key, this.onLogin});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final ApiService _apiService = ApiService();

  bool _showPassword = false;
  bool _loading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty || password.isEmpty) {
      _showErrorDialog("Error", "Please enter email and password");
      return;
    }

    setState(() => _loading = true);

    try {
      // 1. Get response from API
      final responseData = await _apiService.loginUser(email, password);

      // 2. Convert to User model (which contains the role)
      final User loggedInUser = User.fromLoginResponse(responseData);

      print("LOGIN SUCCESS. User Role: ${loggedInUser.role}");

      if (!mounted) return;

      // 3. Navigate to your EXISTING DashboardScreen with the role
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => DashboardScreen(
            role: loggedInUser.role, // Passing the role here!
            onNavigate: (route) => print("Navigating to $route"),
            onSelectArchitecture: (id) => print("Selected Arch: $id"),
          ),
        ),
      );

    } catch (e) {
      String errorText = e.toString().replaceAll("Exception: ", "");
      _showErrorDialog("Login Failed", errorText);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showErrorDialog(String title, String message) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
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
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Logo
                  Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: const Color(0xFF263F99),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF263F99).withOpacity(0.3),
                          offset: const Offset(0, 8),
                          blurRadius: 12,
                        ),
                      ],
                    ),
                    child: const Icon(Icons.memory, color: Colors.white, size: 35),
                  ),
                  const SizedBox(height: 20),

                  const Text(
                    "Computer Architecture Toolkit",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF062B78),
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    "Learn computer architecture concepts interactively",
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12, color: Color(0xFF294475)),
                  ),
                  const SizedBox(height: 35),

                  // Login Form Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          offset: const Offset(0, 4),
                          blurRadius: 20,
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "Welcome Back",
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF061F4F),
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          "Sign in to continue your journey",
                          style: TextStyle(fontSize: 13, color: Color(0xFF42618F)),
                        ),
                        const SizedBox(height: 24),

                        // Email Field
                        const Text("Email Address", style: _labelStyle),
                        const SizedBox(height: 8),
                        _buildInput(
                          controller: _emailController,
                          hint: "you@example.com",
                          icon: Icons.mail_outline,
                          keyboardType: TextInputType.emailAddress,
                        ),

                        // Password Field
                        const Text("Password", style: _labelStyle),
                        const SizedBox(height: 8),
                        _buildInput(
                          controller: _passwordController,
                          hint: "Enter your password",
                          icon: Icons.lock_outline,
                          isPassword: true,
                          obscureText: !_showPassword,
                          togglePassword: () {
                            setState(() => _showPassword = !_showPassword);
                          },
                        ),
                        const SizedBox(height: 12),

                        // Login Button
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: ElevatedButton(
                            onPressed: _loading ? null : _handleLogin,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF263F99),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              elevation: 2,
                            ),
                            child: _loading
                                ? const SizedBox(
                              height: 24,
                              width: 24,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2.5,
                              ),
                            )
                                : const Text(
                              "Login",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Signup Link
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text(
                              "Don't have an account? ",
                              style: TextStyle(fontSize: 13, color: Color(0xFF061F4F)),
                            ),
                            GestureDetector(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (context) => const SignupPage()),
                                );
                              },
                              child: const Text(
                                "Sign Up",
                                style: TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFF062B78),
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 30),
                  const Text(
                    "Educational Tool for CS Students",
                    style: TextStyle(fontSize: 10, color: Color(0xFF294475)),
                  ),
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
    bool isPassword = false,
    bool obscureText = false,
    VoidCallback? togglePassword,
    TextInputType? keyboardType,
  }) {
    return Container(
      height: 50,
      margin: const EdgeInsets.only(bottom: 20),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFD),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFD1D9E6)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: const Color(0xFF8AA0C2)),
          const SizedBox(width: 12),
          Expanded(
            child: TextField(
              controller: controller,
              obscureText: obscureText,
              keyboardType: keyboardType,
              style: const TextStyle(fontSize: 14, color: Color(0xFF061F4F)),
              decoration: InputDecoration(
                hintText: hint,
                hintStyle: const TextStyle(color: Color(0xFF8AA0C2)),
                border: InputBorder.none,
              ),
            ),
          ),
          if (isPassword)
            IconButton(
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              onPressed: togglePassword,
              icon: Icon(
                obscureText ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                size: 20,
                color: const Color(0xFF8AA0C2),
              ),
            ),
        ],
      ),
    );
  }
}

const _labelStyle = TextStyle(
  fontSize: 13,
  color: Color(0xFF061F4F),
  fontWeight: FontWeight.w600,
);