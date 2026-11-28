import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'api_service.dart';

class EditProfilePage extends StatefulWidget {
  final Map<String, dynamic> user;
  const EditProfilePage({super.key, required this.user});

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _emailController;
  late TextEditingController _nimController;
  late TextEditingController _phoneController;

  final FocusNode _nameFocus = FocusNode();
  final FocusNode _phoneFocus = FocusNode();
  final FocusNode _emailFocus = FocusNode();
  final FocusNode _nimFocus = FocusNode();

  bool _isNameFocused = false;
  bool _isPhoneFocused = false;
  bool _isEmailFocused = false;
  bool _isNimFocused = false;

  bool _isLoading = false;

  // Astro Net Design Tokens
  static const Color _primaryColor = Color(0xFF0284C7);
  static const Color _primaryDark = Color(0xFF0369A1);
  static const Color _bgColor = Color(0xFFF8FAFC);
  static const Color _surfaceColor = Color(0xFFFFFFFF);
  static const Color _avatarBg = Color(0xFFE0F2FE);
  static const Color _softTint = Color(0xFFF0F9FF);
  static const Color _skyBorder = Color(0xFFE0F2FE);
  static const Color _borderColor = Color(0xFFE2E8F0);
  static const Color _inputBorder = Color(0xFFCBD5E1);
  static const Color _textPrimary = Color(0xFF0F172A);
  static const Color _textSecondary = Color(0xFF64748B);
  static const Color _successColor = Color(0xFF059669);
  static const Color _dangerColor = Color(0xFFDC2626);

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.user['name'] ?? '');
    _emailController = TextEditingController(text: widget.user['email'] ?? '');
    _nimController = TextEditingController(text: widget.user['nim'] ?? '');
    _phoneController = TextEditingController(text: widget.user['no_telp'] ?? '');

    _nameFocus.addListener(() {
      if (mounted) setState(() => _isNameFocused = _nameFocus.hasFocus);
    });
    _phoneFocus.addListener(() {
      if (mounted) setState(() => _isPhoneFocused = _phoneFocus.hasFocus);
    });
    _emailFocus.addListener(() {
      if (mounted) setState(() => _isEmailFocused = _emailFocus.hasFocus);
    });
    _nimFocus.addListener(() {
      if (mounted) setState(() => _isNimFocused = _nimFocus.hasFocus);
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _nimController.dispose();
    _phoneController.dispose();
    _nameFocus.dispose();
    _phoneFocus.dispose();
    _emailFocus.dispose();
    _nimFocus.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    final res = await ApiService.updateProfile(
      name: _nameController.text.trim(),
      email: _emailController.text.trim(),
      nim: _nimController.text.trim().isEmpty
          ? null
          : _nimController.text.trim(),
      noTelp: _phoneController.text.trim().isEmpty
          ? null
          : _phoneController.text.trim(),
    );

    setState(() {
      _isLoading = false;
    });

    if (res['status'] == 'success') {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Profil berhasil diperbarui!',
              style: GoogleFonts.plusJakartaSans(fontSize: 13),
            ),
            backgroundColor: _successColor,
            behavior: SnackBarBehavior.floating,
          ),
        );
        Navigator.pop(context, true);
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              res['message'] ?? 'Gagal memperbarui profil',
              style: GoogleFonts.plusJakartaSans(fontSize: 13),
            ),
            backgroundColor: _dangerColor,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  String _capitalizeName(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return 'Pengguna';
    return trimmed
        .split(RegExp(r'\s+'))
        .map((w) => w.isEmpty
            ? ''
            : '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}')
        .join(' ');
  }

  InputDecoration _inputDecoration({
    required IconData icon,
    required String hint,
    required bool isFocused,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.plusJakartaSans(
        fontSize: 13.5,
        color: const Color(0xFF94A3B8),
      ),
      prefixIcon: Icon(
        icon,
        color: isFocused ? _primaryColor : _textSecondary,
        size: 20,
      ),
      filled: true,
      fillColor: isFocused ? _surfaceColor : _bgColor,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _inputBorder),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _inputBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _primaryColor, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _dangerColor),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _dangerColor, width: 1.6),
      ),
    );
  }

  Widget _buildFocusRingWrapper({
    required bool isFocused,
    required Widget child,
  }) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(13),
        boxShadow: isFocused
            ? [
                BoxShadow(
                  color: _skyBorder.withOpacity(0.9),
                  blurRadius: 0,
                  spreadRadius: 2.5,
                ),
              ]
            : null,
      ),
      child: child,
    );
  }

  Widget _buildPixelAccent() {
    return SizedBox(
      width: 78,
      height: 78,
      child: Wrap(
        spacing: 5,
        runSpacing: 5,
        children: List.generate(9, (i) {
          final visible = i == 1 || i == 2 || i == 4 || i == 5 || i == 8;
          return Container(
            width: 21,
            height: 21,
            decoration: BoxDecoration(
              color: visible
                  ? Colors.white.withOpacity(0.08)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(4),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildSectionLabel(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          Container(
            width: 3.5,
            height: 15,
            decoration: BoxDecoration(
              color: _primaryColor,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            title,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: _textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final String displayName = _capitalizeName(_nameController.text);
    final String initial =
        displayName.isNotEmpty ? displayName[0].toUpperCase() : 'U';
    final String role =
        (widget.user['role'] ?? 'pelamar').toString().toLowerCase();
    final String identityLabel =
        role == 'pembimbing' || role == 'pembimbing_lapangan'
            ? 'NIP / Nomor Identitas'
            : (role == 'orang_tua' ? 'Nomor Identitas' : 'NIS / NISN');
    final String identityHint =
        role == 'pembimbing' || role == 'pembimbing_lapangan'
            ? 'Masukkan NIP atau nomor identitas (opsional)'
            : (role == 'orang_tua'
                ? 'Masukkan nomor identitas (opsional)'
                : 'Masukkan NIS atau NISN (opsional)');
    final double topPadding = MediaQuery.of(context).padding.top;

    return Scaffold(
      backgroundColor: _bgColor,
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                valueColor: AlwaysStoppedAnimation<Color>(_primaryColor),
              ),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 28),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 1. TOP HEADER BIRU + AVATAR MENUMPUK
                    Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.center,
                      children: [
                        ClipRRect(
                          borderRadius: const BorderRadius.vertical(
                            bottom: Radius.circular(24),
                          ),
                          child: Container(
                            width: double.infinity,
                            padding: EdgeInsets.fromLTRB(
                                8, topPadding + 8, 16, 62),
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                colors: [_primaryColor, _primaryDark],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                            ),
                            child: Stack(
                              children: [
                                Positioned(
                                  top: -4,
                                  right: -4,
                                  child: _buildPixelAccent(),
                                ),
                                Row(
                                  children: [
                                    IconButton(
                                      icon: const Icon(
                                        Icons.arrow_back_rounded,
                                        color: Colors.white,
                                      ),
                                      onPressed: () => Navigator.pop(context),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      'Edit Profil',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        // Avatar Inisial Menumpuk dengan Bingkai Putih Tebal
                        Positioned(
                          bottom: -42,
                          child: Container(
                            width: 84,
                            height: 84,
                            decoration: BoxDecoration(
                              color: _avatarBg,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: Colors.white,
                                width: 4,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color:
                                      const Color(0xFF0F172A).withOpacity(0.12),
                                  blurRadius: 14,
                                  offset: const Offset(0, 5),
                                ),
                              ],
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              initial,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 32,
                                fontWeight: FontWeight.w700,
                                color: _primaryColor,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 52),

                    // Nama Lengkap & Email di bawah Avatar
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Column(
                        children: [
                          Text(
                            displayName,
                            textAlign: TextAlign.center,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: _textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _emailController.text.trim(),
                            textAlign: TextAlign.center,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12.5,
                              color: _textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 22),

                    // 2. BAGIAN 1 — INFORMASI PRIBADI
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 16),
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: _surfaceColor,
                        borderRadius: BorderRadius.circular(16),
                        border:
                            Border.all(color: _borderColor.withOpacity(0.8)),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF0F172A).withOpacity(0.03),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildSectionLabel('Informasi Pribadi'),
                          Text(
                            'Nama Lengkap',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF334155),
                            ),
                          ),
                          const SizedBox(height: 7),
                          _buildFocusRingWrapper(
                            isFocused: _isNameFocused,
                            child: TextFormField(
                              controller: _nameController,
                              focusNode: _nameFocus,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 14,
                                color: _textPrimary,
                              ),
                              decoration: _inputDecoration(
                                icon: Icons.person_outline_rounded,
                                hint: 'Masukkan nama lengkap',
                                isFocused: _isNameFocused,
                              ),
                              validator: (val) =>
                                  val == null || val.trim().isEmpty
                                      ? 'Nama tidak boleh kosong'
                                      : null,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Nomor Telepon',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF334155),
                            ),
                          ),
                          const SizedBox(height: 7),
                          _buildFocusRingWrapper(
                            isFocused: _isPhoneFocused,
                            child: TextFormField(
                              controller: _phoneController,
                              focusNode: _phoneFocus,
                              keyboardType: TextInputType.phone,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 14,
                                color: _textPrimary,
                              ),
                              decoration: _inputDecoration(
                                icon: Icons.phone_outlined,
                                hint: '08xxxxxxxxxx',
                                isFocused: _isPhoneFocused,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    // 3. BAGIAN 2 — IDENTITAS AKUN & SEKOLAH
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 16),
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: _surfaceColor,
                        borderRadius: BorderRadius.circular(16),
                        border:
                            Border.all(color: _borderColor.withOpacity(0.8)),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF0F172A).withOpacity(0.03),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildSectionLabel('Identitas Akun & Sekolah'),
                          Text(
                            'Alamat Email',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF334155),
                            ),
                          ),
                          const SizedBox(height: 7),
                          _buildFocusRingWrapper(
                            isFocused: _isEmailFocused,
                            child: TextFormField(
                              controller: _emailController,
                              focusNode: _emailFocus,
                              keyboardType: TextInputType.emailAddress,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 14,
                                color: _textPrimary,
                              ),
                              decoration: _inputDecoration(
                                icon: Icons.mail_outline_rounded,
                                hint: 'nama@email.com',
                                isFocused: _isEmailFocused,
                              ),
                              validator: (val) {
                                if (val == null || val.trim().isEmpty) {
                                  return 'Email tidak boleh kosong';
                                }
                                if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$')
                                    .hasMatch(val)) {
                                  return 'Format email tidak valid';
                                }
                                return null;
                              },
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            identityLabel,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF334155),
                            ),
                          ),
                          const SizedBox(height: 7),
                          _buildFocusRingWrapper(
                            isFocused: _isNimFocused,
                            child: TextFormField(
                              controller: _nimController,
                              focusNode: _nimFocus,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 14,
                                color: _textPrimary,
                              ),
                              decoration: _inputDecoration(
                                icon: Icons.badge_outlined,
                                hint: identityHint,
                                isFocused: _isNimFocused,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // 4. CATATAN INFORMASI SINGKAT
                    Container(
                      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: _softTint,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _skyBorder),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(top: 1),
                            child: Icon(
                              Icons.info_outline_rounded,
                              color: _primaryColor,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Pastikan data nama dan NIS/NISN sudah sesuai karena akan digunakan pada laporan harian dan sertifikat magang.',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 12,
                                color: const Color(0xFF475569),
                                height: 1.45,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
      // 5. STICKY BOTTOM BUTTON
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          decoration: const BoxDecoration(
            color: _surfaceColor,
            border: Border(
              top: BorderSide(color: _borderColor, width: 1),
            ),
          ),
          child: SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _handleSave,
              style: ElevatedButton.styleFrom(
                backgroundColor: _primaryColor,
                foregroundColor: Colors.white,
                disabledBackgroundColor: _primaryColor.withOpacity(0.55),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: Text(
                'Simpan Perubahan',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
