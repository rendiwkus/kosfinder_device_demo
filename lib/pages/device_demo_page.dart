import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../services/device_location_service.dart';
import '../services/draft_repository.dart';
import '../services/photo_upload_service.dart';
import 'sensor_demo_page.dart';

class DeviceDemoPage extends StatefulWidget {
  const DeviceDemoPage({super.key});

  @override
  State<DeviceDemoPage> createState() => _DeviceDemoPageState();
}

class _DeviceDemoPageState extends State<DeviceDemoPage> {
  final _nameController = TextEditingController();
  final _picker = ImagePicker();
  final _drafts = DraftRepository();
  final _location = DeviceLocationService();
  final _uploader = PhotoUploadService();

  String? _photoPath;
  String? _storagePath;
  String? _publicUrl;
  double? _latitude;
  double? _longitude;
  String? _locationMessage;
  bool _locationDenied = false;
  bool _busy = false;
  bool _draftRestored = false;

  @override
  void initState() {
    super.initState();
    _restoreLocalDraft();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _notice(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _setBusy(bool value) {
    if (!mounted) return;
    setState(() => _busy = value);
  }

  Future<void> _restoreLocalDraft() async {
    try {
      final draft = await _drafts.load();
      await _recoverInterruptedPicker();
      if (!mounted) return;
      setState(() {
        _nameController.text = draft['name'] as String? ?? '';
        _photoPath = draft['photoPath'] as String?;
        _storagePath = draft['storagePath'] as String?;
        _publicUrl = draft['publicUrl'] as String?;
        final lat = draft['latitude'];
        final lng = draft['longitude'];
        _latitude = lat is num ? lat.toDouble() : null;
        _longitude = lng is num ? lng.toDouble() : null;
        _draftRestored = draft.isNotEmpty;
      });
    } catch (error) {
      _notice('Draft lokal belum dapat dibaca: $error');
    }
  }

  /// Android dapat mematikan proses saat kamera aktif; image_picker
  /// menyimpan hasilnya sebagai lost data yang harus dipulihkan manual.
  Future<void> _recoverInterruptedPicker() async {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    try {
      final lost = await _picker.retrieveLostData();
      if (lost.isEmpty) return;
      final files = lost.files;
      if (files != null && files.isNotEmpty) {
        await _acceptPhoto(files.first);
        _notice('Foto dari kamera/galeri yang terputus berhasil dipulihkan.');
      } else if (lost.exception != null) {
        _notice('Pemulihan foto gagal: ${lost.exception}');
      }
    } catch (_) {
      // Tidak ada data hilang; abaikan.
    }
  }

  Future<void> _choosePhoto(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (picked == null) return;
      await _acceptPhoto(picked);
    } catch (error) {
      _notice('Gagal mengambil foto: $error');
    }
  }

  Future<void> _acceptPhoto(XFile picked) async {
    _setBusy(true);
    try {
      final path = await _drafts.savePermanentPhoto(picked);
      if (!mounted) return;
      setState(() {
        _photoPath = path;
        _storagePath = null;
        _publicUrl = null;
      });
      _notice('Foto tersimpan di dokumen aplikasi.');
    } on FormatException catch (error) {
      _notice(error.message);
    } catch (error) {
      _notice('Foto gagal disimpan: $error');
    } finally {
      _setBusy(false);
    }
  }

  Future<void> _readLocation() async {
    _setBusy(true);
    try {
      final position = await _location.getPosition();
      if (!mounted) return;
      setState(() {
        _latitude = position.latitude;
        _longitude = position.longitude;
        _locationDenied = false;
        _locationMessage = null;
      });
      _notice('Lokasi berhasil dibaca.');
    } on LocationFailure catch (error) {
      if (!mounted) return;
      setState(() {
        _locationDenied = true;
        _locationMessage = error.message;
      });
      _notice(error.message);
    } catch (error) {
      _notice('Lokasi tidak dapat dibaca: $error');
    } finally {
      _setBusy(false);
    }
  }

  Future<void> _saveDraft() async {
    _setBusy(true);
    try {
      await _drafts.save({
        'name': _nameController.text.trim(),
        'photoPath': _photoPath,
        'latitude': _latitude,
        'longitude': _longitude,
        'storagePath': _storagePath,
        'publicUrl': _publicUrl,
        'savedAt': DateTime.now().toIso8601String(),
      });
      if (!mounted) return;
      setState(() => _draftRestored = true);
      _notice('Draft berhasil disimpan di perangkat.');
    } catch (error) {
      _notice('Draft gagal disimpan: $error');
    } finally {
      _setBusy(false);
    }
  }

  Future<void> _deleteDraft() async {
    await _drafts.clear();
    if (!mounted) return;
    setState(() {
      _nameController.clear();
      _photoPath = null;
      _storagePath = null;
      _publicUrl = null;
      _latitude = null;
      _longitude = null;
      _locationDenied = false;
      _locationMessage = null;
      _draftRestored = false;
    });
    _notice('Draft lokal dihapus.');
  }

  Future<void> _uploadToCloud() async {
    final path = _photoPath;
    if (path == null) {
      _notice('Ambil foto terlebih dahulu sebelum mengunggah.');
      return;
    }
    _setBusy(true);
    try {
      final result = await _uploader.upload(File(path));
      if (!mounted) return;
      setState(() {
        _storagePath = result.storagePath;
        _publicUrl = result.publicUrl;
      });
      await _saveDraft();
      _notice('Foto terunggah ke Supabase Storage.');
    } catch (error) {
      _notice('Unggah gagal: $error');
    } finally {
      _setBusy(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final coordinates = (_latitude != null && _longitude != null)
        ? '${_latitude!.toStringAsFixed(6)}, ${_longitude!.toStringAsFixed(6)}'
        : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('KosFinder · Device Demo'),
        actions: [
          IconButton(
            tooltip: 'Demo sensor',
            icon: const Icon(Icons.sensors),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const SensorDemoPage()),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_busy) const LinearProgressIndicator(),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('1. Data Kos', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  TextField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Nama kos',
                      hintText: 'Contoh: Kos Melati Singaraja',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('2. Kamera / Galeri',
                      style: theme.textTheme.titleMedium),
                  const SizedBox(height: 12),
                  if (_photoPath != null &&
                      File(_photoPath!).existsSync()) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.file(
                        File(_photoPath!),
                        height: 200,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _photoPath!,
                      style: theme.textTheme.bodySmall,
                    ),
                  ] else
                    Text(
                      'Belum ada foto.',
                      style: theme.textTheme.bodyMedium,
                    ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 12,
                    children: [
                      FilledButton.icon(
                        onPressed: _busy
                            ? null
                            : () => _choosePhoto(ImageSource.camera),
                        icon: const Icon(Icons.photo_camera),
                        label: const Text('Kamera'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _busy
                            ? null
                            : () => _choosePhoto(ImageSource.gallery),
                        icon: const Icon(Icons.photo_library),
                        label: const Text('Galeri'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('3. Lokasi GPS', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Text(coordinates ?? 'Lokasi belum dibaca.'),
                  if (_locationMessage != null) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.errorContainer,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        _locationMessage!,
                        style: TextStyle(
                          color: theme.colorScheme.onErrorContainer,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _locationDenied
                          ? () => _location.openAppSettings()
                          : null,
                      child: const Text('Buka Settings izin aplikasi'),
                    ),
                  ],
                  const SizedBox(height: 8),
                  FilledButton.tonalIcon(
                    onPressed: _busy ? null : _readLocation,
                    icon: const Icon(Icons.my_location),
                    label: const Text('Baca Lokasi'),
                  ),
                ],
              ),
            ),
          ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('4. Draft Lokal', style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  Text(
                    _draftRestored
                        ? 'Draft tersimpan di perangkat ini.'
                        : 'Belum ada draft tersimpan.',
                  ),
                  if (_storagePath != null) ...[
                    const SizedBox(height: 8),
                    Text('Supabase: $_storagePath'),
                  ],
                  if (_publicUrl != null) ...[
                    const SizedBox(height: 4),
                    Text('URL: $_publicUrl'),
                  ],
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      FilledButton.icon(
                        onPressed: _busy ? null : _saveDraft,
                        icon: const Icon(Icons.save),
                        label: const Text('Simpan Draft'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _busy ? null : _deleteDraft,
                        icon: const Icon(Icons.delete_outline),
                        label: const Text('Hapus Draft'),
                      ),
                      if (_uploader.isConfigured)
                        FilledButton.tonalIcon(
                          onPressed: _busy ? null : _uploadToCloud,
                          icon: const Icon(Icons.cloud_upload),
                          label: const Text('Unggah ke Supabase'),
                        ),
                    ],
                  ),
                  if (!_uploader.isConfigured) ...[
                    const SizedBox(height: 8),
                    Text(
                      'Unggah Supabase opsional dan nonaktif pada build ini.',
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
