import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http_parser/http_parser.dart';

class ApiService {
  // Ubah ke IP lokal Anda jika menggunakan device fisik
  static const String baseUrl = 'http://192.168.43.101:8000/api';

  // Helper untuk mendapatkan URL dasar server (tanpa /api)
  static String getServerBase() {
    if (baseUrl.endsWith('/api')) {
      return baseUrl.substring(0, baseUrl.length - 4);
    }
    return baseUrl;
  }

  // Menyimpan Token & User ke SharedPreferences
  static Future<void> saveAuthData(String token, Map<String, dynamic> user) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('token', token);
    await prefs.setString('user', json.encode(user));
  }

  // Mengambil Token
  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  // Mengambil Data User
  static Future<Map<String, dynamic>?> getUser() async {
    final prefs = await SharedPreferences.getInstance();
    final userStr = prefs.getString('user');
    if (userStr != null) {
      return json.decode(userStr) as Map<String, dynamic>;
    }
    return null;
  }

  // Hapus Data Auth
  static Future<void> clearAuthData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('token');
    await prefs.remove('user');
  }

  // Helper Headers dengan Token
  static Future<Map<String, String>> _getHeaders() async {
    final token = await getToken();
    return {
      'Accept': 'application/json',
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  // 1. LOGIN API
  static Future<Map<String, dynamic>> login(String email, String password) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/login'),
        headers: {
          'Accept': 'application/json',
          'Content-Type': 'application/json',
        },
        body: json.encode({'email': email, 'password': password}),
      );

      final data = json.decode(response.body);
      if (response.statusCode == 200 && data['status'] == 'success') {
        final token = data['data']['token'];
        final userData = data['data']['user'];
        await saveAuthData(token, userData);
      }
      return data;
    } catch (e) {
      return {
        'status': 'error',
        'message': 'Gagal terhubung ke server: $e',
      };
    }
  }

  // 2. USER STATUS API
  static Future<Map<String, dynamic>> getUserStatus() async {
    try {
      final headers = await _getHeaders();
      final response = await http.get(
        Uri.parse('$baseUrl/user-status'),
        headers: headers,
      );
      return json.decode(response.body);
    } catch (e) {
      return {'status': 'error', 'message': 'Gagal terhubung ke server.'};
    }
  }

  // 3. GET LAPORAN HARIAN API
  static Future<Map<String, dynamic>> getLaporan() async {
    try {
      final headers = await _getHeaders();
      final response = await http.get(
        Uri.parse('$baseUrl/laporan'),
        headers: headers,
      );
      return json.decode(response.body);
    } catch (e) {
      return {'status': 'error', 'message': 'Gagal mengambil data laporan.'};
    }
  }

  // 4. POST LAPORAN HARIAN API (Multipart)
  static Future<Map<String, dynamic>> storeLaporan({
    required String tanggal,
    required String kegiatan,
    String? catatan,
    String? filePath,
    Uint8List? fileBytes,
  }) async {
    try {
      final token = await getToken();
      final uri = Uri.parse('$baseUrl/laporan');
      final request = http.MultipartRequest('POST', uri);

      // Headers
      request.headers['Accept'] = 'application/json';
      if (token != null) {
        request.headers['Authorization'] = 'Bearer $token';
      }

      // Fields
      request.fields['tanggal'] = tanggal;
      request.fields['kegiatan'] = kegiatan;
      if (catatan != null) {
        request.fields['catatan'] = catatan;
      }

      // File
      if (fileBytes != null) {
        request.files.add(http.MultipartFile.fromBytes(
          'foto',
          fileBytes,
          filename: 'upload.jpg',
          contentType: MediaType('image', 'jpeg'),
        ));
      } else if (filePath != null) {
        request.files.add(await http.MultipartFile.fromPath(
          'foto',
          filePath,
          contentType: MediaType('image', 'jpeg'),
        ));
      }

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      return json.decode(response.body);
    } catch (e) {
      return {'status': 'error', 'message': 'Gagal mengirim laporan: $e'};
    }
  }

  // 5. GET ABSENSI STATUS & HISTORY
  static Future<Map<String, dynamic>> getAbsensi() async {
    try {
      final headers = await _getHeaders();
      final response = await http.get(
        Uri.parse('$baseUrl/absensi'),
        headers: headers,
      );
      return json.decode(response.body);
    } catch (e) {
      return {'status': 'error', 'message': 'Gagal mengambil data absensi.'};
    }
  }

  // 6. POST ABSEN MASUK (Multipart)
  static Future<Map<String, dynamic>> absenMasuk({
    required String keterangan,
    String? filePath,
    Uint8List? fileBytes,
    String? lokasi,
  }) async {
    try {
      final token = await getToken();
      final uri = Uri.parse('$baseUrl/absensi/masuk');
      final request = http.MultipartRequest('POST', uri);

      request.headers['Accept'] = 'application/json';
      if (token != null) {
        request.headers['Authorization'] = 'Bearer $token';
      }

      request.fields['keterangan'] = keterangan;
      if (lokasi != null) {
        request.fields['lokasi_masuk'] = lokasi;
      }

      if (fileBytes != null) {
        request.files.add(http.MultipartFile.fromBytes(
          'foto',
          fileBytes,
          filename: 'upload.jpg',
          contentType: MediaType('image', 'jpeg'),
        ));
      } else if (filePath != null) {
        request.files.add(await http.MultipartFile.fromPath(
          'foto',
          filePath,
          contentType: MediaType('image', 'jpeg'),
        ));
      }

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      return json.decode(response.body);
    } catch (e) {
      return {'status': 'error', 'message': 'Gagal absen masuk: $e'};
    }
  }

  // 7. POST ABSEN PULANG (Multipart)
  static Future<Map<String, dynamic>> absenPulang({
    required int absensiId,
    String? filePath,
    Uint8List? fileBytes,
    String? lokasi,
  }) async {
    try {
      final token = await getToken();
      final uri = Uri.parse('$baseUrl/absensi/pulang/$absensiId');
      final request = http.MultipartRequest('POST', uri); // Laravel accepts POST with file upload even for updates

      request.headers['Accept'] = 'application/json';
      if (token != null) {
        request.headers['Authorization'] = 'Bearer $token';
      }

      if (lokasi != null) {
        request.fields['lokasi_keluar'] = lokasi;
      }

      if (fileBytes != null) {
        request.files.add(http.MultipartFile.fromBytes(
          'foto',
          fileBytes,
          filename: 'upload.jpg',
          contentType: MediaType('image', 'jpeg'),
        ));
      } else if (filePath != null) {
        request.files.add(await http.MultipartFile.fromPath(
          'foto',
          filePath,
          contentType: MediaType('image', 'jpeg'),
        ));
      }

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      return json.decode(response.body);
    } catch (e) {
      return {'status': 'error', 'message': 'Gagal absen pulang: $e'};
    }
  }

  // 7b. POST SCAN QR ABSENSI
  static Future<Map<String, dynamic>> scanQrAbsensi({
    required String qrToken,
    String? tipe,
    String? keterangan,
    String? lokasi,
    String? filePath,
    Uint8List? fileBytes,
  }) async {
    try {
      final token = await getToken();
      final uri = Uri.parse('$baseUrl/absensi/scan-qr');
      final request = http.MultipartRequest('POST', uri);

      request.headers['Accept'] = 'application/json';
      if (token != null) {
        request.headers['Authorization'] = 'Bearer $token';
      }

      request.fields['qr_token'] = qrToken;
      if (tipe != null && tipe.isNotEmpty) {
        request.fields['tipe'] = tipe;
      }
      if (keterangan != null && keterangan.isNotEmpty) {
        request.fields['keterangan'] = keterangan;
      }
      if (lokasi != null && lokasi.isNotEmpty) {
        request.fields['lokasi'] = lokasi;
      }

      if (fileBytes != null) {
        request.files.add(http.MultipartFile.fromBytes(
          'foto',
          fileBytes,
          filename: 'qr_selfie.jpg',
          contentType: MediaType('image', 'jpeg'),
        ));
      } else if (filePath != null) {
        request.files.add(await http.MultipartFile.fromPath(
          'foto',
          filePath,
          contentType: MediaType('image', 'jpeg'),
        ));
      }

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      return json.decode(response.body);
    } catch (e) {
      return {'status': 'error', 'message': 'Gagal melakukan absensi QR: $e'};
    }
  }

  // 8. GET SERTIFIKAT API
  static Future<Map<String, dynamic>> getSertifikat() async {
    try {
      final headers = await _getHeaders();
      final response = await http.get(
        Uri.parse('$baseUrl/sertifikat'),
        headers: headers,
      );
      return json.decode(response.body);
    } catch (e) {
      return {'status': 'error', 'message': 'Gagal mengambil data sertifikat.'};
    }
  }

  // 9. POST AJUKAN SERTIFIKAT API
  static Future<Map<String, dynamic>> ajukanSertifikat() async {
    try {
      final headers = await _getHeaders();
      final response = await http.post(
        Uri.parse('$baseUrl/sertifikat/ajukan'),
        headers: headers,
      );
      return json.decode(response.body);
    } catch (e) {
      return {'status': 'error', 'message': 'Gagal mengajukan sertifikat.'};
    }
  }

  // ==========================================
  // 👨‍🏫 PEMBIMBING (MENTOR) API METHODS
  // ==========================================

  // A. Get Pembimbing Dashboard Data
  static Future<Map<String, dynamic>> getPembimbingDashboard() async {
    try {
      final headers = await _getHeaders();
      final response = await http.get(
        Uri.parse('$baseUrl/pembimbing/dashboard'),
        headers: headers,
      );
      return json.decode(response.body);
    } catch (e) {
      return {'status': 'error', 'message': 'Gagal mengambil data dashboard pembimbing.'};
    }
  }

  // B. Get Laporan Mahasiswa Bimbingan
  static Future<Map<String, dynamic>> getLaporanMahasiswa(int studentId) async {
    try {
      final headers = await _getHeaders();
      final response = await http.get(
        Uri.parse('$baseUrl/pembimbing/mahasiswa/$studentId/laporan'),
        headers: headers,
      );
      return json.decode(response.body);
    } catch (e) {
      return {'status': 'error', 'message': 'Gagal mengambil laporan mahasiswa.'};
    }
  }

  // C. Approve Laporan Harian
  static Future<Map<String, dynamic>> approveLaporan(int reportId, {String? catatan}) async {
    try {
      final headers = await _getHeaders();
      final response = await http.post(
        Uri.parse('$baseUrl/pembimbing/laporan/$reportId/approve'),
        headers: {
          ...headers,
          'Content-Type': 'application/json',
        },
        body: json.encode({'catatan': catatan}),
      );
      return json.decode(response.body);
    } catch (e) {
      return {'status': 'error', 'message': 'Gagal menyetujui laporan.'};
    }
  }

  // D. Reject Laporan Harian
  static Future<Map<String, dynamic>> rejectLaporan(int reportId, {String? catatan}) async {
    try {
      final headers = await _getHeaders();
      final response = await http.post(
        Uri.parse('$baseUrl/pembimbing/laporan/$reportId/reject'),
        headers: {
          ...headers,
          'Content-Type': 'application/json',
        },
        body: json.encode({'catatan': catatan}),
      );
      return json.decode(response.body);
    } catch (e) {
      return {'status': 'error', 'message': 'Gagal menolak laporan.'};
    }
  }

  // E. Get Monitoring Absensi
  static Future<Map<String, dynamic>> getMonitoringAbsensi() async {
    try {
      final headers = await _getHeaders();
      final response = await http.get(
        Uri.parse('$baseUrl/pembimbing/monitoring-absensi'),
        headers: headers,
      );
      return json.decode(response.body);
    } catch (e) {
      return {'status': 'error', 'message': 'Gagal mengambil data monitoring absensi.'};
    }
  }

  // F. Get Detail Absensi Mahasiswa
  static Future<Map<String, dynamic>> getAbsensiDetailMahasiswa(int studentId) async {
    try {
      final headers = await _getHeaders();
      final response = await http.get(
        Uri.parse('$baseUrl/pembimbing/absensi/detail/$studentId'),
        headers: headers,
      );
      return json.decode(response.body);
    } catch (e) {
      return {'status': 'error', 'message': 'Gagal mengambil riwayat absensi mahasiswa.'};
    }
  }

  // G. Update Profile API
  static Future<Map<String, dynamic>> updateProfile({
    required String name,
    required String email,
    String? nim,
    String? noTelp,
  }) async {
    try {
      final headers = await _getHeaders();
      final response = await http.post(
        Uri.parse('$baseUrl/update-profile'),
        headers: headers,
        body: json.encode({
          'name': name,
          'email': email,
          'nim': nim,
          'no_telp': noTelp,
        }),
      );

      final data = json.decode(response.body);
      if (response.statusCode == 200 && data['status'] == 'success') {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('user', json.encode(data['data']));
      }
      return data;
    } catch (e) {
      return {'status': 'error', 'message': 'Gagal memperbarui profil: $e'};
    }
  }

  // H. Change Password API
  static Future<Map<String, dynamic>> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    try {
      final headers = await _getHeaders();
      final response = await http.post(
        Uri.parse('$baseUrl/change-password'),
        headers: headers,
        body: json.encode({
          'old_password': oldPassword,
          'new_password': newPassword,
        }),
      );
      return json.decode(response.body);
    } catch (e) {
      return {'status': 'error', 'message': 'Gagal mengubah password: $e'};
    }
  }

  // =========================================================
  // PEMBIMBING LAPANGAN API
  // =========================================================

  static Future<Map<String, dynamic>> getPembimbingLapanganDashboard() async {
    try {
      final headers = await _getHeaders();
      final response = await http.get(
        Uri.parse('$baseUrl/pembimbing-lapangan/dashboard'),
        headers: headers,
      );
      return json.decode(response.body);
    } catch (e) {
      return {'status': 'error', 'message': 'Gagal mengambil data dashboard: $e'};
    }
  }

  static Future<Map<String, dynamic>> getPembimbingLapanganSiswa() async {
    try {
      final headers = await _getHeaders();
      final response = await http.get(
        Uri.parse('$baseUrl/pembimbing-lapangan/siswa'),
        headers: headers,
      );
      return json.decode(response.body);
    } catch (e) {
      return {'status': 'error', 'message': 'Gagal mengambil data siswa: $e'};
    }
  }

  static Future<Map<String, dynamic>> getPembimbingLapanganIzin() async {
    try {
      final headers = await _getHeaders();
      final response = await http.get(
        Uri.parse('$baseUrl/pembimbing-lapangan/izin'),
        headers: headers,
      );
      return json.decode(response.body);
    } catch (e) {
      return {'status': 'error', 'message': 'Gagal mengambil data izin: $e'};
    }
  }

  static Future<Map<String, dynamic>> approveIzinLapangan(int id) async {
    try {
      final headers = await _getHeaders();
      final response = await http.post(
        Uri.parse('$baseUrl/pembimbing-lapangan/izin/$id/approve'),
        headers: headers,
      );
      return json.decode(response.body);
    } catch (e) {
      return {'status': 'error', 'message': 'Gagal menyetujui izin: $e'};
    }
  }

  static Future<Map<String, dynamic>> rejectIzinLapangan(
      int id, String alasan) async {
    try {
      final headers = await _getHeaders();
      final response = await http.post(
        Uri.parse('$baseUrl/pembimbing-lapangan/izin/$id/reject'),
        headers: headers,
        body: json.encode({
          'alasan': alasan,
          'keterangan_penolakan': alasan,
        }),
      );
      return json.decode(response.body);
    } catch (e) {
      return {'status': 'error', 'message': 'Gagal menolak izin: $e'};
    }
  }

  static Future<Map<String, dynamic>> getPembimbingLapanganLaporan() async {
    try {
      final headers = await _getHeaders();
      final response = await http.get(
        Uri.parse('$baseUrl/pembimbing-lapangan/laporan'),
        headers: headers,
      );
      return json.decode(response.body);
    } catch (e) {
      return {'status': 'error', 'message': 'Gagal mengambil data laporan: $e'};
    }
  }

  static Future<Map<String, dynamic>> getPembimbingLapanganQrToken() async {
    try {
      final headers = await _getHeaders();
      final response = await http.get(
        Uri.parse('$baseUrl/pembimbing-lapangan/qr-token'),
        headers: headers,
      );
      return json.decode(response.body);
    } catch (e) {
      return {'status': 'error', 'message': 'Gagal memuat QR Presensi: $e'};
    }
  }

  static Future<Map<String, dynamic>> getPembimbingLapanganAbsensi() async {
    try {
      final headers = await _getHeaders();
      final response = await http.get(
        Uri.parse('$baseUrl/pembimbing-lapangan/absensi'),
        headers: headers,
      );
      return json.decode(response.body);
    } catch (e) {
      return {'status': 'error', 'message': 'Gagal mengambil rekap absensi: $e'};
    }
  }

  static Future<Map<String, dynamic>> approveSertifikatLapangan(int id) async {
    try {
      final headers = await _getHeaders();
      final response = await http.post(
        Uri.parse('$baseUrl/pembimbing-lapangan/sertifikat/$id/approve'),
        headers: headers,
      );
      return json.decode(response.body);
    } catch (e) {
      return {'status': 'error', 'message': 'Gagal menyetujui sertifikat: $e'};
    }
  }

  // =========================================================
  // ORANG TUA API
  // =========================================================

  static Future<Map<String, dynamic>> getOrangTuaDashboard() async {
    try {
      final headers = await _getHeaders();
      final response = await http.get(
        Uri.parse('$baseUrl/orang-tua/dashboard'),
        headers: headers,
      );
      return json.decode(response.body);
    } catch (e) {
      return {'status': 'error', 'message': 'Gagal mengambil data dashboard: $e'};
    }
  }

  static Future<Map<String, dynamic>> getOrangTuaAbsensi() async {
    try {
      final headers = await _getHeaders();
      final response = await http.get(
        Uri.parse('$baseUrl/orang-tua/absensi'),
        headers: headers,
      );
      return json.decode(response.body);
    } catch (e) {
      return {'status': 'error', 'message': 'Gagal mengambil absensi anak: $e'};
    }
  }

  static Future<Map<String, dynamic>> getOrangTuaLaporan() async {
    try {
      final headers = await _getHeaders();
      final response = await http.get(
        Uri.parse('$baseUrl/orang-tua/laporan'),
        headers: headers,
      );
      return json.decode(response.body);
    } catch (e) {
      return {'status': 'error', 'message': 'Gagal mengambil laporan anak: $e'};
    }
  }

  static Future<Map<String, dynamic>> getOrangTuaProfilAnak() async {
    try {
      final headers = await _getHeaders();
      final response = await http.get(
        Uri.parse('$baseUrl/orang-tua/profil-anak'),
        headers: headers,
      );
      return json.decode(response.body);
    } catch (e) {
      return {'status': 'error', 'message': 'Gagal mengambil profil anak: $e'};
    }
  }

  // =========================================================
  // SISWA - AJUKAN IZIN / SAKIT API
  // =========================================================

  static Future<Map<String, dynamic>> ajukanIzin({
    required String status,
    required String keterangan,
    required String filePath,
    Uint8List? fileBytes,
    String? fileName,
  }) async {
    try {
      final token = await getToken();
      final uri = Uri.parse('$baseUrl/absensi/izin');
      final request = http.MultipartRequest('POST', uri);
      request.headers['Authorization'] = 'Bearer $token';
      request.headers['Accept'] = 'application/json';
      request.fields['status'] = status;
      request.fields['keterangan'] = keterangan;

      if (fileBytes != null && fileName != null) {
        final ext = fileName.split('.').last.toLowerCase();
        final mime = ext == 'pdf' ? 'application/pdf' : 'image/$ext';
        final parts = mime.split('/');
        request.files.add(http.MultipartFile.fromBytes(
          'foto_bukti',
          fileBytes,
          filename: fileName,
          contentType: MediaType(parts[0], parts[1]),
        ));
      } else if (filePath.isNotEmpty) {
        request.files.add(await http.MultipartFile.fromPath(
          'foto_bukti',
          filePath,
        ));
      }

      final streamedResponse = await request.send();
      final response = await http.Response.fromStream(streamedResponse);
      return json.decode(response.body);
    } catch (e) {
      return {'status': 'error', 'message': 'Gagal mengajukan izin: $e'};
    }
  }

  // =========================================================
  // CHAT API (SISWA <-> PEMBIMBING LAPANGAN)
  // =========================================================

  static Future<Map<String, dynamic>> getPembimbingLapanganChatContacts() async {
    try {
      final headers = await _getHeaders();
      final response = await http.get(
        Uri.parse('$baseUrl/pembimbing-lapangan/chat-contacts'),
        headers: headers,
      );
      return json.decode(response.body);
    } catch (e) {
      return {'status': 'error', 'message': 'Gagal memuat kontak chat: $e'};
    }
  }

  static Future<Map<String, dynamic>> getSiswaMentor() async {
    try {
      final headers = await _getHeaders();
      final response = await http.get(
        Uri.parse('$baseUrl/chat/mentor'),
        headers: headers,
      );
      return json.decode(response.body);
    } catch (e) {
      return {'status': 'error', 'message': 'Gagal memuat data pembimbing lapangan: $e'};
    }
  }

  static Future<Map<String, dynamic>> getChatMessages(int partnerId) async {
    try {
      final headers = await _getHeaders();
      final response = await http.get(
        Uri.parse('$baseUrl/chat/messages/$partnerId'),
        headers: headers,
      );
      return json.decode(response.body);
    } catch (e) {
      return {'status': 'error', 'message': 'Gagal memuat pesan: $e'};
    }
  }

  static Future<Map<String, dynamic>> sendChatMessage({
    required int receiverId,
    required String message,
  }) async {
    try {
      final headers = await _getHeaders();
      final response = await http.post(
        Uri.parse('$baseUrl/chat/send'),
        headers: headers,
        body: json.encode({
          'receiver_id': receiverId,
          'message': message,
        }),
      );
      return json.decode(response.body);
    } catch (e) {
      return {'status': 'error', 'message': 'Gagal mengirim pesan: $e'};
    }
  }
}
