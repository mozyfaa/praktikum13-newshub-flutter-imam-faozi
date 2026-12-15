# NewsHub — Tugas Pertemuan 13 (Flutter REST API + Login & Register Multi Role)

Proyek aplikasi **NewsHub** berbasis **Flutter (Material 3)**, **PHP Native REST API (PDO)**, dan **MySQL 8.x** yang disusun berdasarkan **Modul 01–06 Pertemuan 13** serta panduan environment lokal.

## Identitas

- **Nama:** Imam Faozi
- **NIM:** 240112019
- **Program Studi:** Sistem Informasi (Semester 5)
- **Fakultas:** Fakultas Sains & Teknologi, Universitas Harapan Bangsa
- **Dosen Pengampu:** Dr. Ir. Purwono, S.Kom., M.Kom

## Struktur Proyek

```text
praktikum13_newshub/
├── .gitignore
├── README.md
├── backend/
│   ├── schema.sql                  # Skema database newshub_rbac (7 tabel + seed awal)
│   └── newshub_api/
│       ├── config.php              # Koneksi PDO MySQL (user terbatas newshub_app)
│       ├── helpers.php             # Helper JSON, validasi input, auth token, requireRole()
│       ├── index.php               # Router utama (?action=...) + header CORS localhost
│       ├── auth.php                # Register (force member), Login, Logout, Profile
│       ├── news.php                # CRUD Artikel & Kategori + penanganan FK 1217/1451 (409)
│       ├── interaction.php         # Komentar, Like/Dislike (reactions), Bookmark
│       └── admin.php               # Statistik dashboard, moderasi komentar, kelola member
└── newshub/
    ├── android/app/src/main/AndroidManifest.xml  # Izin INTERNET & usesCleartextTraffic
    ├── lib/
    │   ├── api.dart                # HTTP client, base URL adaptif (10.0.2.2 / localhost), token
    │   ├── ui.dart                 # Tema Material 3, NewsCard, NewsImage, LoadError, dialog
    │   ├── reader.dart             # ReaderPage (Beranda/Eksplorasi/Tersimpan), BasicDetail
    │   ├── auth.dart               # AuthPage (Login/Register) & ProfilePage (Edit/Logout)
    │   ├── admin.dart              # Dashboard, ManagePage, ArticleEditor, NameDialog
    │   ├── member.dart             # InteractiveDetail (Like/Dislike, Bookmark, Komentar)
    │   └── main.dart               # Entry point & NavigationBar dinamis sesuai role
    ├── test/
    │   └── widget_test.dart        # Unit & widget test API client serta navigasi multi-role
    └── pubspec.yaml                # Dart SDK ^3.13.5 & dependensi http ^1.7.0
```

## Pembagian Hak Akses (Multi-Role)

| Fitur | Guest | Member | Admin |
|---|---|---|---|
| Baca daftar berita, filter kategori, cari & detail | Ya | Ya | Ya (via kelola berita) |
| Register (`role` selalu ditetapkan `member` di server) | Ya | - | - |
| Login & Logout | Masuk | Ya | Ya |
| Edit nama profil sendiri | Tidak | Ya | Ya |
| Komentar & hapus komentar milik sendiri | Diarahkan login | Ya | Moderasi/hapus semua |
| Like / Dislike (1 reaksi per berita) & Bookmark | Diarahkan login | Ya | Tidak |
| Dashboard statistik, CRUD Berita & Kategori | Tidak | Tidak | Ya |
| Moderasi komentar & daftar/hapus Member | Tidak | Tidak | Ya |

## Skema Database & ERD (`newshub_rbac`)

```mermaid
erDiagram
    users ||--o{ sessions : "1:N (ON DELETE CASCADE)"
    users ||--o{ articles : "1:N author (ON DELETE RESTRICT)"
    categories ||--o{ articles : "1:N (ON DELETE RESTRICT)"
    users ||--o{ comments : "1:N (ON DELETE CASCADE)"
    articles ||--o{ comments : "1:N (ON DELETE CASCADE)"
    users ||--o{ reactions : "1:N (ON DELETE CASCADE)"
    articles ||--o{ reactions : "1:N (ON DELETE CASCADE)"
    users ||--o{ bookmarks : "1:N (ON DELETE CASCADE)"
    articles ||--o{ bookmarks : "1:N (ON DELETE CASCADE)"
```

- **Mengapa `reactions` dan `bookmarks` memakai composite primary key `(user_id, article_id)` tanpa ID `AUTO_INCREMENT`?**
  Karena secara aturan bisnis setiap member hanya boleh memiliki **maksimal satu** reaksi aktif (`like`/`dislike`) dan **satu** status simpan per artikel. Primary key gabungan menjamin integritas keunikan tersebut di level database dan memungkinkan operasi `INSERT ... ON DUPLICATE KEY UPDATE` untuk mengganti reaksi tanpa menduplikasi baris.
- **Perbedaan Autentikasi vs Otorisasi & Mengapa Menu Tersembunyi Saja Tidak Cukup:**
  Autentikasi memverifikasi *siapa* pengguna (login -> token sesi SHA-256), sedangkan otorisasi memeriksa *hak akses* (`requireRole($db, 'admin')` / `'member'`). Menyembunyikan menu di Flutter saja tidak aman karena siapa pun dapat memanggil API langsung lewat Postman/`curl`; validasi wajib dilakukan di sisi server PHP.

## Cara Menjalankan

### 1. Database MySQL
Pastikan layanan MySQL aktif (Laragon), lalu impor `backend/schema.sql`:

```powershell
$mysql = "D:\laragon\bin\mysql\mysql-8.0.30-winx64\bin\mysql.exe"
Get-Content "D:\Finish Tugas\Semester 5\Pemrograman Mobile\praktikum13_newshub\backend\schema.sql" -Raw | & $mysql -u root --default-character-set=utf8mb4
```

Akun demo lokal bawaan:
- **Admin:** `admin@example.com` / `NewsDemo2026!`
- **Member:** `member@example.com` / `NewsDemo2026!`

### 2. Backend PHP REST API
Folder `backend/newshub_api` telah disiapkan untuk Apache Laragon port 80 (`D:\laragon\www\newshub_api`):
- Cek koneksi DB: `http://localhost/newshub_api/index.php?action=health`
- Daftar berita: `http://localhost/newshub_api/index.php?action=articles`

*(Alternatif tanpa Apache Laragon: masuk ke `backend/` lalu jalankan `php -S 0.0.0.0:8080` dan teruskan `--dart-define=API_URL=http://localhost:8080/newshub_api/index.php` atau `10.0.2.2:8080` saat `flutter run`.)*

### 3. Aplikasi Flutter (`newshub/`)

```powershell
cd "D:\Finish Tugas\Semester 5\Pemrograman Mobile\praktikum13_newshub\newshub"
flutter pub get
flutter run -d chrome
# atau di Windows Desktop:
flutter run -d windows
# atau di Android Emulator:
flutter run
```

> **Catatan Environment Proxy Lokal:**
> Jika terminal menggunakan `http_proxy`/`https_proxy`, set `NO_PROXY` agar koneksi lokal dan DevTools WebSocket tidak terblokir:
> ```powershell
> $env:NO_PROXY = "localhost,127.0.0.1"
> $env:no_proxy = "localhost,127.0.0.1"
> ```

## Ringkasan Verifikasi

- **REST API Test Matrix (42/42 lulus):**
  - Endpoint publik Guest (`health`, `articles`, `categories`, detail artikel, daftar komentar).
  - Register memaksa role `member` meskipun body mengirim `"role": "admin"` (`201`), email duplikat ditolak (`409`), login salah ditolak (`401`), login Member & Admin mengembalikan token + role (`200`).
  - RBAC CRUD artikel & kategori: Guest ditolak (`401`), Member ditolak (`403`), Admin berhasil (`200`/`201`), hapus kategori terpakai mengembalikan `409` (`Kategori masih dipakai berita` untuk kode MySQL `1217`/`1451`).
  - Interaksi Member: komentar, hapus komentar sendiri (`200`) vs komentar orang lain (`403`), hapus komentar oleh Admin (`200`), reaksi `like` → `dislike` → `none`, bookmark `PUT`/`GET`/`DELETE`, edit profil, logout, dan penolakan token setelah logout (`401`), serta `OPTIONS` CORS preflight (`204`).
- **Flutter Quality & Build:**
  - `flutter analyze`: `No issues found!`
  - `flutter test`: `6/6` unit & widget test lulus (`Api` token/role & error handling, navigasi Guest/Member/Admin, serta validasi & toggle form `AuthPage`).
  - `flutter build web --no-pub`: berhasil terkompilasi ke `build/web`.

