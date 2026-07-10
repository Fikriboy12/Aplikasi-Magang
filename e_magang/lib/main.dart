import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'api_service.dart';
import 'login_page.dart';
import 'dashboard_page.dart';
import 'pembimbing_dashboard_page.dart';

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

class MyApp extends StatelessWidget {
  final Widget homeWidget;
  
  const MyApp({super.key, required this.homeWidget});

  @override
  Widget build(BuildContext context) {
    final primaryColor = const Color(0xFF3CB9E0); // Cyan Blue dari login
    final darkSlate = const Color(0xFF0F172A);

    return MaterialApp(
      title: 'E-Magang Mobile',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryColor,
          primary: primaryColor,
          secondary: darkSlate,
          background: const Color(0xFFF0F9FF),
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
      home: homeWidget,
    );
  }
}
