import 'package:findamn/pages/landing.dart';
import 'package:findamn/screens/onboarding_screen.dart';
import 'package:findamn/screens/signin_screen.dart';
import 'package:findamn/screens/signup_screen.dart';
import 'package:findamn/screens/welcome_screen.dart';
import 'package:findamn/screens/reset_password_screen.dart';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:app_links/app_links.dart';


void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  

  await Supabase.initialize(
    url: 'https://noqeyjklfojcpxazhpkm.supabase.co',
    anonKey: 'sb_publishable_KTv1zlcUGGyHokFwIMxsIg_7hc9iofS',
    authOptions: const FlutterAuthClientOptions(
      autoRefreshToken: true,
      detectSessionInUri: true,
    ),
  );

  runApp(const FindamApp());
}

class FindamApp extends StatefulWidget {
  const FindamApp({super.key});

  @override
  State<FindamApp> createState() => _FindamAppState();
}

class _FindamAppState extends State<FindamApp> {
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  AppLinks _appLinks = AppLinks();

  @override
  void initState() {
    super.initState();
    _handleIncomingLinks();
    _handleInitialUri();
  }

  // Handle deep links when app is already running
  void _handleIncomingLinks() {
    _appLinks.uriLinkStream.listen(
      (Uri? uri) {
        if (uri != null) {
          _handleDeepLink(uri);
        }
      },
      onError: (Object err) {
        // Handle error
      },
    );
  }

  // Handle deep link when app is launched from a link
  Future<void> _handleInitialUri() async {
    try {
      final uri = await _appLinks.getInitialLink();
      if (uri != null) {
        _handleDeepLink(uri);
      }
    } catch (e) {
      // Handle error
    }
  }

  void _handleDeepLink(Uri uri) {
    if (uri.scheme == 'findamn' && uri.host == 'reset-password') {
      // Navigate to reset password screen
      _navigatorKey.currentState?.push(
        MaterialPageRoute(builder: (context) => const ResetPasswordPage()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigatorKey,
      debugShowCheckedModeBanner: false,
      title: "Findam",

      theme: ThemeData(
        fontFamily: "Inter",
        scaffoldBackgroundColor: const Color(0xFFF5F6F8),
      ),

      initialRoute: '/onboarding',

      routes: {
        '/onboarding': (context) => const OnboardingScreen(),
        '/': (context) => const WelcomeScreen(),
        '/signin': (context) => const SignInPage(),
        '/createAccount': (context) => const CreateAccountPage(),
        '/landing': (context) => const Landing(),
        '/reset-password': (context) => const ResetPasswordPage(),
      },
    );
  }
}
