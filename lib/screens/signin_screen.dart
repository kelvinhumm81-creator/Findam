import 'package:findamn/screens/signup_screen.dart';
import 'package:findamn/screens/forgot_password_screen.dart';
import 'package:findamn/services/auth_service.dart';
import 'package:flutter/material.dart';

class SignInPage extends StatefulWidget {
  const SignInPage({super.key});

  @override
  State<SignInPage> createState() => _SignInPageState();
}

class _SignInPageState extends State<SignInPage> {
  bool hidePassword = true;
  final Color primaryColor = Color.fromARGB(255, 0, 120, 215);
  final Color fieldColor = const Color(0xFFF1F3F6);

  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();

  bool _isLoading = false;

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  void _showError(String message) {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Authentication Error'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Color.fromARGB(255, 0, 120, 215),
        iconTheme: IconThemeData(color: Colors.white),
        title: Text(
          "Sign in",
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
      ),

      body: Stack(
        children: [
          SafeArea(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 10),

                  /// Heading
                  Center(
                    child: Column(
                      children: [
                        const Text(
                          "Sign in to your account",
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.2,
                          ),
                        ),

                        const SizedBox(height: 8),

                        Text(
                          "Access your profile securely and continue where you left off.",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 15,
                            color: Colors.grey.shade700,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 28),

                  /// Card container
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Container(
                      padding: const EdgeInsets.all(22),

                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 18,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),

                      child: Column(
                        children: [
                          /// Email field
                          Container(
                            decoration: BoxDecoration(
                              color: fieldColor,
                              borderRadius: BorderRadius.circular(14),
                            ),

                            child: TextField(
                              controller: emailController,
                              keyboardType: TextInputType.emailAddress,
                              decoration: const InputDecoration(
                                border: InputBorder.none,
                                prefixIcon: Icon(Icons.mail_outline),
                                hintText: "Email",
                              ),
                            ),
                          ),

                          const SizedBox(height: 14),

                          /// Password field
                          Container(
                            decoration: BoxDecoration(
                              color: fieldColor,
                              borderRadius: BorderRadius.circular(14),
                            ),

                            child: TextField(
                              controller: passwordController,
                              obscureText: hidePassword,

                              decoration: InputDecoration(
                                border: InputBorder.none,
                                prefixIcon: const Icon(Icons.lock_outline),
                                hintText: "Password",

                                suffixIcon: IconButton(
                                  icon: Icon(
                                    hidePassword
                                        ? Icons.visibility_off
                                        : Icons.visibility,
                                  ),

                                  onPressed: () {
                                    setState(() {
                                      hidePassword = !hidePassword;
                                    });
                                  },
                                ),
                              ),
                            ),
                          ),

                          const SizedBox(height: 12),

                          /// Forgot Password Link
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              style: TextButton.styleFrom(
                                foregroundColor: primaryColor,
                                textStyle: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                  fontFamily: 'Inter',
                                ),
                              ),
                              icon: const Icon(Icons.arrow_forward_ios, size: 14),
                              label: const Text('Forgot Password'),
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => const ForgotPasswordPage(),
                                  ),
                                );
                              },
                            ),
                          ),

                          const SizedBox(height: 8),

                          /// Sign in button
                          SizedBox(
                            width: double.infinity,
                            height: 50,

                            child: ElevatedButton.icon(
                              icon: const Icon(
                                Icons.login,
                                color: Colors.white,
                              ),

                              label: const Text(
                                "Sign in",
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.white,
                                ),
                              ),

                              style: ElevatedButton.styleFrom(
                                backgroundColor: primaryColor,

                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),

                              onPressed: _isLoading
                                  ? null
                                  : () async {
                                      final email = emailController.text.trim();
                                      final password = passwordController.text
                                          .trim();
                                      final currentContext = context;

                                      if (email.isEmpty) {
                                        _showError('Email is required.');
                                        return;
                                      }

                                      const emailPattern =
                                          r"^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$";
                                      if (!RegExp(
                                        emailPattern,
                                      ).hasMatch(email)) {
                                        _showError(
                                          'Please enter a valid email address.',
                                        );
                                        return;
                                      }

                                      if (password.isEmpty) {
                                        _showError('Password is required.');
                                        return;
                                      }

                                      if (password.length < 6) {
                                        _showError(
                                          'Password must be at least 6 characters long.',
                                        );
                                        return;
                                      }

                                      setState(() => _isLoading = true);
                                      try {
                                        await AuthService.signInWithEmail(
                                          email: email,
                                          password: password,
                                        );
                                        if (!mounted) return;
                                        setState(() => _isLoading = false);
                                        // Show success message briefly
                                        ScaffoldMessenger.of(
                                          currentContext,
                                        ).showSnackBar(
                                          const SnackBar(
                                            content: Text(
                                              'Signed in successfully!',
                                            ),
                                            duration: Duration(seconds: 2),
                                          ),
                                        );
                                        // Navigate after a short delay to show the message
                                        Future.delayed(
                                          const Duration(seconds: 1),
                                          () {
                                            if (mounted) {
                                              Navigator.pushReplacementNamed(
                                                currentContext,
                                                '/landing',
                                              );
                                            }
                                          },
                                        );
                                      } catch (e) {
                                        if (mounted) {
                                          _showError(e.toString());
                                          setState(() => _isLoading = false);
                                        }
                                      }
                                    },
                            ),
                          ),

                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 25),

                  /// OR divider
                  Row(
                    children: const [
                      Expanded(child: Divider(indent: 20, endIndent: 10)),

                      Text("OR"),

                      Expanded(child: Divider(indent: 10, endIndent: 20)),
                    ],
                  ),

                  const SizedBox(height: 20),

                  /// Google button
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: GestureDetector(
                      onTap: _isLoading
                          ? null
                          : () async {
                              final currentContext = context;
                              setState(() => _isLoading = true);
                              try {
                                await AuthService.signInWithGoogle();
                                if (!mounted) return;
                                setState(() => _isLoading = false);
                                // Show success message briefly
                                ScaffoldMessenger.of(currentContext).showSnackBar(
                                  const SnackBar(
                                    content: Text('Signed in successfully!'),
                                    duration: Duration(seconds: 2),
                                  ),
                                );
                                // Navigate after a short delay to show the message
                                Future.delayed(const Duration(seconds: 1), () {
                                  if (mounted) {
                                    Navigator.pushReplacementNamed(
                                      currentContext,
                                      '/landing',
                                    );
                                  }
                                });
                              } catch (e) {
                                if (mounted) {
                                  _showError(e.toString());
                                  setState(() => _isLoading = false);
                                }
                              }
                            },
                      child: Container(
                        height: 55,

                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.grey.shade300),
                        ),

                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Image.network(
                              "https://cdn-icons-png.flaticon.com/512/281/281764.png",
                              height: 22,
                            ),

                            const SizedBox(width: 10),

                            const Text(
                              "Continue with Google",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  /// Create account section
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),

                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),

                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey.shade300),
                      ),

                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,

                        children: [
                          Text(
                            "New here?",
                            style: TextStyle(
                              fontSize: 15,
                              color: Colors.grey[700],
                            ),
                          ),

                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: primaryColor,

                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),

                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => CreateAccountPage(),
                                ),
                              );
                            },

                            child: const Text(
                              "Create account",
                              style: TextStyle(color: Colors.white),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 30),
                ],
              ),
            ),
          ),
          if (_isLoading)
            Positioned.fill(
              child: Container(
                color: Colors.black.withValues(alpha: 0.35),
                child: const Center(child: CircularProgressIndicator()),
              ),
            ),
        ],
      ),
    );
  }
}
