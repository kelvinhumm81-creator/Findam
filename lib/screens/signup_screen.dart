import 'package:findamn/screens/signin_screen.dart';
import 'package:findamn/services/auth_service.dart';
import 'package:flutter/material.dart';

class CreateAccountPage extends StatefulWidget {
  const CreateAccountPage({super.key});

  @override
  State<CreateAccountPage> createState() => _CreateAccountPageState();
}

class _CreateAccountPageState extends State<CreateAccountPage> {
  bool hidePassword = true;
  bool hideConfirmPassword = true;
  bool googleSignedIn = false;

  final Color primaryColor = const Color.fromARGB(255, 0, 120, 215);
  final Color fieldColor = const Color(0xFFF1F3F6);

  final TextEditingController displayNameController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final TextEditingController confirmPasswordController =
      TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    displayNameController.dispose();
    phoneController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmPasswordController.dispose();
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

  Widget buildInput({
    required IconData icon,
    required String hint,
    TextEditingController? controller,
    bool isPassword = false,
    bool obscure = false,
    bool readOnly = false,
    VoidCallback? toggle,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: fieldColor,
        borderRadius: BorderRadius.circular(14),
      ),
      child: TextField(
        controller: controller,
        obscureText: obscure,
        readOnly: readOnly,
        decoration: InputDecoration(
          border: InputBorder.none,
          prefixIcon: Icon(icon),
          hintText: hint,
          suffixIcon: isPassword
              ? IconButton(
                  icon: Icon(obscure ? Icons.visibility_off : Icons.visibility),
                  onPressed: toggle,
                )
              : null,
        ),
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
          "Create account",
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
                  /// Top bar
                  const SizedBox(height: 10),

                  /// Info banner
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade200,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.person_add),
                          ),

                          const SizedBox(width: 14),

                          const Expanded(
                            child: Text(
                              "Create your account to get started.",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  /// Google button
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: GestureDetector(
                      onTap: _isLoading
                          ? null
                          : () async {
                              setState(() => _isLoading = true);
                              try {
                                final success = await AuthService.signInWithGoogle();
                                if (success == true) {
                                  // OAuth flow initiated successfully
                                  // User data will be available after redirect and auth state change
                                  googleSignedIn = true;
                                  // Note: User data will be populated after OAuth completion
                                }
                                if (mounted) setState(() {});
                              } catch (e) {
                                _showError(e.toString());
                              } finally {
                                if (mounted) setState(() => _isLoading = false);
                              }
                            },
                      child: Container(
                        height: 60,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Image.network(
                              "https://cdn-icons-png.flaticon.com/512/281/281764.png",
                              height: 24,
                            ),
                            const SizedBox(width: 10),
                            Text(
                              googleSignedIn
                                  ? "Google account connected"
                                  : "Create with Google",
                              style: const TextStyle(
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

                  if (googleSignedIn)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Text(
                        'Google signed in as ${displayNameController.text.isNotEmpty ? displayNameController.text : emailController.text}',
                        style: const TextStyle(
                          fontSize: 14,
                          color: Colors.blueGrey,
                        ),
                      ),
                    ),

                  const SizedBox(height: 8),

                  /// OR divider
                  Row(
                    children: const [
                      Expanded(child: Divider(indent: 20, endIndent: 10)),
                      Text("OR"),
                      Expanded(child: Divider(indent: 10, endIndent: 20)),
                    ],
                  ),

                  const SizedBox(height: 20),

                  /// Form card
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Container(
                      padding: const EdgeInsets.all(18),

                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.grey.shade200),
                      ),

                      child: Column(
                        children: [
                          buildInput(
                            icon: Icons.badge_outlined,
                            hint: "Display name",
                            controller: displayNameController,
                          ),

                          buildInput(
                            icon: Icons.phone_outlined,
                            hint: "Phone number",
                            controller: phoneController,
                          ),

                          buildInput(
                            icon: Icons.mail_outline,
                            hint: "Email",
                            controller: emailController,
                            readOnly: googleSignedIn,
                          ),

                          if (!googleSignedIn)
                            buildInput(
                              icon: Icons.lock_outline,
                              hint: "Password",
                              controller: passwordController,
                              isPassword: true,
                              obscure: hidePassword,
                              toggle: () {
                                setState(() {
                                  hidePassword = !hidePassword;
                                });
                              },
                            ),

                          if (!googleSignedIn)
                            buildInput(
                              icon: Icons.lock_reset_outlined,
                              hint: "Confirm password",
                              controller: confirmPasswordController,
                              isPassword: true,
                              obscure: hideConfirmPassword,
                              toggle: () {
                                setState(() {
                                  hideConfirmPassword = !hideConfirmPassword;
                                });
                              },
                            ),

                          const SizedBox(height: 10),

                          /// Create account button
                          SizedBox(
                            width: double.infinity,
                            height: 55,
                            child: ElevatedButton.icon(
                              icon: const Icon(
                                Icons.check_circle_outline,
                                color: Colors.white,
                              ),
                              label: const Text(
                                "Create account",
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.white,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: primaryColor,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                              ),
                              onPressed: _isLoading
                                  ? null
                                  : () async {
                                      final currentContext = context;
                                      final displayName = displayNameController
                                          .text
                                          .trim();
                                      final phone = phoneController.text.trim();
                                      final email = emailController.text.trim();

                                      if (displayName.isEmpty) {
                                        _showError('Display name is required.');
                                        return;
                                      }

                                      if (displayName.length < 2) {
                                        _showError(
                                          'Display name must be at least 2 characters.',
                                        );
                                        return;
                                      }

                                      if (phone.isEmpty) {
                                        _showError('Phone number is required.');
                                        return;
                                      }

                                      if (phone.length < 7 ||
                                          !RegExp(
                                            r'^\+?\d{7,15}$',
                                          ).hasMatch(phone)) {
                                        _showError(
                                          'Please enter a valid phone number (7-15 digits, optionally starting with +).',
                                        );
                                        return;
                                      }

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

                                      if (!googleSignedIn) {
                                        final password = passwordController.text
                                            .trim();
                                        final confirmPassword =
                                            confirmPasswordController.text
                                                .trim();

                                        if (password.isEmpty) {
                                          _showError('Password is required.');
                                          return;
                                        }

                                        if (confirmPassword.isEmpty) {
                                          _showError(
                                            'Confirm password is required.',
                                          );
                                          return;
                                        }

                                        if (password.length < 6) {
                                          _showError(
                                            'Password must be at least 6 characters long.',
                                          );
                                          return;
                                        }

                                        if (password != confirmPassword) {
                                          _showError('Passwords do not match.');
                                          return;
                                        }

                                        setState(() => _isLoading = true);
                                        try {
                                          await AuthService.signUpWithEmail(
                                            displayName: displayName,
                                            phone: phone,
                                            email: email,
                                            password: password,
                                          );
                                          if (!mounted) return;
                                          setState(() => _isLoading = false);
                                          // Show success message with auto-dismiss
                                          if (mounted) {
                                            showDialog(
                                              context: currentContext,
                                              barrierDismissible: false,
                                              builder: (dialogContext) => AlertDialog(
                                                title: const Text('Success'),
                                                content: const Text(
                                                  'Account created successfully! Please check your email to verify your account.',
                                                ),
                                                actions: [
                                                  TextButton(
                                                    onPressed: () {
                                                      Navigator.of(
                                                        dialogContext,
                                                      ).pop();
                                                      Navigator.pushReplacementNamed(
                                                        currentContext,
                                                        '/landing',
                                                      );
                                                    },
                                                    child: const Text('OK'),
                                                  ),
                                                ],
                                              ),
                                            );
                                          }
                                        } catch (e) {
                                          setState(() => _isLoading = false);
                                          _showError(e.toString());
                                        }
                                      } else {
                                        if (displayName.isEmpty) {
                                          _showError(
                                            'Display name is required.',
                                          );
                                          return;
                                        }

                                        if (displayName.length < 2) {
                                          _showError(
                                            'Display name must be at least 2 characters.',
                                          );
                                          return;
                                        }

                                        if (phone.isEmpty) {
                                          _showError(
                                            'Phone number is required.',
                                          );
                                          return;
                                        }

                                        if (phone.length < 7 ||
                                            !RegExp(
                                              r'^\+?\d{7,15}$',
                                            ).hasMatch(phone)) {
                                          _showError(
                                            'Please enter a valid phone number (7-15 digits, optionally starting with +).',
                                          );
                                          return;
                                        }

                                        setState(() => _isLoading = true);
                                        try {
                                          await AuthService.updateUserProfile(
                                            displayName: displayName,
                                            phone: phone,
                                          );
                                          if (!mounted) return;
                                          setState(() => _isLoading = false);
                                          // Show success message with auto-dismiss
                                          if (mounted) {
                                            showDialog(
                                              context: currentContext,
                                              barrierDismissible: false,
                                              builder: (dialogContext) => AlertDialog(
                                                title: const Text('Success'),
                                                content: const Text(
                                                  'Account created successfully!',
                                                ),
                                                actions: [
                                                  TextButton(
                                                    onPressed: () {
                                                      Navigator.of(
                                                        dialogContext,
                                                      ).pop();
                                                      Navigator.pushReplacementNamed(
                                                        currentContext,
                                                        '/landing',
                                                      );
                                                    },
                                                    child: const Text('OK'),
                                                  ),
                                                ],
                                              ),
                                            );
                                          }
                                        } catch (e) {
                                          setState(() => _isLoading = false);
                                          _showError(e.toString());
                                        }
                                      }
                                    }
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 20),

                  /// Bottom card
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            "Already have an account?",
                            style: TextStyle(fontSize: 15),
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
                                  builder: (context) => SignInPage(),
                                ),
                              );
                            },
                            child: const Text(
                              "Sign in",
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
