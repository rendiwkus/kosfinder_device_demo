# KosFinder Device Demo

Project Flutter untuk Worksheet 10: Advanced Mobile Features & Device Integration.

## Fitur Wajib
- Kamera / Galeri dengan image_picker
- GPS dengan permission handling
- Penyimpanan draft lokal (SharedPreferences + Documents directory)
- Error handling untuk permission denied/GPS off

## Fitur Pengayaan (Opsional)
- Upload ke Supabase Storage dengan anonymous sign-in
- Sensor accelerometer demo

## Struktur Project
```
lib/
├── main.dart                # Entry point app
├── cloud_config.dart       # Config Supabase
├── pages/
│   ├── device_demo_page.dart # Halaman utama
│   └── sensor_demo_page.dart # Demo accelerometer
└── services/
    ├── draft_repository.dart      # Local storage
    ├── device_location_service.dart # GPS service
    └── photo_upload_service.dart   # Supabase upload
```

## Build & Run

### Mode Lokal (tanpa Supabase)
```bash
flutter run
```

### Mode Cloud (dengan Supabase)
```bash
flutter run --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co \
  --dart-define=SUPABASE_PUBLISHABLE_KEY=YOUR_PUBLISHABLE_KEY
```

## Testing
```bash
flutter analyze
flutter test
```

## Permission
### Android
- ACCESS_FINE_LOCATION
- ACCESS_COARSE_LOCATION
- INTERNET

### iOS
- NSCameraUsageDescription
- NSPhotoLibraryUsageDescription  
- NSLocationWhenInUseUsageDescription
- NSMotionUsageDescription

## Screenshot Bukti
1. Halaman utama dengan mode lokal
2. Foto dari kamera/galeri
3. Koordinat GPS berhasil/ditolak
4. Draft dipulihkan setelah app restart
5. (Opsional) Upload ke Supabase
6. (Opsional) Sensor accelerometer

---
**Nama:** Rendi Wija Kusuma  
**NIM:** 2415051045  
**Kelas:** PTI 5B  
**Tanggal:** 3 Desember 2026
