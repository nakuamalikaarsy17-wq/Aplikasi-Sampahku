# SampahKu Mobile

Aplikasi Flutter Android untuk akun masyarakat dan admin SampahKu. Autentikasi
menggunakan sesi PHP yang sama dengan web; permintaan mobile mempertahankan
cookie sesi dan mengirim token CSRF untuk operasi yang mengubah data.

## Konfigurasi API

Base URL bawaan untuk Android Emulator adalah `http://10.0.2.2:8000/api`.
Ganti saat menjalankan Flutter bila server berjalan pada alamat atau port lain:

```powershell
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api
```

Server PHP pada komputer host harus menerima koneksi dari emulator. Dari folder
proyek web, jalankan:

```powershell
php -S 0.0.0.0:8000 -t .
```

Gunakan `10.0.2.2` hanya untuk Android Emulator standar. Untuk perangkat fisik,
gunakan alamat IP LAN komputer host, misalnya `http://192.168.1.10:8000/api`.
Pastikan MySQL dan database SampahKu sudah berjalan.

## Menjalankan pada emulator yang sudah tersedia

Jangan membuat atau memasang emulator/SDK baru. Dari terminal VS Code:

```powershell
cd flutter_application_1
flutter devices
flutter pub get
flutter run -d emulator-5554 --dart-define=API_BASE_URL=http://10.0.2.2:8000/api
```

Gunakan ID yang benar-benar ditampilkan oleh `flutter devices` jika berbeda.

## Fitur yang terhubung

- Login, daftar masyarakat, sesi, dan logout.
- Dashboard masyarakat, pengajuan setoran antar/jemput, status setoran, saldo,
  dan riwayat penarikan.
- Tarif kategori diambil dari `waste_types`; nilai dihitung sebagai berat
  dikalikan harga per kg dan dikreditkan setelah admin memverifikasi berat akhir.
- Admin dapat mengatur titik antar, membuka lokasi setoran di Google Maps,
  mengatur tahapan penjemputan/kedatangan, dan menyelesaikan setoran.
- Pengajuan penarikan bank/e-wallet dengan validasi saldo server.
- Chat masyarakat-admin dengan pembaruan pesan berkala.
- Dashboard admin, persetujuan penarikan, inbox chat, dan daftar masyarakat.

## Database dan lokasi

Untuk database yang sudah ada, jalankan satu kali
`database/migrations/20261122_waste_collection_workflow.sql` setelah migrasi chat
jika belum diterapkan. Skema baru juga tersedia di
`database/sampahku_schema.sql`. Migrasi menambah lokasi pengumpulan serta alamat,
koordinat, jadwal, dan tahapan verifikasi pada transaksi.

Titik antar belum diisi otomatis karena proyek web hanya menampilkan alamat
Bandar Lampung sebagai contoh, bukan lokasi cabang terverifikasi. Admin harus
menambahkan nama, alamat, dan koordinat nyata melalui menu **Setoran → Titik
pengumpulan** sebelum masyarakat dapat memilih metode antar.

Peta dibuka melalui Google Maps URL menggunakan paket `url_launcher` (tidak
memerlukan Google Maps API key atau SDK peta tertanam). Untuk jemput, masyarakat
memasukkan alamat dan koordinat yang dipilih di Google Maps; admin dapat membuka
titik yang sama untuk verifikasi.

Paket tambahan Flutter: `url_launcher` untuk membuka Google Maps. HTTP/session
menggunakan `dart:io` `HttpClient`, dan state memakai Flutter `StatefulWidget`
tanpa paket state-management tambahan.
