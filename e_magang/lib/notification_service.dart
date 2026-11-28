import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotificationModel {
  final String id;
  final String title;
  final String message;
  final DateTime timestamp;
  bool isRead;

  NotificationModel({
    required this.id,
    required this.title,
    required this.message,
    required this.timestamp,
    this.isRead = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'message': message,
        'timestamp': timestamp.toIso8601String(),
        'isRead': isRead,
      };

  factory NotificationModel.fromJson(Map<String, dynamic> json) => NotificationModel(
        id: json['id'],
        title: json['title'],
        message: json['message'],
        timestamp: DateTime.parse(json['timestamp']),
        isRead: json['isRead'] ?? false,
      );
}

class NotificationService {
  static const String _storageKey = 'local_notifications';
  static const String _dailyReminderKey = 'last_daily_report_reminder_date';

  // Pengingat Harian Laporan Siswa (muncul 1x per hari jika belum isi laporan hari ini)
  static Future<bool> checkAndTriggerDailyReportReminder(
    BuildContext context, {
    required bool hasSubmittedToday,
    required bool isInternshipActive,
  }) async {
    if (!isInternshipActive || hasSubmittedToday) return false;

    final now = DateTime.now();
    final todayStr =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    final prefs = await SharedPreferences.getInstance();
    final lastShownDate = prefs.getString(_dailyReminderKey);
    if (lastShownDate == todayStr) return false;

    await prefs.setString(_dailyReminderKey, todayStr);

    if (!context.mounted) return true;
    showInAppNotification(
      context,
      title: 'Pengingat Laporan Harian',
      message:
          'Anda belum mengisi laporan kegiatan hari ini. Yuk dokumentasikan kegiatan magang Anda sebelum pulang.',
      icon: Icons.edit_note_rounded,
      color: const Color(0xFF0284C7),
    );
    return true;
  }

  // 1. Tambah Notifikasi Baru (Disimpan lokal)
  static Future<void> addNotification(String title, String message) async {
    final prefs = await SharedPreferences.getInstance();
    final listString = prefs.getString(_storageKey);
    List<NotificationModel> notifications = [];

    if (listString != null) {
      final List<dynamic> decoded = json.decode(listString);
      notifications = decoded.map((item) => NotificationModel.fromJson(item)).toList();
    }

    final newNotif = NotificationModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: title,
      message: message,
      timestamp: DateTime.now(),
    );

    notifications.insert(0, newNotif); // Masukkan paling atas

    // Batasi maks 30 notifikasi agar tidak penuh
    if (notifications.length > 30) {
      notifications = notifications.sublist(0, 30);
    }

    await prefs.setString(_storageKey, json.encode(notifications.map((n) => n.toJson()).toList()));
  }

  // 2. Ambil Semua Notifikasi
  static Future<List<NotificationModel>> getNotifications() async {
    final prefs = await SharedPreferences.getInstance();
    final listString = prefs.getString(_storageKey);
    if (listString == null) return [];

    final List<dynamic> decoded = json.decode(listString);
    return decoded.map((item) => NotificationModel.fromJson(item)).toList();
  }

  // 3. Menandai Semua Telah Dibaca
  static Future<void> markAllAsRead() async {
    final prefs = await SharedPreferences.getInstance();
    final listString = prefs.getString(_storageKey);
    if (listString == null) return;

    final List<dynamic> decoded = json.decode(listString);
    final notifications = decoded.map((item) => NotificationModel.fromJson(item)).toList();

    for (var n in notifications) {
      n.isRead = true;
    }

    await prefs.setString(_storageKey, json.encode(notifications.map((n) => n.toJson()).toList()));
  }

  // 4. Hitung Jumlah Notifikasi Belum Dibaca
  static Future<int> getUnreadCount() async {
    final list = await getNotifications();
    return list.where((n) => !n.isRead).length;
  }

  // 5. Hapus Semua Notifikasi
  static Future<void> clearAll() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_storageKey);
  }

  // 6. Tampilkan Banner Notifikasi Melayang (In-App Slide Down)
  static void showInAppNotification(
    BuildContext context, {
    required String title,
    required String message,
    IconData icon = Icons.notifications_active_rounded,
    Color color = const Color(0xFF0284C7),
  }) {
    // Tambah ke storage dulu agar tercatat di list
    addNotification(title, message);

    final overlay = Overlay.maybeOf(context);
    if (overlay == null) return;
    late OverlayEntry overlayEntry;

    overlayEntry = OverlayEntry(
      builder: (context) => _NotificationBannerWidget(
        title: title,
        message: message,
        icon: icon,
        color: color,
        onDismiss: () {
          overlayEntry.remove();
        },
      ),
    );

    overlay.insert(overlayEntry);
  }
}

// Widget Banner Notifikasi Melayang (Slide Down Animation)
class _NotificationBannerWidget extends StatefulWidget {
  final String title;
  final String message;
  final IconData icon;
  final Color color;
  final VoidCallback onDismiss;

  const _NotificationBannerWidget({
    required this.title,
    required this.message,
    required this.icon,
    required this.color,
    required this.onDismiss,
  });

  @override
  State<_NotificationBannerWidget> createState() => _NotificationBannerWidgetState();
}

class _NotificationBannerWidgetState extends State<_NotificationBannerWidget> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _offsetAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 350),
      vsync: this,
    );

    _offsetAnimation = Tween<Offset>(
      begin: const Offset(0.0, -1.5),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutBack,
    ));

    _controller.forward();

    // Auto dismiss setelah 3.5 detik
    Future.delayed(const Duration(milliseconds: 3500), () {
      if (mounted) {
        _dismiss();
      }
    });
  }

  void _dismiss() {
    _controller.reverse().then((_) {
      widget.onDismiss();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double topPadding = MediaQuery.of(context).padding.top + 12;

    return SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: SlideTransition(
          position: _offsetAnimation,
          child: Material(
            color: Colors.transparent,
            child: Container(
              margin: EdgeInsets.only(top: topPadding, left: 16, right: 16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: widget.color.withOpacity(0.2)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.12),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  )
                ],
              ),
              child: Row(
                children: [
                  // Icon
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: widget.color.withOpacity(0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(widget.icon, color: widget.color, size: 24),
                  ),
                  const SizedBox(width: 14),

                  // Texts
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.title,
                          style: GoogleFonts.plusJakartaSans(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: const Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          widget.message,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            color: const Color(0xFF475569),
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Close button
                  IconButton(
                    icon: const Icon(Icons.close_rounded, color: Color(0xFF94A3B8), size: 20),
                    onPressed: _dismiss,
                  )
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
