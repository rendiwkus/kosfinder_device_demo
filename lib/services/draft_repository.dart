import 'dart:convert';
import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Demo ini hanya menyimpan satu draft pada SATU perangkat.
/// Tidak memerlukan login, tabel database, maupun Worksheet 9.
class DraftRepository {
  static const _draftKey = 'kosfinder_device_demo_draft_v1';

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  Future<Map<String, dynamic>> load() async {
    final prefs = await _prefs;
    final raw = prefs.getString(_draftKey);
    if (raw == null) return <String, dynamic>{};
    final decoded = jsonDecode(raw);
    return decoded is Map<String, dynamic> ? decoded : <String, dynamic>{};
  }

  Future<void> save(Map<String, dynamic> draft) async {
    final prefs = await _prefs;
    await prefs.setString(_draftKey, jsonEncode(draft));
  }

  Future<void> clear() async {
    final prefs = await _prefs;
    await prefs.remove(_draftKey);
  }

  /// Menyalin foto dari cache sementara image_picker ke folder dokumen aplikasi
  /// agar path tetap valid setelah aplikasi ditutup.
  Future<String> savePermanentPhoto(XFile selected) async {
    final ext = selected.name.split('.').last.toLowerCase();
    if (!{'jpg', 'jpeg', 'png'}.contains(ext)) {
      throw const FormatException('Foto harus berupa JPG/JPEG/PNG.');
    }
    if (await selected.length() > 5 * 1024 * 1024) {
      throw const FormatException('Ukuran foto maksimal 5 MB.');
    }

    final root = await getApplicationDocumentsDirectory();
    final folder = Directory('${root.path}/kosfinder_photos');
    await folder.create(recursive: true);
    final output = File(
      '${folder.path}/${DateTime.now().microsecondsSinceEpoch}.$ext',
    );
    await selected.saveTo(output.path);
    return output.path;
  }
}
