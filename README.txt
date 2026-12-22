SAMPAHKU — BANK SAMPAH DIGITAL

CARA MENJALANKAN
1. Nyalakan MySQL dan impor database/sampahku_schema.sql.
2. Set SAMPAHKU_DB_HOST, SAMPAHKU_DB_PORT, SAMPAHKU_DB_NAME,
   SAMPAHKU_DB_USER, dan SAMPAHKU_DB_PASSWORD sesuai konfigurasi MySQL.
3. Jalankan Buka-SampahKu.bat (PHP harus tersedia pada PATH), atau jalankan
   `php -S 127.0.0.1:8000 -t .` dari folder proyek, lalu buka
   http://127.0.0.1:8000/login.php.

AUTENTIKASI DAN ROLE
- login.php, login_process.php, register.php, logout.php, dan check_auth.php menangani
  autentikasi sesi, pendaftaran masyarakat, logout POST dengan CSRF, dan pemeriksaan role.
- index.php hanya menerima role masyarakat. admin_dashboard.php dan endpoint admin
  memeriksa role dari database serta membatasi admin ke email SAMPAHKU_ADMIN_EMAIL
  (default admin.sampahku@gmail.com). Role tidak dapat dipilih pada form pendaftaran.
- Untuk membuat admin utama pertama, atur SAMPAHKU_ADMIN_EMAIL (opsional jika memakai
  default) serta SAMPAHKU_ADMIN_PASSWORD dengan password acak minimal 16 karakter pada
  environment server, lalu jalankan `php database/create_admin.php "Admin Utama"` sekali.
  Script hanya dapat berjalan lewat CLI, menyimpan password_hash(), dan menolak jika
  admin sudah ada. Jangan memasukkan kata sandi admin ke file SQL atau source control.
- Buka-SampahKu.bat menjalankan PHP development server lokal; jangan gunakan server
  bawaan PHP untuk deployment publik. Gunakan HTTPS dan konfigurasi sesi/database produksi.

FITUR YANG TERSEDIA
- Dashboard masyarakat, pengajuan setoran antar/jemput, tarif kategori,
  status setoran, saldo, penarikan, dan chat.
- Panel admin responsif menampilkan statistik, verifikasi setoran, persetujuan penarikan,
  dan daftar masyarakat. Persetujuan setoran menyimpan kredit ke wallet_entries.
- Pemindaian kategori sampah pada index.php masih simulasi. Pengajuan dan riwayat setoran
  untuk aplikasi Flutter tersimpan melalui API dan MySQL.
- Pesan langsung antara masyarakat dan admin tersimpan melalui API chat.
- Fitur penarikan saldo menggunakan API PHP/MySQL dan ledger wallet_entries. Status
  pending menahan saldo, status rejected mengembalikan saldo, dan admin dapat mengelola
  permintaan pada panel khusus. Transfer bank/e-wallet tetap perlu dilakukan pengelola;
  status sukses tidak dikirim otomatis oleh payment gateway.

API BACKEND
- api/wallet.php: saldo dan riwayat penarikan milik pengguna login.
- api/withdrawals.php: membuat permintaan penarikan.
- api/admin-withdrawals.php dan api/admin-withdrawal-status.php: daftar dan pemrosesan admin.
- api/admin-dashboard-data.php dan api/admin-transaction-status.php: ringkasan dashboard
  dan tahapan setoran; saldo dikreditkan satu kali setelah verifikasi berat akhir.
- api/collections.php dan api/admin-collection-points.php: pembuatan/riwayat setoran,
  tarif dan titik antar aktif, serta pengelolaan titik oleh admin.
- api/get_messages.php dan api/send_message.php: percakapan masyarakat-admin, inbox admin,
  status pesan dibaca, dan polling chat.
- Tabel chat_messages yang sudah ada dipakai kembali (tidak membuat tabel duplikat).
  Skema baru menyertakan is_read dan indeks percakapan. Untuk database lama, jalankan
  satu kali database/migrations/20261116_chat_read_status.sql sebelum memakai API chat.
- Untuk database lama, jalankan satu kali
  database/migrations/20261122_waste_collection_workflow.sql. Titik antar belum
  di-seed karena alamat contoh di index.php bukan lokasi cabang terverifikasi;
  admin menambahkan alamat dan koordinat nyata melalui aplikasi Flutter.
- Endpoint saldo/penarikan hanya untuk role masyarakat; endpoint admin memeriksa role
  database dan email admin yang dikonfigurasi.
- Setorkan saldo terverifikasi sebagai wallet_entries bertipe credit. Saldo dihitung dari
  jumlah credit dikurangi debit, bukan dari nilai demo pada browser.
- Variabel konfigurasi database: SAMPAHKU_DB_HOST, SAMPAHKU_DB_PORT, SAMPAHKU_DB_NAME,
  SAMPAHKU_DB_USER, SAMPAHKU_DB_PASSWORD. Default hanya untuk lingkungan lokal XAMPP.

APLIKASI ANDROID FLUTTER
- Source aplikasi berada di flutter_application_1/. Gunakan Flutter SDK dan emulator
  Android yang sudah tersedia; tidak perlu membuat atau memasang emulator/SDK baru.
- Jalankan PHP agar dapat dijangkau emulator:
  `php -S 0.0.0.0:8000 -t .`
- Dari terminal VS Code: `cd flutter_application_1`, `flutter devices`,
  `flutter pub get`, lalu `flutter run -d emulator-5554`.
- Base URL emulator bawaan adalah `http://10.0.2.2:8000/api`. Untuk menggantinya:
  `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000/api`
- Endpoint API auth mobile: api/auth.php, api/auth_login.php,
  api/auth_register.php, dan api/auth_logout.php. Endpoint ini memakai tabel users
  dan sesi PHP yang sama; tidak ada perubahan skema database. Aplikasi native
  mengirim cookie sesi dan token CSRF sehingga tidak memerlukan konfigurasi CORS.
- Peta menggunakan `url_launcher` untuk membuka Google Maps URL; tidak memerlukan
  Google Maps API key. HTTP memakai HttpClient dan state memakai Flutter bawaan.
