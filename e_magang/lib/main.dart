import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:app_links/app_links.dart';
import 'api_service.dart';
import 'login_page.dart';
import 'dashboard_page.dart';
import 'pembimbing_dashboard_page.dart';
import 'notification_service.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Inisialisasi format tanggal bahasa Indonesia
  await initializeDateFormatting('id_ID', null);
  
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

        if (navigatorKey.currentState != null) {
          navigatorKey.currentState!.pushAndRemoveUntil(
            MaterialPageRoute(builder: (context) => targetPage),
            (route) => false,
          );

          // Tampilkan notifikasi in-app sukses login dari web
          final currentContext = navigatorKey.currentContext;
          if (currentContext != null) {
            NotificationService.showInAppNotification(
              currentContext,
              title: 'Login Berhasil! 📱✨',
              message: 'Selamat datang, ${user['name']}! Terhubung dari portal web.',
              color: const Color(0xFF10B981),
              icon: Icons.check_circle_rounded,
            );
          }
        }
      }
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
        textTheme: GoogleFonts.plusJakartaSansTextTheme(
          Theme.of(context).textTheme,
        ),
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
