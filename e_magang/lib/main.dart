import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:app_links/app_links.dart';
import 'api_service.dart';
import 'login_page.dart';
import 'dashboard_page.dart';
import 'pembimbing_dashboard_page.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Tangani error agar tidak muncul layar abu-abu di release mode
  ErrorWidget.builder = (FlutterErrorDetails details) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.refresh_rounded, color: Color(0xFF10B981), size: 48),
                const SizedBox(height: 16),
                const Text(
                  'Memuat Aplikasi...',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  details.exceptionAsString(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  };

  // Inisialisasi format tanggal bahasa Indonesia
  await initializeDateFormatting('id_ID', null);

  // 🚀 Tangkap Deep Link jika aplikasi dibuka dari kondisi mati (Cold Start)
  try {
    final appLinks = AppLinks();
    final initialUri = await appLinks.getInitialLink();
    if (initialUri != null && initialUri.scheme == 'magangapp' && initialUri.host == 'auth-callback') {
      final token = initialUri.queryParameters['token'];
      if (token != null && token.isNotEmpty) {
        final role = initialUri.queryParameters['role'] ?? 'siswa';
        final userMap = {
          'id': int.tryParse(initialUri.queryParameters['user_id'] ?? '') ?? 0,
          'name': initialUri.queryParameters['name'] ?? '',
          'email': initialUri.queryParameters['email'] ?? '',
          'role': role,
        };
        await ApiService.saveAuthData(token, userMap);
      }
    }
  } catch (e) {
    debugPrint('Cold start deep link error: $e');
  }
  
  // Cek status login & role saat startup
  final token = await ApiService.getToken();
  final user = await ApiService.getUser();
  
  Widget homeWidget;
  if (token != null && user != null) {
    if (user['role'] == 'pembimbing') {
      homeWidget = const PembimbingDashboardPage();
    } else {
      homeWidget = const DashboardPage();
    }
  } else {
    homeWidget = const LoginPage();
  }

  runApp(MyApp(homeWidget: homeWidget));
}

class MyApp extends StatefulWidget {
  final Widget homeWidget;
  
  const MyApp({super.key, required this.homeWidget});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late final AppLinks _appLinks;
  StreamSubscription<Uri>? _linkSubscription;

  @override
  void initState() {
    super.initState();
    _initDeepLinks();
  }

  void _initDeepLinks() async {
    _appLinks = AppLinks();

    // 1. Tangkap link saat aplikasi dibuka dari kondisi mati (Cold Start)
    try {
      final initialUri = await _appLinks.getInitialLink();
      if (initialUri != null) {
        _handleDeepLink(initialUri);
      }
    } catch (e) {
      debugPrint('Error getInitialLink: $e');
    }

    // 2. Tangkap link saat aplikasi sedang berjalan di background atau foreground
    _linkSubscription = _appLinks.uriLinkStream.listen(
      (uri) {
        _handleDeepLink(uri);
      },
      onError: (err) {
        debugPrint('Deep link stream error: $err');
      },
    );
  }

  Future<void> _handleDeepLink(Uri uri) async {
    try {
      // Skema URI: magangapp://auth-callback?token=...&user_id=...&name=...&role=...
      if (uri.scheme == 'magangapp' && uri.host == 'auth-callback') {
        final token = uri.queryParameters['token'];
        if (token != null && token.isNotEmpty) {
          final role = uri.queryParameters['role'] ?? 'siswa';
          final user = {
            'id': int.tryParse(uri.queryParameters['user_id'] ?? '') ?? 0,
            'name': uri.queryParameters['name'] ?? '',
            'email': uri.queryParameters['email'] ?? '',
            'role': role,
          };

          // 1. Simpan Sanctum Token & data user ke penyimpanan lokal HP
          await ApiService.saveAuthData(token, user);

          // 2. Arahkan langsung ke Dashboard sesuai role tanpa login ulang
          final targetPage = role == 'pembimbing'
              ? const PembimbingDashboardPage()
              : const DashboardPage();

          // Gunakan post frame callback agar transisi aman setelah context siap
          WidgetsBinding.instance.addPostFrameCallback((_) {
            navigatorKey.currentState?.pushAndRemoveUntil(
              MaterialPageRoute(builder: (context) => targetPage),
              (route) => false,
            );
          });
        }
      }
    } catch (e) {
      debugPrint('DeepLink handling error: $e');
    }
  }

  @override
  void dispose() {
    _linkSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF3CB9E0);
    const darkSlate = Color(0xFF0F172A);

    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'E-Magang Mobile',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryColor,
          primary: primaryColor,
          secondary: darkSlate,
          surface: const Color(0xFFF0F9FF),
        ),
        textTheme: GoogleFonts.plusJakartaSansTextTheme(),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          elevation: 0,
          iconTheme: IconThemeData(color: Color(0xFF3CB9E0)),
        ),
      ),
      home: widget.homeWidget,
    );
  }
}
