import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'api_service.dart';
import 'chat_page.dart';

class ChatContactsPage extends StatefulWidget {
  const ChatContactsPage({super.key});

  @override
  State<ChatContactsPage> createState() => _ChatContactsPageState();
}

class _ChatContactsPageState extends State<ChatContactsPage> {
  final TextEditingController _searchController = TextEditingController();
  List<dynamic> _contacts = [];
  String _searchQuery = '';
  bool _isLoading = true;

  static const Color _primaryColor = Color(0xFF0284C7);
  static const Color _surfaceColor = Color(0xFFFFFFFF);
  static const Color _borderColor = Color(0xFFE2E8F0);
  static const Color _softTint = Color(0xFFF0F9FF);
  static const Color _textPrimary = Color(0xFF0F172A);
  static const Color _textSecondary = Color(0xFF64748B);

  @override
  void initState() {
    super.initState();
    _loadContacts();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadContacts() async {
    setState(() => _isLoading = true);
    final res = await ApiService.getPembimbingLapanganChatContacts();
    if (!mounted) return;
    setState(() {
      _contacts = res['data'] is List ? res['data'] as List : [];
      _isLoading = false;
    });
  }

  String _capitalizeWords(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty || trimmed == '-') return '-';
    return trimmed.split(RegExp(r'\s+')).map((w) {
      if (w.isEmpty) return '';
      final lower = w.toLowerCase();
      if (lower == 'smk' || lower == 'smkn' || lower == 'pt' || lower == 'pt.') {
        return w.toUpperCase();
      }
      if (RegExp(r'^smkn\d+$').hasMatch(lower)) {
        return 'SMKN ${lower.substring(4)}';
      }
      return '${w[0].toUpperCase()}${w.substring(1)}';
    }).join(' ');
  }

  List<dynamic> get _filteredContacts {
    if (_searchQuery.trim().isEmpty) return _contacts;
    final q = _searchQuery.toLowerCase();
    return _contacts.where((c) {
      final name = (c['name'] ?? '').toString().toLowerCase();
      final school = (c['asal_sekolah'] ?? '').toString().toLowerCase();
      return name.contains(q) || school.contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final list = _filteredContacts;

    return Scaffold(
      backgroundColor: _surfaceColor,
      appBar: AppBar(
        backgroundColor: _surfaceColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: _textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'Chat Siswa Bimbingan',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 16.5,
            fontWeight: FontWeight.w700,
            color: _textPrimary,
          ),
        ),
      ),
      body: Column(
        children: [
          // Search Bar Ringkas (gaya WhatsApp / Telegram)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: TextField(
              controller: _searchController,
              onChanged: (val) => setState(() => _searchQuery = val),
              style: GoogleFonts.plusJakartaSans(
                fontSize: 13.5,
                color: _textPrimary,
              ),
              decoration: InputDecoration(
                hintText: 'Cari siswa bimbingan...',
                hintStyle: GoogleFonts.plusJakartaSans(
                  fontSize: 13,
                  color: _textSecondary,
                ),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: _textSecondary,
                  size: 20,
                ),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded,
                            size: 18, color: _textSecondary),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                filled: true,
                fillColor: const Color(0xFFF1F5F9),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          const Divider(height: 1, color: _borderColor),

          // Flat List Kontak Penuh dengan divide-y
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      valueColor: AlwaysStoppedAnimation<Color>(_primaryColor),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _loadContacts,
                    color: _primaryColor,
                    child: list.isEmpty
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.only(top: 100),
                            children: [
                              Center(
                                child: Container(
                                  width: 56,
                                  height: 56,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFF1F5F9),
                                    shape: BoxShape.circle,
                                  ),
                                  alignment: Alignment.center,
                                  child: const Icon(
                                    Icons.chat_bubble_outline_rounded,
                                    color: _textSecondary,
                                    size: 24,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                _searchQuery.isEmpty
                                    ? 'Belum ada siswa bimbingan'
                                    : 'Siswa tidak ditemukan',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.plusJakartaSans(
                                  color: _textPrimary,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          )
                        : ListView.separated(
                            physics: const AlwaysScrollableScrollPhysics(),
                            itemCount: list.length,
                            separatorBuilder: (_, __) => const Divider(
                              height: 1,
                              indent: 76,
                              color: _borderColor,
                            ),
                            itemBuilder: (context, index) {
                              final c = list[index];
                              final int id = c['id'];
                              final String name = _capitalizeWords(
                                  (c['name'] ?? 'Siswa').toString());
                              final String school = _capitalizeWords(
                                  (c['asal_sekolah'] ?? '-').toString());
                              final int unread = int.tryParse(
                                      (c['unread_count'] ?? 0).toString()) ??
                                  0;
                              final lastMsg = c['last_message'];
                              final String preview = lastMsg != null
                                  ? (lastMsg['message'] ?? '').toString()
                                  : 'Belum ada pesan';
                              final String time = lastMsg != null
                                  ? (lastMsg['time'] ?? '').toString()
                                  : '';

                              return InkWell(
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ChatPage(
                                        partnerId: id,
                                        partnerName: name,
                                        partnerSubtitle: school,
                                      ),
                                    ),
                                  ).then((_) => _loadContacts());
                                },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 16, vertical: 13),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 46,
                                        height: 46,
                                        decoration: const BoxDecoration(
                                          color: _softTint,
                                          shape: BoxShape.circle,
                                        ),
                                        alignment: Alignment.center,
                                        child: Text(
                                          name.isNotEmpty
                                              ? name[0].toUpperCase()
                                              : 'S',
                                          style: GoogleFonts.plusJakartaSans(
                                            fontWeight: FontWeight.w700,
                                            color: _primaryColor,
                                            fontSize: 17,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    name,
                                                    style: GoogleFonts
                                                        .plusJakartaSans(
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      fontSize: 14.5,
                                                      color: _textPrimary,
                                                    ),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ),
                                                if (time.isNotEmpty)
                                                  Text(
                                                    time,
                                                    style: GoogleFonts
                                                        .plusJakartaSans(
                                                      fontSize: 11.5,
                                                      color: unread > 0
                                                          ? _primaryColor
                                                          : _textSecondary,
                                                      fontWeight: unread > 0
                                                          ? FontWeight.w700
                                                          : FontWeight.w500,
                                                    ),
                                                  )
                                                else
                                                  const Icon(
                                                    Icons.chevron_right_rounded,
                                                    size: 18,
                                                    color: _textSecondary,
                                                  ),
                                              ],
                                            ),
                                            const SizedBox(height: 3),
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    preview,
                                                    style: GoogleFonts
                                                        .plusJakartaSans(
                                                      fontSize: 12.5,
                                                      color: unread > 0
                                                          ? _textPrimary
                                                          : _textSecondary,
                                                      fontWeight: unread > 0
                                                          ? FontWeight.w600
                                                          : FontWeight.normal,
                                                    ),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                ),
                                                if (unread > 0) ...[
                                                  const SizedBox(width: 8),
                                                  Container(
                                                    padding: const EdgeInsets
                                                        .symmetric(
                                                        horizontal: 7,
                                                        vertical: 2),
                                                    decoration: BoxDecoration(
                                                      color: _primaryColor,
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              12),
                                                    ),
                                                    child: Text(
                                                      '$unread',
                                                      style: GoogleFonts
                                                          .plusJakartaSans(
                                                        color: Colors.white,
                                                        fontSize: 10,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
          ),
        ],
      ),
    );
  }
}
