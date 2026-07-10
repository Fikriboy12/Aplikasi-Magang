import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'api_service.dart';

class PembimbingAbsensiDetailPage extends StatefulWidget {
  final int studentId;
  final String studentName;

  const PembimbingAbsensiDetailPage({
    super.key,
    required this.studentId,
    required this.studentName,
  });

  @override
  State<PembimbingAbsensiDetailPage> createState() => _PembimbingAbsensiDetailPageState();
}

class _PembimbingAbsensiDetailPageState extends State<PembimbingAbsensiDetailPage> {
  bool _isLoading = true;
  List<dynamic> _riwayatAbsensi = [];

  @override
  void initState() {
    super.initState();
    _fetchAbsensi();
  }

  Future<void> _fetchAbsensi() async {
    setState(() {
      _isLoading = true;
    });

    final res = await ApiService.getAbsensiDetailMahasiswa(widget.studentId);
    if (res['status'] == 'success') {
      setState(() {
        _riwayatAbsensi = res['data']['riwayat'] ?? [];
        _isLoading = false;
      });
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res['message'] ?? 'Gagal mengambil data absensi')),
        );
      }
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _showImageDialog(String imageUrl, String title) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppBar(
              elevation: 0,
              backgroundColor: Colors.white,
              title: Text(title, style: GoogleFonts.roboto(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black87)),
              leading: IconButton(
                icon: const Icon(Icons.close, color: Colors.black54),
                onPressed: () => Navigator.pop(context),
              ),
            ),
            InteractiveViewer(
              child: Image.network(
                imageUrl,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => Container(
                  height: 200,
                  color: Colors.grey[100],
                  child: const Icon(Icons.broken_image_rounded, size: 48, color: Colors.grey),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF3CB9E0); // Cyan Blue
    const accentColor = Color(0xFF0F172A); // Slate 900
    const lightGrey = Color(0xFFF0F9FF);

    return Scaffold(
      backgroundColor: lightGrey,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: primaryColor),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Riwayat Absensi',
              style: GoogleFonts.roboto(
                fontWeight: FontWeight.bold,
                color: accentColor,
                fontSize: 16,
              ),
            ),
            Text(
              widget.studentName,
              style: GoogleFonts.roboto(
                color: primaryColor,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(valueColor: AlwaysStoppedAnimation<Color>(primaryColor)))
          : RefreshIndicator(
              onRefresh: _fetchAbsensi,
              child: _riwayatAbsensi.isEmpty
                  ? SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: Container(
                        height: MediaQuery.of(context).size.height * 0.7,
                        alignment: Alignment.center,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.history_toggle_off_rounded, size: 64, color: primaryColor.withOpacity(0.4)),
                            const SizedBox(height: 16),
                            Text(
                              'Belum ada riwayat absensi',
                              style: GoogleFonts.roboto(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.all(20),
                      itemCount: _riwayatAbsensi.length,
                      separatorBuilder: (context, index) => const SizedBox(height: 16),
                      itemBuilder: (context, index) {
                        final item = _riwayatAbsensi[index];
                        final dateStr = item['tgl_absen'] ?? '';
                        final checkIn = item['jam_masuk'] ?? '-';
                        final checkOut = item['jam_keluar'] ?? '-';
                        final status = item['status'] ?? 'Hadir';
                        final validasi = item['status_validasi'] ?? 'pending';
                        final fotoMasuk = item['foto_bukti'] ?? '';
                        final fotoKeluar = item['foto_keluar'] ?? '';
                        final keterangan = item['keterangan'] ?? '-';

                        // Format Date
                        String displayDate = dateStr;
                        try {
                          final parsedDate = DateTime.parse(dateStr);
                          displayDate = DateFormat('EEEE, dd MMMM yyyy', 'id_ID').format(parsedDate);
                        } catch (_) {}

                        final String serverBase = ApiService.getServerBase();
                        final String urlMasuk = fotoMasuk.isNotEmpty ? '$serverBase/$fotoMasuk' : '';
                        final String urlKeluar = fotoKeluar.isNotEmpty ? '$serverBase/$fotoKeluar' : '';

                        return Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: primaryColor.withOpacity(0.15)),
                            boxShadow: [
                              BoxShadow(
                                color: primaryColor.withOpacity(0.02),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              )
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Date & Status Row
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      displayDate,
                                      style: GoogleFonts.roboto(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 14,
                                        color: accentColor,
                                      ),
                                    ),
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: primaryColor.withOpacity(0.1),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      status,
                                      style: GoogleFonts.roboto(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: primaryColor,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              const Divider(height: 1, color: Color(0xFFF1F5F9)),
                              const SizedBox(height: 12),

                              // Time details
                              Row(
                                children: [
                                  Expanded(
                                    child: _buildTimeDetailBox('Jam Masuk', checkIn, Icons.login, Colors.green[600]!),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _buildTimeDetailBox('Jam Keluar', checkOut, Icons.logout, Colors.red[600]!),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),

                              // Keterangan
                              Text(
                                'Keterangan:',
                                style: GoogleFonts.roboto(fontSize: 11, fontWeight: FontWeight.bold, color: const Color(0xFF64748B)),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                keterangan,
                                style: GoogleFonts.roboto(fontSize: 12, color: const Color(0xFF334155)),
                              ),
                              const SizedBox(height: 14),

                              // Photos preview row
                              Row(
                                children: [
                                  if (urlMasuk.isNotEmpty)
                                    Expanded(
                                      child: _buildPhotoThumbnail('Foto Masuk', urlMasuk),
                                    ),
                                  if (urlKeluar.isNotEmpty) ...[
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: _buildPhotoThumbnail('Foto Keluar', urlKeluar),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 10),
                              
                              // Validasi status
                              Row(
                                mainAxisAlignment: MainAxisAlignment.end,
                                children: [
                                  Text(
                                    'Status Validasi: ',
                                    style: GoogleFonts.roboto(fontSize: 11, color: Colors.grey[600]),
                                  ),
                                  Text(
                                    validasi == 'approved' ? 'Valid' : (validasi == 'rejected' ? 'Ditolak' : 'Pending'),
                                    style: GoogleFonts.roboto(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: validasi == 'approved'
                                          ? Colors.green[700]
                                          : (validasi == 'rejected' ? Colors.red[700] : Colors.amber[800]),
                                    ),
                                  )
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
    );
  }

  Widget _buildTimeDetailBox(String title, String time, IconData icon, Color iconColor) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: iconColor),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: GoogleFonts.roboto(fontSize: 9, color: const Color(0xFF64748B))),
              Text(time, style: GoogleFonts.roboto(fontSize: 12, fontWeight: FontWeight.bold, color: const Color(0xFF1E293B))),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildPhotoThumbnail(String label, String url) {
    const primaryColor = Color(0xFF3CB9E0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.roboto(fontSize: 10, fontWeight: FontWeight.bold, color: const Color(0xFF64748B)),
        ),
        const SizedBox(height: 4),
        InkWell(
          onTap: () => _showImageDialog(url, label),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.network(
              url,
              height: 80,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                height: 80,
                color: const Color(0xFFF0F9FF),
                alignment: Alignment.center,
                child: const Icon(Icons.broken_image_rounded, color: primaryColor, size: 24),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
