# Ngangkot Penumpang

- Saat pengembangan, jalankan `php artisan serve` di repo web. Di sini jalankan `flutter pub get` lalu `flutter run -d chrome`. Flutter debug di localhost mengakses `http://127.0.0.1:8000/api`.
- Perangkat Android dan versi rilis memakai `https://ngangkot.sikc.my.id/api`. Untuk Chrome yang mengakses hosting gunakan `flutter run -d chrome --dart-define=API_BASE_URL=https://ngangkot.sikc.my.id/api`.
- Untuk APK bertanda tangan, lengkapi `android/key.properties` dari contoh lokal, lalu jalankan `bash scripts/build-release.sh`. Hasilnya ada di `build/releases/ngangkot.apk`. Simpan kunci rilis di luar repo dan daftarkan SHA-1 di Google Cloud.

[Panduan rilis kedua aplikasi, konfigurasi Maps, dan pemasangan APK di VPS](https://github.com/belvaedria/ngangkot/blob/main/docs/RILIS.md)
