import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'api_service.dart';
import 'notification_service.dart';

class ScanQrAbsensiPage extends StatefulWidget {
  final String? defaultTipe; // 'masuk' or 'pulang' or null for auto

  const ScanQrAbsensiPage({super.key, this.defaultTipe});

  @override
  State<ScanQrAbsensiPage> createState() => _ScanQrAbsensiPageState();
}

class _ScanQrAbsensiPageState extends State<ScanQrAbsensiPage> with SingleTickerProviderStateMixin {
  late MobileScannerController _scannerController;
  late AnimationController _animController;
  late Animation<double> _animation;

  bool _isProcessing = false;
  bool _isFlashOn = false;
  String _tipeAbsen = 'auto'; // 'auto', 'masuk', 'pulang'

  @override
  void initState() {
    super.initState();
    if (widget.defaultTipe != null) {
      _tipeAbsen = widget.defaultTipe!;
    }

    _scannerController = MobileScannerController(
      detectionSpeed: DetectionSpeed.noDuplicates,
      facing: CameraFacing.back,
      torchEnabled: false,
    );

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _animation = Tween<double>(begin: 0.1, end: 0.9).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _animController.dispose();
    _scannerController.dispose();
    super.dispose();
  }

  Future<void> _processScannedCode(String rawCode) async {
    if (_isProcessing) return;

    setState(() {
      _isProcessing = true;
    });

    try {
      await _scannerController.stop();
    } catch (_) {}

    // Show loading dialog
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => PopScope(
        canPop: false,
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.15),
                  blurRadius: 20,
                )
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Color(0xFF10B981),
                  ),
                ),
                const SizedBox(width: 16),
                Text(
                  'Memverifikasi QR Code...',
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: const Color(0xFF0F172A),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    final res = await ApiService.scanQrAbsensi(
      qrToken: rawCode,
      tipe: _tipeAbsen == 'auto' ? null : _tipeAbsen,
    );

    if (mounted) {
      Navigator.of(context, rootNavigator: true).pop(); // Dismiss loading dialog
    }

    if (res['status'] == 'success') {
      if (mounted) {
        final isPulang = res['tipe'] == 'pulang';
        NotificationService.showInAppNotification(
          context,
          title: isPulang ? 'Absensi Pulang Sukses! 🏠' : 'Absensi Masuk Sukses! 🎯',
          message: res['message'] ?? 'Presensi Anda telah berhasil dicatat.',
          color: const Color(0xFF10B981),
          icon: Icons.check_circle_rounded,
        );

        Navigator.pop(context, true);
      }
    } else {
      // Error / Warning
      if (mounted) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            title: Row(
              children: [
                Icon(
                  res['status'] == 'warning' ? Icons.info_outline_rounded : Icons.error_outline_rounded,
                  color: res['status'] == 'warning' ? Colors.orange : Colors.redAccent,
                  size: 26,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    res['status'] == 'warning' ? 'Perhatian' : 'Presensi Gagal',
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ),
              ],
            ),
            content: Text(
              res['message'] ?? 'Terjadi kesalahan saat memproses QR Code.',
              style: GoogleFonts.plusJakartaSans(fontSize: 13, color: const Color(0xFF475569)),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context); // Close dialog
                  setState(() {
                    _isProcessing = false;
                  });
                  _scannerController.start();
                },
                child: Text(
                  'Pindai Lagi',
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF10B981),
                  ),
                ),
              ),
              TextButton(
                onPressed: () {
                  Navigator.pop(context); // Close dialog
                  Navigator.pop(context); // Exit scanner page
                },
                child: Text(
                  'Tutup',
                  style: GoogleFonts.plusJakartaSans(
                    color: Colors.grey,
                  ),
                ),
              ),
            ],
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF10B981); // Emerald Green
    const darkBg = Color(0xFF0F172A);

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // 1. Camera Scanner View
          MobileScanner(
            controller: _scannerController,
            onDetect: (BarcodeCapture capture) {
              final barcodes = capture.barcodes;
              for (final barcode in barcodes) {
                final code = barcode.rawValue;
                if (code != null && code.isNotEmpty) {
                  _processScannedCode(code);
                  break;
                }
              }
            },
          ),

          // 2. Futuristic Overlay & Dark Mask
          Positioned.fill(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final double scanSize = constraints.maxWidth * 0.72;
                final double left = (constraints.maxWidth - scanSize) / 2;
                final double top = (constraints.maxHeight - scanSize) / 2.3;

                return Stack(
                  children: [
                    // Dark dim overlay with cutout
                    ColorFiltered(
                      colorFilter: ColorFilter.mode(
                        Colors.black.withOpacity(0.65),
                        BlendMode.srcOut,
                      ),
                      child: Stack(
                        children: [
                          Container(
                            decoration: const BoxDecoration(
                              color: Colors.transparent,
                            ),
                          ),
                          Positioned(
                            left: left,
                            top: top,
                            width: scanSize,
                            height: scanSize,
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.black,
                                borderRadius: BorderRadius.circular(24),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Target Scanning Frame (Modern Corners)
                    Positioned(
                      left: left,
                      top: top,
                      width: scanSize,
                      height: scanSize,
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: primaryColor.withOpacity(0.4),
                            width: 2,
                          ),
                        ),
                        child: Stack(
                          children: [
                            // 4 Corner Brackets
                            ..._buildCorners(primaryColor),

                            // Animated Laser Line
                            AnimatedBuilder(
                              animation: _animation,
                              builder: (context, child) {
                                return Positioned(
                                  top: scanSize * _animation.value,
                                  left: 12,
                                  right: 12,
                                  child: Container(
                                    height: 3,
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        colors: [
                                          primaryColor.withOpacity(0.1),
                                          primaryColor,
                                          primaryColor.withOpacity(0.1),
                                        ],
                                      ),
                                      boxShadow: [
                                        BoxShadow(
                                          color: primaryColor.withOpacity(0.8),
                                          blurRadius: 8,
                                          spreadRadius: 2,
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Instructions Above Frame
                    Positioned(
                      top: top - 70,
                      left: 20,
                      right: 20,
                      child: Column(
                        children: [
                          Text(
                            'Pindai QR Monitor Kantor',
                            style: GoogleFonts.plusJakartaSans(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              shadows: [
                                const Shadow(color: Colors.black, blurRadius: 10),
                              ],
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Arahkan kamera tepat ke layar monitor admin',
                            style: GoogleFonts.plusJakartaSans(
                              color: Colors.white.withOpacity(0.8),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Selector Tipe Presensi (Auto / Masuk / Pulang) Below Frame
                    Positioned(
                      top: top + scanSize + 30,
                      left: 24,
                      right: 24,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: darkBg.withOpacity(0.85),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: Colors.white.withOpacity(0.1)),
                        ),
                        child: Row(
                          children: [
                            _buildTipeOption('auto', 'Otomatis ✨'),
                            _buildTipeOption('masuk', 'Masuk 💼'),
                            _buildTipeOption('pulang', 'Pulang 🏠'),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),

          // 3. Top Action Bar (Back Button & Torch/Flash)
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.5),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 20),
                    ),
                  ),
                  Row(
                    children: [
                      // Torch Toggle
                      IconButton(
                        onPressed: () {
                          _scannerController.toggleTorch();
                          setState(() {
                            _isFlashOn = !_isFlashOn;
                          });
                        },
                        icon: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.5),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            _isFlashOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
                            color: _isFlashOn ? Colors.amber : Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Camera Switch
                      IconButton(
                        onPressed: () => _scannerController.switchCamera(),
                        icon: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.5),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.cameraswitch_rounded, color: Colors.white, size: 20),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTipeOption(String key, String label) {
    final isSelected = _tipeAbsen == key;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _tipeAbsen = key;
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? const Color(0xFF10B981) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
              color: isSelected ? Colors.white : Colors.white70,
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildCorners(Color color) {
    const double length = 26;
    const double thickness = 4;
    const double radius = 16;

    return [
      // Top Left
      Positioned(
        top: 0,
        left: 0,
        child: Container(
          width: length,
          height: thickness,
          decoration: BoxDecoration(
            color: color,
            borderRadius: const BorderRadius.only(topLeft: Radius.circular(radius)),
          ),
        ),
      ),
      Positioned(
        top: 0,
        left: 0,
        child: Container(
          width: thickness,
          height: length,
          decoration: BoxDecoration(
            color: color,
            borderRadius: const BorderRadius.only(topLeft: Radius.circular(radius)),
          ),
        ),
      ),

      // Top Right
      Positioned(
        top: 0,
        right: 0,
        child: Container(
          width: length,
          height: thickness,
          decoration: BoxDecoration(
            color: color,
            borderRadius: const BorderRadius.only(topRight: Radius.circular(radius)),
          ),
        ),
      ),
      Positioned(
        top: 0,
        right: 0,
        child: Container(
          width: thickness,
          height: length,
          decoration: BoxDecoration(
            color: color,
            borderRadius: const BorderRadius.only(topRight: Radius.circular(radius)),
          ),
        ),
      ),

      // Bottom Left
      Positioned(
        bottom: 0,
        left: 0,
        child: Container(
          width: length,
          height: thickness,
          decoration: BoxDecoration(
            color: color,
            borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(radius)),
          ),
        ),
      ),
      Positioned(
        bottom: 0,
        left: 0,
        child: Container(
          width: thickness,
          height: length,
          decoration: BoxDecoration(
            color: color,
            borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(radius)),
          ),
        ),
      ),

      // Bottom Right
      Positioned(
        bottom: 0,
        right: 0,
        child: Container(
          width: length,
          height: thickness,
          decoration: BoxDecoration(
            color: color,
            borderRadius: const BorderRadius.only(bottomRight: Radius.circular(radius)),
          ),
        ),
      ),
      Positioned(
        bottom: 0,
        right: 0,
        child: Container(
          width: thickness,
          height: length,
          decoration: BoxDecoration(
            color: color,
            borderRadius: const BorderRadius.only(bottomRight: Radius.circular(radius)),
          ),
        ),
      ),
    ];
  }
}
