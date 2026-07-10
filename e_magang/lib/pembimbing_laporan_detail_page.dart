import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'api_service.dart';
import 'notification_service.dart';

class PembimbingLaporanDetailPage extends StatefulWidget {
  final int studentId;
  final String studentName;

  const PembimbingLaporanDetailPage({
    super.key,
    required this.studentId,
    required this.studentName,
  });

  @override
  State<PembimbingLaporanDetailPage> createState() => _PembimbingLaporanDetailPageState();
}

class _PembimbingLaporanDetailPageState extends State<PembimbingLaporanDetailPage> {
  bool _isLoading = true;
  bool _isActionSubmitting = false;
  List<dynamic> _laporanList = [];
  final _catatanController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchLaporan();
  }

  @override
  void dispose() {
    _catatanController.dispose();
    super.dispose();
  }

  Future<void> _fetchLaporan() async {
    setState(() {
      _isLoading = true;
    });

    final res = await ApiService.getLaporanMahasiswa(widget.studentId);
    if (res['status'] == 'success') {
      setState(() {
        _laporanList = res['data']['laporan'] ?? [];
        _isLoading = false;
      });
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(res['message'] ?? 'Gagal mengambil data laporan')),
        );
      }
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _processLaporan(int reportId, bool isApprove) async {
    // Tampilkan Dialog Input Catatan Pembimbing
    _catatanController.clear();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          isApprove ? 'Setujui Laporan' : 'Tolak Laporan',
          style: GoogleFonts.roboto(fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              isApprove 
                  ? 'Berikan catatan/feedback untuk mahasiswa (opsional):'
                  : 'Berikan alasan penolakan laporan harian ini:',
              style: GoogleFonts.roboto(fontSize: 13, color: Colors.grey[700]),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _catatanController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Tulis catatan Anda di sini...',
                hintStyle: GoogleFonts.roboto(fontSize: 13),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              style: GoogleFonts.roboto(fontSize: 13),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Batal', style: GoogleFonts.roboto(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () async {
              final catatanText = _catatanController.text.trim();
              if (!isApprove && catatanText.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Catatan wajib diisi jika laporan ditolak')),
                );
                return;
              }

              Navigator.pop(context); // Tutup dialog

              setState(() {
                _isActionSubmitting = true;
              });

              Map<String, dynamic> res;
              if (isApprove) {
                res = await ApiService.approveLaporan(reportId, catatan: catatanText.isEmpty ? null : catatanText);
              } else {
                res = await ApiService.rejectLaporan(reportId, catatan: catatanText);
              }

              setState(() {
                _isActionSubmitting = false;
              });

              if (res['status'] == 'success') {
                if (mounted) {
                  NotificationService.showInAppNotification(
                    context,
                    title: isApprove ? 'Laporan Disetujui! ✅' : 'Laporan Ditolak! ❌',
                    message: isApprove
                        ? 'Laporan mahasiswa ${widget.studentName} telah berhasil disetujui.'
                        : 'Laporan mahasiswa ${widget.studentName} telah ditolak.',
                    color: isApprove ? const Color(0xFF10B981) : const Color(0xFFEF4444),
                    icon: isApprove ? Icons.check_circle_rounded : Icons.cancel_rounded,
                  );
                }
                _fetchLaporan();
              } else {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(res['message'] ?? 'Gagal memperbarui laporan')),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: isApprove ? const Color(0xFF10B981) : const Color(0xFFEF4444),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: Text('Simpan', style: GoogleFonts.roboto(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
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
              'Detail Laporan Harian',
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
      body: _isLoading || _isActionSubmitting
          ? const Center(child: CircularProgressIndicator(valueColor: AlwaysStoppedAnimation<Color>(primaryColor)))
          : RefreshIndicator(
              onRefresh: _fetchLaporan,
              child: _laporanList.isEmpty
                  ? SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      child: Container(
                        height: MediaQuery.of(context).size.height * 0.7,
                        alignment: Alignment.center,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.assignment_outlined, size: 64, color: primaryColor.withOpacity(0.4)),
                            const SizedBox(height: 16),
                            Text(
                              'Belum ada laporan harian',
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
                      itemCount: _laporanList.length,
                      separatorBuilder: (context, index) => const SizedBox(height: 16),
                      itemBuilder: (context, index) {
                        final item = _laporanList[index];
                        final int reportId = item['id'];
                        final dateStr = item['tanggal'] ?? '';
                        final kegiatan = item['kegiatan'] ?? '';
                        final catatan = item['catatan'];
                        final status = item['status'] ?? 'pending';
                        final foto = item['foto'] ?? '';

                        // Format Date
                        String displayDate = dateStr;
                        try {
                          final parsedDate = DateTime.parse(dateStr);
                          displayDate = DateFormat('EEEE, dd MMMM yyyy', 'id_ID').format(parsedDate);
                        } catch (_) {}

                        // Image URL
                        final String serverBase = ApiService.getServerBase();
                        final String imageUrl = foto.isNotEmpty ? '$serverBase/$foto' : '';

                        return Container(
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
                              // Header
                              Padding(
                                padding: const EdgeInsets.all(16),
                                child: Row(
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
                                    _buildStatusBadge(status),
                                  ],
                                ),
                              ),
                              const Divider(height: 1, color: Color(0xFFF1F5F9)),

                              // Body
                              Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Kegiatan:',
                                      style: GoogleFonts.roboto(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: const Color(0xFF64748B),
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      kegiatan,
                                      style: GoogleFonts.roboto(
                                        fontSize: 13,
                                        color: const Color(0xFF334155),
                                        height: 1.5,
                                      ),
                                    ),

                                    // Image
                                    if (imageUrl.isNotEmpty) ...[
                                      const SizedBox(height: 12),
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(10),
                                        child: Image.network(
                                          imageUrl,
                                          height: 150,
                                          width: double.infinity,
                                          fit: BoxFit.cover,
                                          errorBuilder: (context, error, stackTrace) {
                                            return Container(
                                              height: 120,
                                              color: const Color(0xFFF0F9FF),
                                              alignment: Alignment.center,
                                              child: Column(
                                                mainAxisAlignment: MainAxisAlignment.center,
                                                children: [
                                                  const Icon(Icons.broken_image_rounded, color: primaryColor, size: 32),
                                                  const SizedBox(height: 4),
                                                  Text(
                                                    'Gagal memuat gambar',
                                                    style: GoogleFonts.roboto(fontSize: 11, color: Colors.grey),
                                                  )
                                                ],
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                    ],

                                    // Catatan Pembimbing
                                    if (catatan != null && catatan.toString().trim().isNotEmpty) ...[
                                      const SizedBox(height: 12),
                                      Container(
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFF8FAFC),
                                          borderRadius: BorderRadius.circular(10),
                                          border: Border.all(color: const Color(0xFFE2E8F0)),
                                        ),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                const Icon(Icons.chat_bubble_outline_rounded, size: 14, color: Color(0xFF475569)),
                                                const SizedBox(width: 6),
                                                Text(
                                                  status == 'pending' ? 'Catatan Mahasiswa:' : 'Catatan Pembimbing:',
                                                  style: GoogleFonts.roboto(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.bold,
                                                    color: const Color(0xFF475569),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              catatan,
                                              style: GoogleFonts.roboto(
                                                fontSize: 13,
                                                color: const Color(0xFF334155),
                                                fontStyle: FontStyle.italic,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],

                                    // Aksi (Approve / Reject)
                                    if (status.toLowerCase() == 'pending') ...[
                                      const SizedBox(height: 16),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: ElevatedButton.icon(
                                              onPressed: () => _processLaporan(reportId, true),
                                              icon: const Icon(Icons.check, color: Colors.white, size: 16),
                                              label: Text(
                                                'Setujui (Acc)',
                                                style: GoogleFonts.roboto(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                                              ),
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor: const Color(0xFF10B981),
                                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                                elevation: 0,
                                                padding: const EdgeInsets.symmetric(vertical: 10),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: ElevatedButton.icon(
                                              onPressed: () => _processLaporan(reportId, false),
                                              icon: const Icon(Icons.close, color: Colors.white, size: 16),
                                              label: Text(
                                                'Tolak',
                                                style: GoogleFonts.roboto(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                                              ),
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor: const Color(0xFFEF4444),
                                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                                elevation: 0,
                                                padding: const EdgeInsets.symmetric(vertical: 10),
                                              ),
                                            ),
                                          ),
                                        ],
                                      )
                                    ]
                                  ],
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
    );
  }

  Widget _buildStatusBadge(String status) {
    status = status.toLowerCase();
    Color bgColor;
    Color textColor;
    String label;

    if (status == 'approved' || status == 'setuju') {
      bgColor = const Color(0xFFECFDF5);
      textColor = const Color(0xFF059669);
      label = 'Disetujui';
    } else if (status == 'rejected' || status == 'tolak') {
      bgColor = const Color(0xFFFEF2F2);
      textColor = const Color(0xFFEF4444);
      label = 'Ditolak';
    } else {
      bgColor = const Color(0xFFFFFBEB);
      textColor = const Color(0xFFD97706);
      label = 'Pending';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(50),
      ),
      child: Text(
        label,
        style: GoogleFonts.roboto(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: textColor,
        ),
      ),
    );
  }
}
