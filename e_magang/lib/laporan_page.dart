import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'api_service.dart';
import 'tambah_laporan_page.dart';

class LaporanPage extends StatefulWidget {
  const LaporanPage({super.key});

  @override
  State<LaporanPage> createState() => _LaporanPageState();
}

class _LaporanPageState extends State<LaporanPage> {
  bool _isLoading = true;
  List<dynamic> _laporan = [];
  String _selectedFilter = 'Semua';

  // Astro Net Design Tokens
  static const Color _primaryColor = Color(0xFF0284C7);
  static const Color _bgColor = Color(0xFFF8FAFC);
  static const Color _surfaceColor = Color(0xFFFFFFFF);
  static const Color _borderColor = Color(0xFFE2E8F0);
  static const Color _textPrimary = Color(0xFF0F172A);
  static const Color _textSecondary = Color(0xFF64748B);
  static const Color _successText = Color(0xFF059669);
  static const Color _successBg = Color(0xFFECFDF5);
  static const Color _warningText = Color(0xFFD97706);
  static const Color _warningBg = Color(0xFFFFFBEB);
  static const Color _dangerText = Color(0xFFDC2626);
  static const Color _dangerBg = Color(0xFFFEF2F2);

  static const List<String> _filters = [
    'Semua',
    'Menunggu',
    'Disetujui',
    'Ditolak',
  ];

  @override
  void initState() {
    super.initState();
    _fetchLaporan();
  }

  Future<void> _fetchLaporan() async {
    setState(() {
      _isLoading = true;
    });

    final res = await ApiService.getLaporan();
    if (res['status'] == 'success') {
      setState(() {
        _laporan = res['data'] ?? [];
        _isLoading = false;
      });
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              res['message'] ?? 'Gagal mengambil data laporan',
              style: GoogleFonts.plusJakartaSans(fontSize: 13),
            ),
            backgroundColor: _dangerText,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      setState(() {
        _isLoading = false;
      });
    }
  }

  List<dynamic> get _filteredLaporan {
    if (_selectedFilter == 'Semua') return _laporan;
    return _laporan.where((item) {
      final st = (item['status'] ?? 'pending').toString().toLowerCase();
      if (_selectedFilter == 'Disetujui') {
        return st == 'approved' || st == 'setuju' || st == 'disetujui';
      } else if (_selectedFilter == 'Ditolak') {
        return st == 'rejected' || st == 'tolak' || st == 'ditolak';
      } else {
        return st != 'approved' &&
            st != 'setuju' &&
            st != 'disetujui' &&
            st != 'rejected' &&
            st != 'tolak' &&
            st != 'ditolak';
      }
    }).toList();
  }

  void _openTambahLaporan() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const TambahLaporanPage()),
    ).then((value) {
      if (value == true) {
        _fetchLaporan();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredLaporan;

    return Scaffold(
      backgroundColor: _bgColor,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: _surfaceColor,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: _textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Laporan Harian',
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w600,
            color: _textPrimary,
            fontSize: 17,
          ),
        ),
        bottom: const PreferredSize(
          preferredSize: Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: _borderColor),
        ),
      ),
      body: Column(
        children: [
          // Horizontal Filter Chips
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: const BoxDecoration(
              color: _surfaceColor,
              border: Border(
                bottom: BorderSide(color: _borderColor, width: 1),
              ),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _filters.map((filter) {
                  final bool isSelected = _selectedFilter == filter;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: InkWell(
                      onTap: () => setState(() => _selectedFilter = filter),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 7),
                        decoration: BoxDecoration(
                          color: isSelected ? _primaryColor : _bgColor,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: isSelected ? _primaryColor : _borderColor,
                          ),
                        ),
                        child: Text(
                          filter,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12.5,
                            fontWeight:
                                isSelected ? FontWeight.w600 : FontWeight.w500,
                            color: isSelected
                                ? Colors.white
                                : const Color(0xFF475569),
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

          // Main List / Empty State
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      valueColor: AlwaysStoppedAnimation<Color>(_primaryColor),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _fetchLaporan,
                    color: _primaryColor,
                    child: filtered.isEmpty
                        ? _buildEmptyState()
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                            itemCount: filtered.length,
                            separatorBuilder: (context, index) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final item = filtered[index];
                              return _buildLaporanCard(item);
                            },
                          ),
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _openTambahLaporan,
        backgroundColor: _primaryColor,
        foregroundColor: Colors.white,
        elevation: 2,
        shape: const CircleBorder(),
        tooltip: 'Buat Laporan Baru',
        child: const Icon(Icons.add_rounded, size: 26),
      ),
    );
  }

  Widget _buildEmptyState() {
    final bool isCompletelyEmpty = _laporan.isEmpty;

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: Container(
        height: MediaQuery.of(context).size.height * 0.62,
        padding: const EdgeInsets.symmetric(horizontal: 32),
        alignment: Alignment.center,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: Color(0xFFF1F5F9),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isCompletelyEmpty
                    ? Icons.photo_camera_back_outlined
                    : Icons.filter_list_off_rounded,
                size: 34,
                color: _textSecondary,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              isCompletelyEmpty
                  ? 'Belum ada laporan harian'
                  : 'Tidak ada laporan $_selectedFilter',
              textAlign: TextAlign.center,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: _textPrimary,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              isCompletelyEmpty
                  ? 'Dokumentasikan kegiatan magangmu setiap hari langsung dari kamera.'
                  : 'Belum ada laporan harian dengan status $_selectedFilter saat ini.',
              textAlign: TextAlign.center,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13,
                color: _textSecondary,
                height: 1.45,
              ),
            ),
            if (isCompletelyEmpty) ...[
              const SizedBox(height: 22),
              SizedBox(
                height: 46,
                child: ElevatedButton.icon(
                  onPressed: _openTambahLaporan,
                  icon: const Icon(Icons.add_rounded, size: 19),
                  label: Text(
                    'Buat Laporan Pertama',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primaryColor,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildLaporanCard(dynamic item) {
    final dateStr = item['tanggal'] ?? '';
    final kegiatan = item['kegiatan'] ?? '';
    final catatan = item['catatan'];
    final status = item['status'] ?? 'pending';
    final foto = item['foto'] ?? '';

    String displayDate = dateStr;
    try {
      final parsedDate = DateTime.parse(dateStr);
      displayDate =
          DateFormat('EEEE, dd MMMM yyyy', 'id_ID').format(parsedDate);
    } catch (_) {}

    final String serverBase = ApiService.getServerBase();
    final String imageUrl = foto.isNotEmpty ? '$serverBase/$foto' : '';

    return Container(
      decoration: BoxDecoration(
        color: _surfaceColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Card Header (Date & Status Badge)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      const Icon(
                        Icons.calendar_today_outlined,
                        size: 15,
                        color: _textSecondary,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          displayDate,
                          style: GoogleFonts.plusJakartaSans(
                            fontWeight: FontWeight.w600,
                            fontSize: 13.5,
                            color: _textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _buildStatusBadge(status),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),

          // Card Body (Activities & Photo)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Kegiatan',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: _textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  kegiatan,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 13.5,
                    color: _textPrimary,
                    height: 1.5,
                  ),
                ),
                if (imageUrl.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.network(
                      imageUrl,
                      height: 160,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) {
                        return Container(
                          height: 110,
                          decoration: BoxDecoration(
                            color: _bgColor,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: _borderColor),
                          ),
                          alignment: Alignment.center,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                Icons.broken_image_outlined,
                                color: _textSecondary,
                                size: 28,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Gagal memuat gambar',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 11.5,
                                  color: _textSecondary,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
                if (catatan != null && catatan.toString().trim().isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _bgColor,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: _borderColor),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.chat_bubble_outline_rounded,
                              size: 13,
                              color: _textSecondary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              status == 'pending'
                                  ? 'Catatan Anda'
                                  : 'Catatan Pembimbing',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: _textSecondary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          catatan.toString(),
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12.5,
                            color: const Color(0xFF334155),
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    final normalized = status.toLowerCase();
    Color bgColor;
    Color textColor;
    String label;

    if (normalized == 'approved' ||
        normalized == 'setuju' ||
        normalized == 'disetujui') {
      bgColor = _successBg;
      textColor = _successText;
      label = 'Disetujui';
    } else if (normalized == 'rejected' ||
        normalized == 'tolak' ||
        normalized == 'ditolak') {
      bgColor = _dangerBg;
      textColor = _dangerText;
      label = 'Ditolak';
    } else {
      bgColor = _warningBg;
      textColor = _warningText;
      label = 'Menunggu';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
    );
  }
}
