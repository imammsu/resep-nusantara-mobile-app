# Resep Nusantara

Aplikasi Flutter untuk menjelajahi, menyimpan, dan menulis resep masakan Indonesia.
Proyek Akhir **TIN6145 Pengembangan Aplikasi Mobile**, Kelompok `<N>`.

| | |
|---|---|
| Platform | Android (HP lewat kabel USB atau emulator) |
| Backend | Firebase Authentication + Cloud Firestore (satu proyek bersama) |
| Sumber data resep | REST API `api-resep-masakan` (tanpa API key) |
| Nama paket Android | `com.kelompok3.resep_nusantara` |

> README ini untuk **anggota tim yang baru meng-clone repositori**. Isinya cara menjalankan, aturan kerja, dan pembagian folder. Menjelang pengumpulan, README ini dilengkapi menjadi README resmi (lihat bagian terakhir).

## Anggota

| Peran | Nama | NIM | Fokus |
|---|---|---|---|
| A | `Muhammad Imam Sudais` | `24051130020` | Backend: Firebase, data, service |
| B | `[isi]` | `[isi]` | Frontend dan UI/UX |
| C | `[isi]` | `[isi]` | Integrator: Provider, state, pengujian |

---

## 1. Prasyarat

```powershell
flutter doctor -v     # Flutter SDK stabil dan Android toolchain tanpa tanda silang
git --version
```

Gunakan **versi Flutter yang sama** dengan anggota lain. Jika ragu, cek dengan `flutter --version` dan samakan.

## 2. Clone dan jalankan pertama kali

```powershell
git clone <URL-REPOSITORI>
cd resep_nusantara
flutter pub get
```

Siapkan perangkat, lalu jalankan:

```powershell
flutter devices                   # perangkat harus muncul
flutter run --dart-define-from-file=config/firebase_defines.json
flutter run -d <id-perangkat> --dart-define-from-file=config/firebase_defines.json
```

Siapkan konfigurasi Firebase lokal sebelum menjalankan aplikasi:

```powershell
Copy-Item config/firebase_defines.json.example config/firebase_defines.json
Copy-Item android/app/google-services.json.example android/app/google-services.json
```

Isi `GANTI_DENGAN_FIREBASE_API_KEY` pada kedua file dengan API key Firebase
lokal. Kedua file hasil salinan sudah diabaikan Git dan tidak boleh di-commit.
Jalankan aplikasi dengan:

```powershell
flutter run --dart-define-from-file=config/firebase_defines.json
```

`lib/firebase_options.dart` membaca API key melalui `--dart-define`, sehingga
API key tidak tersimpan di source code.

### Memakai HP lewat kabel USB

1. Aktifkan **Opsi Pengembang**: Pengaturan → Tentang ponsel → ketuk *Nomor build* 7 kali.
2. Aktifkan **Debugging USB** di Opsi pengembang.
3. Pakai kabel yang mendukung **data** (bukan kabel pengisi daya saja).
4. Terima dialog "Allow USB debugging?" di HP.
5. Cek dengan `flutter devices`.

Android minimal yang didukung mengikuti `minSdk` di `android/app/build.gradle.kts` (atau `build.gradle`).

### Memakai emulator

Android Studio → Device Manager → buat perangkat dengan image berlogo **Google Play**, lalu `flutter emulators --launch <id>`.

## 3. Cek bahwa setup Anda benar

Setelah `flutter run`, aplikasi harus menampilkan layar **Login**. Lalu:

1. Daftar akun uji, lalu pastikan masuk ke aplikasi dengan bar bawah.
2. Buka tab **Profil**: nama dan email tampil (membuktikan baca Firestore).
3. Buka tab **Jelajah**: muncul "Koneksi API berhasil: N kategori".
4. Keluar dari Profil, lalu masuk lagi.

Uji lengkap (11 skenario) ada di `PANDUAN_SETUP.md`.

> **Akun dan data dipakai bersama.** Semua anggota memakai proyek Firebase yang sama, jadi akun dan dokumen yang Anda buat terlihat oleh anggota lain. Beri nama jelas pada akun uji (misalnya `uji.b@...`) dan jangan menghapus data milik anggota lain.

## 4. Akses Firebase Console

Aplikasi bisa dijalankan **tanpa** akses konsol. Konsol hanya dibutuhkan untuk melihat data Authentication dan Firestore. Minta pemilik proyek menambahkan email Google Anda lewat:

*Project settings → Users and permissions → Add member*

Lalu buka <https://console.firebase.google.com> dan pilih proyek kelompok.

Login aplikasi menggunakan email dan password melalui Firebase Authentication.
Provider Google tidak diperlukan untuk menjalankan aplikasi.

---

## 5. Struktur dan kepemilikan folder

```
lib/
├── main.dart            # Firebase init, Provider, tema, route
├── config/              # api_config, app_theme, routes            → B (routes, tema), A (api_config)
├── models/              # Recipe, Ingredient, Nutrition, ...        → A
├── services/            # auth_service, recipe_api_service, ...     → A
├── repositories/        # gabungan API + Firestore + cache lokal    → A
├── providers/           # state (ChangeNotifier)                    → C
├── screens/             # halaman                                   → B
├── widgets/             # widget yang dipakai ulang                 → B
└── utils/               # validator, formatter, parser              → C
firebase/firestore.rules # draf aturan keamanan Firestore
```

### Aturan emas arsitektur

```
UI (B)  →  Provider (C)  →  Repository / Service (A)
```

- **UI tidak memanggil repository atau service langsung.** UI hanya memakai Provider (`context.watch`, `context.read`, `Consumer`).
- **Service tidak menyentuh UI.**
- Perubahan nama method atau field model **diberitahukan ke semua anggota** sebelum digabung.

> Catatan: `ExploreScreen` sementara memanggil `RecipeApiService` langsung hanya untuk uji koneksi. Ini akan diganti menjadi UI → Provider → Repository.

## 6. Kondisi proyek saat ini

| Sudah berjalan | Masih placeholder atau belum ada |
|---|---|
| Inisialisasi Firebase | Model data dan `Recipe.fromJson` |
| `AuthGate`, Login, Registrasi, Lupa Kata Sandi | Repository, cache lokal (sqflite/Hive) |
| Profil dari Firestore dan Keluar | SharedPreferences, mode gelap |
| Navigasi bawah dengan tombol `+` di tengah | Grid resep, pencarian, filter |
| Uji koneksi REST API (kategori) | Detail Resep, Mode Memasak |
| | Form Resep, Favorit, Resepku |
| | Edit profil |

Spesifikasi lengkap fitur dan halaman ada di `PRD_ResepNusantara.md`.

---

## 7. Alur kerja Git

Satu branch per anggota. Jangan commit langsung ke `main`.

```powershell
git checkout main
git pull                              # selalu ambil terbaru sebelum mulai
git checkout -b a/auth                # awalan a/, b/, atau c/ sesuai peran
# ... kerjakan, lalu:
git add .
git commit -m "A: perbaiki autentikasi email"
git push -u origin a/auth
```

Lalu buat **Pull Request** ke `main` dan minta satu anggota lain meninjau sebelum digabung.

Kebiasaan yang disepakati:

- `git pull` dari `main` sebelum membuat branch baru dan sebelum membuat PR.
- Setelah menarik perubahan: `flutter pub get` (jika `pubspec.yaml` berubah).
- Commit kecil dengan pesan jelas. Awali pesan dengan huruf peran (`A:`, `B:`, `C:`).
- Bekerja di folder milik sendiri (bagian 5). Jika harus menyentuh folder orang lain, kabari dulu.
- Jalankan `flutter analyze` sebelum membuat PR.

### Jangan di-commit

- Service account, kunci pribadi, atau kata sandi apa pun
- Folder `build/` dan `.dart_tool/` (sudah diabaikan oleh `.gitignore` bawaan Flutter)
- Keystore rilis atau pribadi

- `android/app/google-services.json` dan `config/firebase_defines.json` yang
  berisi konfigurasi lokal Firebase
- Screenshot referensi UI lokal dengan nama `*Resep Nusantara.jpg/png`

### Catatan keamanan konfigurasi Firebase

Project ID dan app ID tetap berada di source karena bukan credential rahasia.
API key client disediakan melalui file lokal dan tidak disimpan di Git.

Yang tidak boleh disertakan di GitHub:

- Service account atau Firebase Admin SDK JSON
- Private key, keystore pribadi/rilis, dan `android/key.properties`
- Password, token, atau file `.env` berisi credential

File lokal tersebut sudah masuk daftar `.gitignore`. Keamanan data tetap
bergantung pada Firebase Authentication dan Firestore Rules.

## 8. Menambah paket

Gunakan `flutter pub add <nama-paket>` agar versinya cocok, lalu commit `pubspec.yaml` dan `pubspec.lock`. Beri tahu anggota lain agar menjalankan `flutter pub get`. Setiap paket baru dicatat nanti di README resmi (bagian sumber luar).

## 9. Pemecahan masalah singkat

| Gejala | Tindakan |
|---|---|
| HP tidak muncul di `flutter devices` | Ganti kabel (harus kabel data), ulangi izin Debugging USB, cek `adb devices` |
| `Target of URI doesn't exist: firebase_options.dart` | Pastikan sudah `git pull` dari `main`; file ini harus ada di `lib/` |
| `permission-denied` saat membaca atau menulis Firestore | Aturan Firestore belum dipublikasikan atau belum login. Tanyakan ke A |
| `operation-not-allowed` | Email/Password belum diaktifkan di Firebase Console. Tanyakan ke A |
| `network-request-failed` | Periksa internet HP atau emulator |
| Galat `minSdkVersion` | Lihat `PANDUAN_SETUP.md` langkah 7 |
| Build gagal setelah `git pull` | `flutter pub get`, lalu `flutter clean` dan `flutter run` |
| Perubahan kode tidak terlihat | Hot restart (`R`), bukan hot reload; atau jalankan ulang |

## 10. Dokumen proyek

| Berkas | Isi |
|---|---|
| `PRD_ResepNusantara.md` | Spesifikasi produk: fitur, halaman, model data, pembagian kerja |
| `PANDUAN_SETUP.md` | Setup awal proyek dan Firebase (dikerjakan oleh satu anggota saja) |
| `firebase/firestore.rules` | Draf aturan keamanan Firestore |

---

## 11. Untuk README resmi saat pengumpulan

Sebelum pengumpulan, README ini diperluas agar memuat semua yang diminta dosen:

- [ ] Nama aplikasi dan anggota
- [ ] Langkah menjalankan (cukup `flutter pub get` lalu `flutter run`)
- [ ] **Akun uji** (email dan kata sandi akun uji, bukan akun pribadi)
- [ ] **Tabel pemetaan modul ke file dan layar** (Job 1 sampai 12 dan layanan cloud/API)
- [ ] Catatan konfigurasi API: alamat di `lib/config/api_config.dart`, API ini tanpa API key
- [ ] **Daftar sumber luar** beserta tautan: `api-resep-masakan` (<https://github.com/Aldikurniawan19/api-resep-masakan>), dokumentasi FlutterFire/Firebase, dan semua paket tambahan
- [ ] Folder `screenshots/` berisi tangkapan layar tiap halaman utama

Pembagian penulisan README: **A** (cara menjalankan, akun uji, konfigurasi), **B** (daftar halaman dan screenshot), **C** (tabel pemetaan modul dan sumber luar).
