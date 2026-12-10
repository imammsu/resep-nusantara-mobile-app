# PRD — Resep Nusantara

**Mata kuliah:** TIN6145 Pengembangan Aplikasi Mobile — Proyek Akhir
**Judul proyek:** Resep Nusantara (judul no. 5)
**Platform:** Flutter + Dart (null safety), Android (emulator atau perangkat)
**Kelompok:** `<N>` — Anggota A, B, C (isi nama dan NIM di bagian 14)
**Versi dokumen:** 1.0 — 6 Desember 2026
**Status:** Draf kesepakatan tim. Hal yang belum pasti ditandai **⚠️** dan dirangkum di bagian 18.

---

## 1. Ringkasan Produk

Resep Nusantara adalah aplikasi seluler untuk menjelajahi, menyimpan, dan membagikan resep masakan Indonesia. Aplikasi menggabungkan dua sumber konten:

1. **Resep Nusantara dari REST API publik** (`api-resep-masakan`), bersifat hanya-baca.
2. **Resep Komunitas** yang ditulis pengguna dan disimpan di Cloud Firestore, bisa dilihat semua pengguna yang login.

Pengguna dapat mencari dan memfilter resep, melihat detail (bahan, langkah, gizi), menyimpan favorit, menulis catatan pribadi, menambah/mengubah/menghapus resep sendiri, dan memasak dengan bantuan Mode Memasak.

### Dasar penentuan lingkup

- Deskripsi minimum dari dosen: *daftar resep per kategori, detail bahan dan langkah, resep favorit dan catatan pribadi*, dengan data REST API berupa data resep publik.
- Seluruh baris tabel "Cakupan Modul" (Job 1–12 dan layanan cloud/API) harus terbukti ada di kode dan di layar.
- Lab sheet Job 7 = **Form dan Validasi**, Job 11 = **REST API dan JSON**, Job 12 = **Autentikasi dan Backend**.
- Catatan: header lab sheet "Layout Responsif dan Reusable Widget" tertulis JOB 5 di berkasnya, padahal ketentuan proyek menyebutnya Job 6. Dokumen ini mengikuti penomoran ketentuan proyek.

---

## 2. Tujuan dan Non-Tujuan

### Tujuan

| ID | Tujuan | Ukuran keberhasilan |
|---|---|---|
| T1 | Memenuhi seluruh cakupan modul | Tiap baris tabel modul punya file dan layar pembukti di README |
| T2 | Fitur inti judul berfungsi tanpa crash | Daftar per kategori, detail, favorit, catatan, CRUD resep, login |
| T3 | Data tetap bisa dipakai saat API atau jaringan bermasalah | Cache lokal dan seed JSON menampilkan konten, pesan error jelas |
| T4 | Kode rapi dan terpisah per lapisan | UI tidak memanggil service langsung, model dan service terpisah dari UI |
| T5 | Dapat dijalankan penguji setelah `flutter pub get` | Diuji di komputer lain sebelum pengumpulan |

### Non-Tujuan (sengaja tidak dikerjakan)

- Unggah foto dari galeri (butuh Firebase Storage dan paket Blaze). Foto memakai **URL**.
- Moderasi, laporan konten, atau peran admin.
- Halaman profil publik pengguna lain.
- Jelajah Daerah, Daftar Belanja, dan Drawer (dikeluarkan dari rencana).
- Pengingat, timer langkah otomatis, dan notifikasi.
- Platform selain Android.

---

## 3. Pengguna dan Skenario

**Pengguna sasaran:** mahasiswa dan pemula yang ingin mencari resep Indonesia dan mencatat resep sendiri.

| ID | Skenario | Hasil yang diharapkan |
|---|---|---|
| S1 | Pengguna baru mendaftar dengan email, atau masuk dengan Google | Akun dibuat, profil tersimpan di Firestore, masuk ke Jelajah |
| S2 | Lupa kata sandi | Meminta tautan reset lewat email dari halaman Login |
| S3 | Mencari resep soto | Memilih kategori atau mengetik pencarian, grid menampilkan hasil |
| S4 | Membuka detail Rendang | Melihat bahan, langkah, gizi, dan bisa mengatur porsi |
| S5 | Menyimpan resep ke favorit dan menulis catatan | Muncul di tab Favorit, catatan tersimpan di akun |
| S6 | Menambahkan resep sendiri | Tombol `+` di tengah → form → tersimpan → pindah ke tab Resepku |
| S7 | Mengubah atau menghapus resep sendiri | Lewat menu `⋮` di Resepku, dengan konfirmasi |
| S8 | Melihat resep pengguna lain | Resep Komunitas tampil di Jelajah dengan lencana dan nama pembuat |
| S9 | Memasak langkah demi langkah | Tombol Mulai Memasak membuka Mode Memasak |
| S10 | Mengganti tema gelap dan ukuran teks | Tersimpan di perangkat dan berlaku di seluruh aplikasi |

---

## 4. Ruang Lingkup dan Prioritas

### P0 — Wajib (menutup rubrik)

- Registrasi, login, logout (email), lupa kata sandi, edit profil
- Jelajah: kategori, daftar resep (semua 190 resep dimuat dan di-cache), pencarian
- Detail Resep dengan empat tab dan pengatur porsi
- Favorit dan Catatan Pribadi
- CRUD Resep Komunitas (tambah, lihat, ubah, hapus) di Firestore dengan cache lokal
- Navigasi bawah dengan named route, kirim dan kembalikan data
- Provider (`ChangeNotifier`), SharedPreferences, sqflite atau Hive
- Penanganan loading, kosong, error, timeout, HTTPS
- README, screenshots, PPT 12–16 slide, ZIP bersih

### P1 — Nilai tambah

- Login dengan Google (⚠️ risiko SHA-1, lihat bagian 11 dan 17)
- Filter lanjutan di aplikasi: **wilayah, jenis hidangan, kesulitan, pedas** (tidak ada filter kalori dan waktu)
- Chip sumber (Semua / Komunitas / Nusantara) dan lencana atribusi
- Mode Memasak
- Tema gelap dan ukuran teks resep

### P2 — Bila waktu tersisa

- Tombol acak "Masak apa hari ini?"
- Tombol "Ubah kata sandi" di Profil untuk akun email
- Menu ubah/hapus juga di AppBar Detail Resep milik sendiri

---

## 5. Sumber Data: REST API

**Sumber utama:** `api-resep-masakan` (repo `Aldikurniawan19/api-resep-masakan`), dikelola perorangan, tanpa API key.
**Base URL (disimpan di `lib/config/api_config.dart`):** `https://api-resep-masakan.vercel.app/api/v1`

TheMealDB **tidak dipakai**: hasil uji `filter.php?a=Indonesian` mengembalikan `meals` kosong, jadi tidak ada area Indonesia.

### Endpoint

| Endpoint | Kegunaan | Status |
|---|---|---|
| `GET /categories` | Daftar kategori (chip, dropdown form) | ✅ Terverifikasi (200, `success: true`) |
| `GET /recipes?scope=INDONESIA&limit=100&page=N` | Daftar resep Nusantara. Total **190** resep = 2 halaman (100 + 90) | ✅ Terverifikasi (`page=2` berfungsi, `meta.totalItems = 190`) |
| `GET /recipes/{slug}` | Detail resep | ✅ Terverifikasi (contoh `rendang-daging-khas-minang`) |
| Parameter `category`, `search`, `origin`, `difficulty` | – | **Tidak dipakai.** Pencarian dan seluruh filter dijalankan di aplikasi |

**Strategi data:** muat **seluruh 190 resep sekali** (dua permintaan berurutan, atau sampai `hasNextPage = false`), simpan di cache lokal, lalu pencarian dan semua filter berjalan di aplikasi lewat satu fungsi `RecipeFilter.matches(recipe)` yang juga melayani resep komunitas. Detail (bahan dan langkah) tetap diambil per resep saat dibuka. Segarkan cache dengan tarik-untuk-muat-ulang.

### Temuan lapangan dari respons nyata (wajib dipatuhi model dan parser)

| Temuan | Konsekuensi |
|---|---|
| `amount` bahan berupa **string** (`"1"`), begitu pula `protein`, `fat`, `carbohydrates`; `calories` berupa angka | Parser toleran: `double.tryParse(v.toString())`, hasil nullable |
| `title` berisi nomor dan daerah ("1. Rendang … (Sumatera Barat)") | Tampilkan `name`, bukan `title` |
| ID kategori berbeda dari README; nama kategori juga berbeda ("Daging Sapi & Kambing") | Rujuk kategori lewat `slug`, jangan menyimpan ID |
| `nutrition.serving` **tidak seragam**: puluhan nilai berbeda ("Per Porsi" 102 resep, "Per Tusuk", "Per Buah", "Per 5 Tusuk", "Per 100g" hanya 2, dan 5 resep kosong). Rentang kalori 60–580 mencampur satuan berbeda | **Tidak ada filter kalori** dan kartu tidak menampilkan kalori. Tab Gizi menampilkan angka beserta teks `serving` apa adanya; bila kosong tulis "Satuan tidak disebutkan" |
| Data **daftar** sudah memuat `origin`, `imageUrl`, waktu, porsi, `difficulty`, `spicinessLevel`, `category`, `cuisineType`, dan `nutrition`; bahan dan langkah hanya ada di endpoint detail | Kartu dan filter tidak perlu memanggil detail; detail diambil saat resep dibuka |
| `origin` **berantakan**: ±38 nilai berbeda berisi provinsi, kota, gabungan ("Jawa / Betawi"), variasi tulisan ("Yogyakarta" dan "DI Yogyakarta"), dan non-daerah ("Masakan Rumahan", "Sajian Kaki Lima", "Nusantara", "Indonesia") | Dropdown tidak diisi mentah dari `origin`. Pakai **wilayah** per pulau lewat fungsi `wilayahOf(origin)` di `utils/`; teks `origin` asli tetap ditampilkan di kartu dan detail |
| `cuisineType` bersih, hanya 5 nilai: Masakan Daerah Tradisional (130), Masakan Rumahan (29), Kudapan & Minuman Tradisional (12), Hari Raya & Perayaan (12), Street Food & Kaki Lima (7) | Dijadikan filter **jenis hidangan** |
| `difficulty`: EASY 17, MEDIUM 159, HARD 14. `spicinessLevel`: 0 → 34, 1 → 44, 2 → 70, 3 → 42 | Filter kesulitan 3 tingkat; filter pedas **4 tingkat** mengikuti data |
| Gizi dan gambar ada pada seluruh 190 resep; waktu total 16–330 menit | Placeholder gambar tetap disiapkan (resep komunitas bisa kosong) |
| `imageUrl` mengarah ke penyimpanan pembuat API, bisa `null` | Placeholder dan `errorBuilder` |
| Field `rawText` tersedia pada bahan, langkah, dan nutrisi | Dipakai sebagai tampilan cadangan jika `name`/`unit` kosong |

### Strategi cadangan (API dikelola pihak ketiga)

1. **Cache lokal** (sqflite/Hive) untuk resep yang pernah dibuka dan daftar kategori.
2. **Seed JSON** di `assets/seed/` berisi 10–15 resep Indonesia yang diambil dari API saat sehat, dipakai jika cache kosong dan API mati. Cantumkan sumbernya di README.
3. **Resep Komunitas di Firestore** tetap tampil walau API mati.
4. **Atribusi:** nama sumber dan tautan repo disimpan di `api_config.dart`, dicantumkan di README dan di layar Profil ("Tentang").

---

## 6. Arsitektur dan Struktur Folder

**Arah ketergantungan satu arah:** UI (B) → Provider (C) → Repository / Service (A). UI tidak boleh memanggil repository atau service langsung. Service tidak boleh menyentuh UI.

```
Layar (screens/widgets) → Provider → Repository → Service
                                         ├── RecipeApiService  (http → api-resep-masakan)
                                         ├── FirestoreService  (resep komunitas, profil, favorit, catatan)
                                         ├── AuthService       (Firebase Auth, Google)
                                         └── LocalDbService    (sqflite/Hive cache) 
SettingsProvider → SharedPreferences
```

```
lib/
├── main.dart                 # init Firebase, muat pengaturan, runApp
├── config/
│   ├── api_config.dart       # base URL, timeout, nama sumber, tautan repo
│   ├── routes.dart           # named route
│   ├── app_theme.dart        # tema terang dan gelap
│   └── firebase_options.dart # hasil FlutterFire CLI
├── models/                   # recipe, ingredient_group, ingredient, recipe_step,
│                             # nutrition, category, user_profile, note, recipe_filter
├── services/                 # recipe_api_service, firestore_service,
│                             # auth_service, local_db_service
├── repositories/             # recipe_repository, favorite_repository, note_repository
├── providers/                # auth_provider, recipe_provider, favorite_provider,
│                             # note_provider, settings_provider
├── screens/                  # auth_gate, login, register, main_shell, explore,
│                             # favorites, my_recipes, profile, recipe_detail,
│                             # recipe_form, cooking_mode, edit_profile
├── widgets/                  # recipe_card, category_chip, source_badge,
│                             # ingredient_tile, step_tile, nutrition_card,
│                             # loading_view, error_view, empty_view
└── utils/                    # formatters (durasi, pedas, kesulitan), wilayah_mapper,
                              # parser angka toleran, validators
assets/
└── seed/                     # recipes_seed.json
```

---

## 7. Model Data

Satu model `Recipe` menampung dua sumber (`api` dan `user`).

| Model | Field utama |
|---|---|
| `Recipe` | `source` (`api`/`user`), `id` (slug untuk API, ID dokumen untuk komunitas), `name`, `description`, `categorySlug`, `categoryName`, `cuisineName`, `origin`, `difficulty`, `spicinessLevel`, `prepTimeMinutes`, `cookTimeMinutes`, `servings`, `imageUrl?`, `ingredientGroups`, `steps`, `nutrition?`, `ownerId?`, `ownerName?`, `createdAt?`, `updatedAt?`, `sourceName?`, `sourceUrl?` |
| `IngredientGroup` | `name`, `orderIndex`, `ingredients` |
| `Ingredient` | `name`, `amount` (`double?`), `unit?`, `notes?`, `rawText?` |
| `RecipeStep` | `stepNumber`, `title`, `instruction` |
| `Nutrition` | `serving`, `calories`, `protein`, `fat`, `carbohydrates` (semua nullable), `notes?` |
| `Category` | `name`, `slug`, `recipeCount?` |
| `UserProfile` | `uid`, `nama`, `telepon?`, `email`, `photoUrl?`, `provider`, `createdAt`, `updatedAt?` |
| `Note` | `key`, `text`, `updatedAt` |
| `FavoriteItem` | `key`, `source`, `id`, `name`, `imageUrl?`, `origin`, `ownerName?`, `savedAt` |
| `RecipeFilter` | `query`, `categorySlug`, `wilayah`, `cuisine`, `difficulty`, `spicinessLevel`, `sourceFilter`, dan `matches(Recipe)` |

Aturan model:

- Setiap model punya constructor, `fromJson` (atau `fromMap`), dan `toMap`/`toJson`.
- Semua angka dari API diparse toleran dan bersifat nullable.
- Resep Komunitas dari form memakai **satu `IngredientGroup` bernama "Bahan"** (daftar bahan datar). Model tetap sama dengan resep API.
- **Kunci favorit dan catatan:** `api:{slug}` dan `user:{idResep}` agar tidak bentrok.

---

## 8. Penyimpanan: Firestore, Lokal, dan Sinkronisasi

### 8.1 Koleksi Firestore (mengikuti nama di lab sheet Job 12)

| Koleksi | Isi |
|---|---|
| `pengguna/{uid}` | `nama`, `telepon`, `email`, `photoUrl`, `provider`, `createdAt`, `updatedAt` |
| `pengguna/{uid}/favorit/{key}` | Salinan ringkas resep favorit (`FavoriteItem`) |
| `pengguna/{uid}/catatan/{key}` | Catatan pribadi per resep |
| `resep/{idResep}` | Resep Komunitas |

**Dokumen `resep`:** `ownerId`, `ownerName` (disalin saat dibuat), `createdAt`, `updatedAt`, `name`, `description`, `categorySlug`, `categoryName`, `cuisineName`, `origin`, `difficulty`, `spicinessLevel`, `prepTimeMinutes`, `cookTimeMinutes`, `servings`, `imageUrl`, `ingredients` (array), `steps` (array), `nutrition` (opsional). Bahan dan langkah disimpan sebagai **array di dalam dokumen yang sama**, bukan subkoleksi.

### 8.2 Aturan keamanan (draf, diuji Anggota A di Rules Playground)

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {

    match /pengguna/{uid} {
      allow read, write: if request.auth != null && request.auth.uid == uid;
      match /{sub=**} {
        allow read, write: if request.auth != null && request.auth.uid == uid;
      }
    }

    match /resep/{id} {
      allow read: if request.auth != null;
      allow create: if request.auth != null
                    && request.resource.data.ownerId == request.auth.uid;
      allow update: if request.auth != null
                    && resource.data.ownerId == request.auth.uid
                    && request.resource.data.ownerId == resource.data.ownerId;
      allow delete: if request.auth != null
                    && resource.data.ownerId == request.auth.uid;
    }
  }
}
```

Aturan dipasang **sebelum demo**; mode uji bawaan Firebase bisa kedaluwarsa dan membuat pembacaan gagal.

### 8.3 Penyimpanan lokal

| Penyimpanan | Isi | Job |
|---|---|---|
| **SharedPreferences** | Mode gelap, ukuran teks resep | 10 |
| **sqflite** (atau Hive ⚠️ keputusan tim) | Cache daftar kategori, cache detail resep API, cache Resep Komunitas, salinan favorit | 10 |

Penghapusan cache dari Profil **tidak menyentuh Firestore**.

### 8.4 Strategi sinkronisasi (sengaja sederhana)

1. **Baca:** tampilkan cache lebih dulu, lalu segarkan dari sumber (API/Firestore), lalu perbarui cache.
2. **Tulis (Resep Komunitas, favorit, catatan):** tulis ke Firestore dan cache bersamaan. Jika Firestore gagal, tampilkan error dan **jangan menutup form** agar isian tidak hilang.
3. **Daftar komunitas:** ambil sekitar 20 resep terbaru dengan **satu urutan saja** (`createdAt` menurun), lalu saring kategori, wilayah, jenis hidangan, kesulitan, pedas, dan pencarian **di aplikasi**. Ini menghindari indeks gabungan Firestore.
4. **Konflik:** tidak ditangani khusus; hanya pemilik yang boleh mengubah resep, sehingga penyimpanan terakhir yang berlaku.

---

## 9. Navigasi dan Peta Halaman

### 9.1 Peta navigasi

```
AuthGate (cek status login)
 ├─ Login ⇄ Registrasi
 │    └─ dialog Lupa Kata Sandi
 └─ MainShell  — BottomAppBar: 4 tab + 1 tombol aksi
      ├─ Tab 1  Jelajah
      ├─ Tab 2  Favorit
      ├─ [ + ]  Tambah Resep  → Form Resep  (aksi, bukan tab)
      ├─ Tab 3  Resepku
      └─ Tab 4  Profil  (berisi pengaturan)

Halaman yang di-push di atas shell:
  Detail Resep ──► Mode Memasak
  Form Resep (tambah / ubah)
  Edit Profil
  Bottom sheet Filter
```

**Keputusan navigasi:**

- Navigasi utama adalah **bar bawah** dan dianggap "navigasi setara" dengan Drawer sesuai ketentuan dosen. Drawer **tidak dipakai**. Alasan memakai `BottomAppBar` (bukan `BottomNavigationBar`) dicatat di README: tombol tengah yang menonjol memerlukan `BottomAppBar` dengan `FloatingActionButton` ber-`centerDocked`.
- Tombol `+` tengah **tidak mengubah indeks tab**. Ia memanggil `Navigator.pushNamed('/recipe-form')`. `IndexedStack` hanya berisi 4 tab (indeks 0–3).
- Detail Resep dibuka di atas shell, sehingga bar bawah hilang saat melihat detail.
- `IndexedStack` menjaga posisi gulir dan hasil pencarian antar tab.

### 9.2 Named route

| Route | Halaman | Argumen |
|---|---|---|
| `/` | AuthGate | – |
| `/login` | Login | – |
| `/register` | Registrasi | – |
| `/home` | MainShell | – |
| `/recipe-detail` | Detail Resep | `slug` (API) atau objek `Recipe` (komunitas) |
| `/recipe-form` | Form Resep | `Recipe?` (null = tambah) |
| `/cooking-mode` | Mode Memasak | judul, daftar langkah, daftar bahan |
| `/edit-profile` | Edit Profil | `UserProfile` |

### 9.3 Pengiriman dan pengembalian data (bukti Job 8)

| Dari → ke | Dikirim (`arguments`) | Dikembalikan (`pop`) |
|---|---|---|
| Jelajah → Detail | slug atau objek resep | – |
| Jelajah → bottom sheet Filter | `RecipeFilter` saat ini | `RecipeFilter` baru |
| Tombol `+` / Resepku → Form Resep | `Recipe?` | `Recipe` hasil simpan |
| Detail → Mode Memasak | judul, langkah, bahan | – |
| Profil → Edit Profil | `UserProfile` | `UserProfile` baru |
| Dialog konfirmasi (hapus, logout, buang perubahan) | – | `bool` |

---

## 10. Spesifikasi Fitur per Halaman

### 10.1 AuthGate (`/`)
- Memantau status login (`authStateChanges`) lewat `AuthProvider`. Sudah login → `/home`, belum → `/login`.
- Menampilkan layar pemuatan singkat selama pengecekan dan pemuatan pengaturan.

### 10.2 Login (`/login`)
- Field email dan kata sandi, tombol tampil/sembunyi sandi.
- Validator: email tidak kosong dan formatnya benar, sandi minimal 6 karakter.
- Tombol "Masuk" dengan indikator loading, tombol "Masuk dengan Google" (P1), tautan ke Registrasi.
- Tautan **"Lupa Kata Sandi?"** (lihat bagian 11.3).
- Pesan error Firebase diterjemahkan ke bahasa Indonesia lewat `SnackBar`.

### 10.3 Registrasi (`/register`)
- Field: nama lengkap, nomor telepon, email, kata sandi, konfirmasi kata sandi, `Checkbox` persetujuan.
- Validator per field; konfirmasi sandi harus sama; persetujuan wajib dicentang; ikon mata pada kolom sandi.
- Alur: buat akun di Firebase Auth → simpan dokumen `pengguna/{uid}` → masuk ke Jelajah.
- Skenario error yang harus tertangani: email sudah terdaftar, sandi terlalu pendek.

### 10.4 Jelajah (tab 1)
- `AppBar`: judul, tombol acak (P2). Sapaan memakai nama pengguna.
- Kolom pencarian dengan debounce dan tombol filter yang membuka bottom sheet.
- Baris **chip kategori** (dari `/categories`) yang memfilter di tempat, tanpa pindah halaman.
- Baris **chip sumber**: Semua / Komunitas / Nusantara.
- `GridView` berisi `RecipeCard`: foto, nama, `origin` apa adanya, waktu total (format "5 j 30 m"), ikon pedas, label kesulitan, tombol favorit, **lencana sumber**. Kartu **tidak menampilkan kalori**. Resep Komunitas menampilkan "oleh {ownerName}", dan resep milik sendiri diberi penanda "Milikku".
- **Urutan:** pada "Semua", resep komunitas terbaru (±20) tampil di atas, disusul seluruh resep API yang sudah dimuat dan di-cache (GridView memuat item secara malas). Keduanya tidak dicampur dalam satu urutan.
- **Bottom sheet Filter Lanjutan** (dapat digulir), seluruhnya disaring di aplikasi:

  | Kontrol | Bentuk | Sumber |
  |---|---|---|
  | Wilayah | Dropdown 7 pilihan dengan jumlah resep: Sumatera, Jawa, Bali & Nusa Tenggara, Sulawesi, Kalimantan, Maluku & Papua, Tanpa daerah khusus | `wilayahOf(origin)` |
  | Jenis hidangan | Chip (5 pilihan + Semua) | `cuisineType.name` |
  | Kesulitan | Chip: Semua / Mudah / Sedang / Sulit | `difficulty` |
  | Pedas | Chip: Semua / Tidak pedas / Ringan / Sedang / Pedas (0–3) ⚠️ label belum diverifikasi terhadap isi resep | `spicinessLevel` |

  Tombol "Terapkan (n resep)" menampilkan jumlah hasil, dan tombol "Reset" mengosongkan semua filter. Sheet mengembalikan `RecipeFilter` lewat `Navigator.pop`. Filter aktif tampil sebagai chip kecil di bawah kolom pencarian, tombol filter diberi lencana jumlah filter aktif, dan hasil kosong menampilkan "Tidak ada resep yang cocok" dengan tombol Reset. Pemetaan wilayah: kata kunci per pulau (termasuk Bangka dan Belitung ke Sumatera); `origin` tanpa daerah ("Masakan Rumahan", "Sajian …", "Nusantara", "Indonesia") masuk "Tanpa daerah khusus".
- Tiga state: loading, kosong ("Resep tidak ditemukan"), error dengan tombol "Coba lagi". Jika API mati, bagian komunitas dan cache tetap tampil dan hanya bagian API yang menampilkan error.

### 10.5 Detail Resep (`/recipe-detail`) — rancangan **Opsi B**
Layar ditata dengan `CustomScrollView`, `SliverPersistentHeader` untuk `TabBar`, dan isi tab yang berganti secara kondisional (bukan `TabBarView`, agar aman dari galat tinggi tak terbatas).

- **Header (selalu tampil):** foto dengan judul di atasnya (`Stack`), tombol favorit, chip ringkasan (waktu total, porsi, kesulitan, pedas, daerah), dan baris atribusi ("Dibuat oleh {nama} · {tanggal}" atau "Sumber: api-resep-masakan ↗").
- **Tab Bahan:** pengatur porsi (− n +) yang menghitung ulang jumlah bahan, dan bahan per kelompok. Bahan tanpa angka ditampilkan dari `rawText`.
- **Tab Langkah:** langkah bernomor dengan judul dan instruksi.
- **Tab Gizi:** kartu kalori, protein, lemak, karbohidrat, dengan teks `serving` apa adanya (mis. "Per Porsi", "Per 5 Tusuk"); bila `serving` kosong tulis "Satuan tidak disebutkan". Jika gizi kosong (resep komunitas): "Informasi gizi belum tersedia".
- **Tab Catatan:** kolom catatan pribadi dan tombol simpan (Firestore).
- **Tombol "Mulai Memasak"** tetap di bawah layar, dinonaktifkan bila resep tidak punya langkah.
- Menu `⋮` (ubah, hapus) hanya muncul jika `ownerId` sama dengan UID yang login.
- **Satu `FutureBuilder`** di tingkat layar memuat resep; semua tab memakai objek yang sama. Jumlah porsi disimpan di `State` agar tidak ter-reset saat pindah tab.
- Jika resep komunitas sudah dihapus pembuatnya: tampilkan "Resep ini sudah dihapus pembuatnya" dengan tombol hapus dari favorit.

### 10.6 Favorit (tab 2)
- Daftar favorit dari salinan ringkas, dibaca lokal dulu lalu disinkronkan dengan Firestore.
- Geser untuk menghapus (`Dismissible`) dengan opsi urungkan lewat `SnackBar`.
- Ketuk → Detail Resep. Keadaan kosong: pesan dan tombol "Jelajahi resep".

### 10.7 Resepku (tab 3)
- Daftar Resep Komunitas milik sendiri, dari Firestore dengan cache lokal.
- Menu `⋮` pada setiap kartu: **Ubah** dan **Hapus** (dengan dialog konfirmasi).
- Setelah **ubah**, pengguna tetap di Resepku dan kartu menampilkan data baru dengan `SnackBar` "Perubahan tersimpan". Setelah **hapus**, daftar diperbarui dengan `SnackBar`.
- Tidak ada tombol tambah terpisah; penambahan lewat tombol `+` di tengah bar.

### 10.8 Form Resep (`/recipe-form`) — tambah dan ubah
Satu layar untuk dua mode (null = tambah, terisi = ubah). Judul `AppBar`: "Tambah Resep" atau "Ubah Resep".

- Field: nama (wajib), deskripsi, `Dropdown` kategori (dari kategori API), `Dropdown` asal daerah (daftar provinsi tetap ditambah "Tanpa daerah khusus", bukan isian bebas, agar resep komunitas terpetakan ke wilayah yang benar), `Dropdown` jenis hidangan (5 pilihan sama dengan API), `Radio` kesulitan (Mudah/Sedang/Sulit), tingkat pedas 4 tingkat (0–3), waktu persiapan, waktu memasak, porsi.
- **Bahan dinamis:** baris berisi jumlah, satuan, nama; tambah dan hapus baris.
- **Langkah dinamis:** tambah, hapus, urut ulang.
- **Foto:** kolom **URL gambar** (opsional), harus diawali `https://`, dengan pratinjau kecil dan `errorBuilder`. Tidak ada unggah berkas.
- Validator: nama wajib, minimal satu bahan dan satu langkah, waktu berupa angka.
- Simpan → Firestore + cache lokal. Tombol dinonaktifkan selama proses (cegah simpan ganda). Jika gagal, form tidak ditutup.
- Tombol kembali dengan perubahan belum tersimpan memunculkan dialog "Buang perubahan?".
- **Setelah tambah:** form menutup dengan `pop(resepBaru)`, shell pindah ke tab Resepku dan menampilkan `SnackBar` "Resep berhasil ditambahkan". Jika hasil kosong (dibatalkan), tidak pindah tab.
- Field yang tidak berubah saat ubah: `ownerId`, `ownerName`, `createdAt`. `updatedAt` diisi otomatis.

### 10.9 Mode Memasak (`/cooking-mode`) — P1
- Dibuka dari tombol "Mulai Memasak" di Detail Resep. Data (judul, langkah, bahan) dikirim lewat `arguments`; tidak ada panggilan API baru.
- `PageView`: satu langkah per layar dengan nomor, judul, dan instruksi berukuran besar.
- Indikator progres "Langkah n dari N", tombol Sebelumnya/Berikutnya (menjadi "Selesai" di langkah terakhir), tombol keluar (X) dengan dialog konfirmasi (juga untuk tombol Back sistem).
- Tombol bahan membuka bottom sheet daftar bahan. Layar akhir "Selamat menikmati" dengan jalan kembali ke Detail.
- Batasan yang dicatat di PPT: tanpa timer otomatis (API tidak punya durasi per langkah) dan tanpa penahan layar menyala.

### 10.10 Profil (tab 4) — termasuk pengaturan
Satu layar bergulir, dibagi menjadi widget bagian (`ProfileHeader`, `AppearanceSection`, `DataSection`, dll.):

| Bagian | Isi |
|---|---|
| Akun | Avatar (foto Google atau inisial), nama, email, tanggal bergabung, jumlah favorit, jumlah resep sendiri, tombol "Ubah profil" |
| Tampilan | `Switch` mode gelap, pilihan ukuran teks resep (`Radio`/slider) |
| Data | Tombol "Hapus cache" dengan dialog (menyebut bahwa data akun aman) |
| Tentang | Versi aplikasi, sumber data dan tautan repo API |
| Keluar | Tombol keluar dengan dialog konfirmasi; memanggil `signOut` Firebase **dan** Google |

Jumlah favorit dan resep **dihitung saat layar dibuka**, tidak disimpan di profil. Ukuran teks hanya memengaruhi konten resep (bahan dan langkah), bukan seluruh aplikasi, untuk menghindari overflow.

### 10.11 Edit Profil (`/edit-profile`)
- Form nama dan telepon yang terisi dari profil, disimpan lewat `update` pada `pengguna/{uid}`.
- Email dan foto tidak bisa diubah. Telepon boleh kosong hanya untuk akun Google.
- Setelah berhasil: `pop` dengan data baru, Profil diperbarui, `SnackBar` konfirmasi.

---

## 11. Autentikasi dan Profil

### 11.1 Metode login

| Metode | Prioritas | Catatan |
|---|---|---|
| Email dan kata sandi | P0 | Jalur utama; harus berfungsi di komputer penguji |
| Google Sign-In (via Firebase Auth) | P1 | Tambahan; lihat risiko di bawah |

**Alur Google:** `google_sign_in` mengambil kredensial → `GoogleAuthProvider.credential` → `signInWithCredential`. Ikuti dokumentasi FlutterFire untuk **versi paket yang dipasang**, karena API paket ini pernah berubah antarversi (⚠️ termasuk kemungkinan kewajiban inisialisasi di awal aplikasi).

**Profil otomatis dari Google:**
- Pengguna baru: buat `pengguna/{uid}` dengan nama, email, dan `photoUrl` dari akun Google, `provider: google`, telepon kosong.
- Pengguna lama: jangan menimpa dokumen yang sudah ada.
- Nama di Firestore menjadi acuan di seluruh aplikasi (termasuk `ownerName`), sama untuk akun email dan Google.
- Logout memanggil `signOut` untuk Firebase dan Google.
- Menutup pemilih akun bukan error dan tidak menampilkan pesan gagal.

**Risiko Google di komputer penguji:** SHA-1 keystore debug yang didaftarkan di Firebase adalah milik komputer pengembang. Di komputer lain, tombol Google kemungkinan gagal. Mitigasi:
1. Email/kata sandi tetap fungsional penuh.
2. Daftarkan SHA-1 semua anggota (`./gradlew signingReport`).
3. ⚠️ Opsi: keystore debug khusus proyek yang disertakan di ZIP (bukan keystore rilis/pribadi), dijelaskan di README.
4. Tulis di README dan PPT bahwa login Google butuh SHA-1 terdaftar, dan siapkan screenshot/rekaman demo sebagai bukti.
5. Kata sandi akun Google uji tidak dicantumkan di README.
6. Uji skenario: daftar manual lalu masuk Google dengan email yang sama (penyedia akun bisa berubah menjadi Google); catat hasilnya.

### 11.2 Data profil dan yang bisa diedit

| Field | Sumber | Editable |
|---|---|---|
| `nama` | Registrasi atau Google | Ya |
| `telepon` | Registrasi | Ya (valid bila diisi) |
| `email` | Registrasi atau Google | Tidak |
| `photoUrl` | Google (kosong untuk akun email) | Tidak |
| `provider` | Diisi aplikasi | Tidak |
| `createdAt` | Diisi aplikasi | Tidak |
| `updatedAt` | Diisi saat edit | Otomatis |
| Kata sandi | – | Hanya lewat reset email |

Konsekuensi: nama yang diganti hanya berlaku untuk resep yang dibuat sesudahnya (`ownerName` pada resep lama sudah tersalin). Dicatat sebagai keterbatasan.

### 11.3 Lupa kata sandi (Tugas Kecil A, Job 12)
- Tautan "Lupa Kata Sandi?" di halaman Login membuka dialog berisi kolom email (terisi awal dari form Login bila ada), dengan validasi format.
- `AuthProvider.resetPassword(email)` → `AuthService.resetPassword(email)` → `_auth.sendPasswordResetEmail(email: email)`.
- `SnackBar` konfirmasi dengan kalimat netral: "Jika email terdaftar, tautan reset telah dikirim. Cek juga folder spam." (⚠️ perilaku Firebase terhadap email tidak terdaftar diuji saat pengujian).
- Pergantian sandi terjadi di luar aplikasi (halaman web dari tautan email).
- Tombol dinonaktifkan selama proses dan beberapa detik sesudahnya.
- Teks bantuan: akun yang masuk dengan Google tidak memakai kata sandi.
- P2: tombol "Ubah kata sandi" di Profil untuk akun `provider == password`.

### 11.4 Edit profil (Tugas Kecil B, Job 12)
Lihat bagian 10.11. Profil dimuat dari Firestore (`ambilProfil`) dan dimuat ulang setelah perubahan lewat `AuthProvider`.

---

## 12. Pemetaan Modul ke Bukti di Aplikasi

> Tabel ini menjadi dasar tabel pemetaan di README. Nama file adalah target; sesuaikan dengan implementasi akhir.

| Job | Topik | Bukti di aplikasi | File (target) |
|---|---|---|---|
| 1 | Pengenalan Flutter | Proyek berjalan di emulator, folder `lib/` rapi, README cara menjalankan | `README.md`, struktur `lib/` |
| 2 | Dasar Dart | Null safety, `List`/`Map` (kategori, bahan), fungsi bantu terpisah (format durasi, label pedas/kesulitan, parser angka, `wilayahOf(origin)` berbasis `Map` kata kunci) | `utils/formatters.dart`, `utils/number_parser.dart` |
| 3 | OOP dan async | Class model dengan constructor dan `fromJson`/`toMap`; `async/await` dan `try-catch` di service | `models/*.dart`, `services/*.dart` |
| 4 | Widget | `MaterialApp`, `Scaffold`, `AppBar`; Stateless + Stateful; `Text`, `Image.network`, tombol | `main.dart`, `screens/*.dart` |
| 5 | Layout dasar | Detail Resep: `Stack`, `Column`, `Row`, `Container`, `Padding`, `Expanded` | `screens/recipe_detail_screen.dart` |
| 6 | Layout responsif, reusable | `GridView` (Jelajah), `ListView` (bahan, langkah), widget `RecipeCard`, `CategoryChip`, `IngredientTile`, `StepTile`, `NutritionCard`, `SourceBadge`; `SafeArea`/`MediaQuery` | `widgets/*.dart` |
| 7 | Form dan validasi | `Form` + `GlobalKey` + validator (Registrasi, Login, Form Resep, Edit Profil), `Dropdown`, `Radio`, `Checkbox`, `Switch`, `AlertDialog`, `SnackBar`, date picker bila dipakai | `screens/register_screen.dart`, `recipe_form_screen.dart` |
| 8 | Navigasi | ≥ 5 halaman, named route, kirim/kembalikan data, navigasi bawah setara Drawer | `config/routes.dart`, `screens/main_shell.dart` |
| 9 | State management | `ChangeNotifier` + `Provider`: auth, resep, favorit, catatan, pengaturan | `providers/*.dart` |
| 10 | Penyimpanan lokal | SharedPreferences (pengaturan); sqflite/Hive (cache, favorit) dengan repository | `providers/settings_provider.dart`, `services/local_db_service.dart` |
| 11 | REST API dan JSON | `http`, `fromJson`, `FutureBuilder`, loading/empty/error, timeout, HTTPS | `services/recipe_api_service.dart`, `screens/recipe_detail_screen.dart` |
| 12 | Auth dan Firebase | Registrasi, login, logout, lupa sandi, edit profil; profil dan CRUD di Firestore | `services/auth_service.dart`, `services/firestore_service.dart` |
| API | Layanan cloud | Kunci/konfigurasi di satu file, dicatat di README, HTTPS, timeout | `config/api_config.dart` |

**Catatan implementasi Job 11:** karena arsitektur memakai Provider, pastikan **`FutureBuilder`** dipakai nyata di setidaknya Detail Resep (memanggil `provider.loadDetail(...)`), tidak hanya `Consumer`.

**Paket di `pubspec.yaml`:** wajib `provider`, `shared_preferences`, `sqflite` (atau `hive`), `http`, `firebase_core`, `firebase_auth`, `cloud_firestore`. Tambahan: `google_sign_in`, serta paket pendukung seperlunya (misalnya `path`, `intl`). Semua paket tambahan dicatat di README.

---

## 13. Persyaratan Non-Fungsional

| Aspek | Persyaratan |
|---|---|
| Kemudahan menjalankan | Jalan setelah `flutter pub get` tanpa mengubah kode; `firebase_options.dart` dan `google-services.json` disertakan |
| Keamanan | Tidak ada service account atau kata sandi pribadi di ZIP; aturan Firestore terpasang; seluruh permintaan HTTPS; konfigurasi API di satu file dan dicatat di README (API ini tanpa kunci) |
| Ketahanan | Timeout (10–15 detik, diatur di `api_config.dart`), state loading/kosong/error, cache dan seed saat offline |
| Tampilan | Tidak overflow pada ponsel lazim; uji minimal tiga ukuran emulator; tema terang dan gelap terbaca |
| Kode | Penamaan jelas, tanpa kode berulang, satu form untuk tambah dan ubah, widget dipecah per bagian |
| Orisinalitas | Sumber luar (API, repo, paket, contoh kode) dicantumkan di README beserta tautan; kode ditulis ulang dan dipahami anggota |
| Performa | Resep API dimuat sekali lalu di-cache (2 permintaan); `GridView` membangun item secara malas; tidak ada pembacaan Firestore berulang yang tidak perlu |

---

## 14. Pembagian Kerja Tiga Anggota

**Anggota A:** `[nama / NIM]` — Backend
**Anggota B:** `[nama / NIM]` — Frontend dan UI/UX
**Anggota C:** `[nama / NIM]` — Integrator (penghubung frontend dan backend)

### 14.1 Anggota A — Backend (Firebase, data, service)

| Area | Tanggung jawab |
|---|---|
| Firebase | Buat proyek, FlutterFire CLI (`firebase_options.dart`), aktifkan Email/Password dan Google, daftarkan SHA-1 semua anggota |
| Auth | `AuthService`: registrasi, login, logout, reset password, Google Sign-In, ambil dan ubah profil |
| Firestore | `FirestoreService`: CRUD `resep`, `pengguna`, `favorit`, `catatan`; aturan keamanan |
| REST API | `RecipeApiService`: kategori, daftar, detail; timeout, HTTPS, penanganan error; uji parameter ⚠️ |
| Model | Seluruh `models/` dengan `fromJson`/`toMap` dan parser toleran |
| Lokal | `LocalDbService` (sqflite/Hive), skema tabel cache |
| Repository | `RecipeRepository`, `FavoriteRepository`, `NoteRepository`: menggabungkan API + Firestore + cache; strategi sinkronisasi; seed JSON |
| Konfigurasi | `api_config.dart` |
| Dokumen | README: cara menjalankan, akun uji, konfigurasi Firebase dan API |

### 14.2 Anggota B — Frontend dan UI/UX

| Area | Tanggung jawab |
|---|---|
| Desain | Wireframe (low-fidelity) dan mockup (high-fidelity), palet, tipografi |
| Tema | `app_theme.dart` terang dan gelap |
| Navigasi | `routes.dart`, `MainShell` dengan `BottomAppBar` dan tombol tengah, `IndexedStack` |
| Halaman | Seluruh `screens/`: Login, Registrasi, Jelajah, Detail (Opsi B), Favorit, Resepku, Form Resep, Mode Memasak, Profil, Edit Profil |
| Widget | `RecipeCard`, `CategoryChip`, `SourceBadge`, `IngredientTile`, `StepTile`, `NutritionCard`, `LoadingView`, `ErrorView`, `EmptyView` |
| Kualitas tampilan | Responsivitas, uji overflow di beberapa ukuran, placeholder gambar, `errorBuilder` |
| Dokumen | README: daftar halaman dan folder `screenshots/` |

### 14.3 Anggota C — Integrator

| Area | Tanggung jawab |
|---|---|
| Provider | `AuthProvider`, `RecipeProvider`, `FavoriteProvider`, `NoteProvider`, `SettingsProvider`: state, loading, error, aksi |
| Pengaturan | SharedPreferences, pemuatan sebelum `runApp`, hapus cache |
| Integrasi | Menyambungkan layar B ke Provider dan Provider ke repository A; integrasi dilakukan **bertahap**, bukan di akhir |
| Alur antarhalaman | `arguments`, `Navigator.pop(result)`, perpindahan tab setelah tambah resep |
| Utilitas | `utils/`: formatter, parser angka, validator, penerjemah pesan error |
| Pengujian | Skenario uji ujung ke ujung, pengujian silang, catatan hasil |
| Dokumen | README: tabel pemetaan modul ke file dan layar, daftar sumber luar, kontrak method |
| Fasilitator | Memimpin sesi saling menjelaskan kode |

### 14.4 Tugas bersama

- Menyepakati model dan kontrak di hari pertama (bagian 20).
- Membaca lab sheet Job 7, 11, dan 12 bersama dan memastikan komponen materi terbukti.
- Pengujian silang: A menguji layar, B menguji state loading/error, C menguji alur dari awal sampai akhir.
- Menjalankan aplikasi di komputer lain sebelum mengumpulkan.
- Satu sesi saling menjelaskan kode (semua anggota harus bisa menjelaskan bagian mana pun saat demo).

### 14.5 Aturan kerja

- **Git:** satu repositori, satu branch per anggota, penggabungan lewat pull request.
- **Kepemilikan folder:** A → `models/`, `services/`, `repositories/`; C → `providers/`, `utils/`; B → `screens/`, `widgets/`, `config/routes.dart`, `config/app_theme.dart`.
- **Aturan emas:** B tidak memanggil repository atau service; A tidak menyentuh UI.
- **Perubahan kontrak** (nama method, field model) harus diberitahukan ke semua anggota sebelum digabung.
- **Beban:** A paling berat. Jika A mepet, `LocalDbService` dan logika sinkronisasi dapat dipindah ke C; C memiliki ruang karena Provider relatif ringan.

### 14.6 Pembagian README

| Bagian | Penulis |
|---|---|
| Cara menjalankan, akun uji, konfigurasi Firebase dan API | A |
| Daftar halaman, folder `screenshots/` | B |
| Tabel pemetaan modul, sumber luar, kontrak method | C |

### 14.7 Pembagian slide PPT (12–16 slide)

| Slide | Isi | Penanggung jawab |
|---|---|---|
| 1 | Judul, kelompok, nama dan NIM | B |
| 2 | Latar belakang, masalah, tujuan | B (dibantu A, C) |
| 3 | Daftar fitur dan pembagian tugas | B |
| 4 | Rancangan antarmuka low-fi dan hi-fi | B |
| 5 | Arsitektur dan alur data (Firebase, REST API) | A (diagram: C) |
| 6 | Layanan cloud: BaaS (Firebase) di public cloud, alasan memilih | A |
| 7 | Struktur folder dan model data | A |
| 8 | Widget dan layout (Job 4, 5) | B |
| 9 | List, custom widget (Job 6) | B |
| 10 | Navigasi (Job 8) | B |
| 11 | State management (Job 9) | C |
| 12 | Penyimpanan lokal (Job 10) | C (sqflite/Hive: A) |
| 13 | Autentikasi dan Firestore | A |
| 14 | Integrasi REST API: endpoint, model, loading, error, keamanan | A |
| 15 | Pengujian: skenario, hasil, kendala | C (hasil dari semua) |
| 16 | Kesimpulan, keterbatasan, pengembangan | Bersama |

Setiap slide implementasi memuat tangkapan layar, nama file, dan potongan kode kunci.

---

## 15. Linimasa (sebagai patokan; tenggat resmi mengikuti pengumuman dosen)

| Minggu | Target |
|---|---|
| 1 | Sepakati model dan kontrak Provider; setup Firebase dan proyek; uji parameter API ⚠️; wireframe; model dan **repository/Provider dummy** agar B dapat langsung membangun layar |
| 2 | Auth (email) dan profil; `RecipeApiService`; Jelajah dan Detail dengan data dummy → data nyata; pengaturan dan tema |
| 3 | CRUD Resep Komunitas di Firestore; cache lokal; favorit dan catatan; Form Resep; sinkronisasi sederhana; **target internal: service asli siap** |
| 4 | Google Sign-In, Mode Memasak, filter lanjutan; pengujian silang; README, screenshot, PPT; uji di komputer lain; `flutter clean` dan ZIP |

Urutan prioritas A: model dan repository dummy → Auth → REST API → CRUD Firestore → cache lokal → sinkronisasi (terakhir dan paling sederhana).

---

## 16. Rencana Pengujian

### 16.1 Skenario uji (dicatat hasilnya untuk slide 15)

| ID | Skenario | Diharapkan |
|---|---|---|
| U1 | Registrasi dengan email yang sudah terdaftar | Pesan error yang sesuai |
| U2 | Registrasi dengan sandi terlalu pendek / konfirmasi tidak sama | Validator menolak |
| U3 | Login dengan email salah / sandi salah | Pesan error yang sesuai |
| U4 | Lupa kata sandi: email kosong, tidak valid, tidak terdaftar, terdaftar | Validasi dan pesan netral; email diterima untuk akun terdaftar |
| U5 | Edit profil: nama kosong, telepon tidak valid | Validator menolak; perubahan tersimpan di Firestore |
| U6 | Kategori dan daftar resep dimuat | Grid tampil; seluruh 190 resep termuat (2 halaman API); muat ulang dengan tarik layar berjalan |
| U7 | Pencarian dan setiap filter (wilayah, jenis hidangan, kesulitan, pedas), kombinasi filter, Reset, hasil kosong | Hasil sesuai, jumlah pada tombol "Terapkan" cocok dengan daftar, resep komunitas ikut tersaring |
| U8 | API dimatikan / mode pesawat | Cache dan seed tampil; error dengan tombol coba lagi |
| U9 | Detail Resep: ganti porsi, pindah tab | Jumlah bahan terhitung ulang; status tidak hilang |
| U10 | Tambah resep: kosongkan field wajib | Validator menolak |
| U11 | Tambah resep valid | Tersimpan, pindah ke Resepku, `SnackBar` muncul |
| U12 | Ubah resep, tekan Kembali tanpa simpan | Dialog "Buang perubahan?" |
| U13 | Hapus resep | Dialog konfirmasi; hilang dari daftar |
| U14 | **Dua akun:** akun 1 membuat resep, akun 2 melihatnya | Tampil di Jelajah dengan "oleh {akun 1}"; akun 2 tidak melihat menu ubah/hapus; aturan Firestore menolak ubah dari akun 2 |
| U15 | Favorit resep orang lain lalu resep dihapus pembuatnya | Pesan "sudah dihapus", tidak ada layar error |
| U16 | Mode Memasak: maju, mundur, keluar, resep tanpa langkah | Konfirmasi keluar; tombol nonaktif bila tanpa langkah |
| U17 | Mode gelap dan ukuran teks | Berlaku di seluruh aplikasi, bertahan setelah aplikasi ditutup |
| U18 | Hapus cache | Data akun tetap ada di Firestore |
| U19 | Google Sign-In (di perangkat pengembang) | Profil dibuat otomatis dengan nama dari Google; logout lalu login memunculkan pemilih akun |
| U20 | Gambar URL rusak / kosong | Placeholder, tidak ada layar merah |
| U21 | Tiga ukuran layar emulator | Tidak ada overflow |
| U22 | ZIP diekstrak di komputer lain lalu `flutter pub get` dan jalan | Aplikasi berjalan |

### 16.2 Perintah uji API (PowerShell)

Gunakan `curl.exe` atau `Invoke-RestMethod` (alias `curl` di PowerShell bukan curl asli).

```powershell
$b = "https://api-resep-masakan.vercel.app/api/v1"

(Invoke-RestMethod "$b/categories").data | Format-Table name, slug, recipeCount
(Invoke-RestMethod "$b/recipes?scope=INDONESIA&limit=5").data | Format-Table name, origin, difficulty
Invoke-RestMethod "$b/recipes/rendang-daging-khas-minang" | ConvertTo-Json -Depth 10

# Muat semua resep (2 halaman) dan periksa sebaran
$p1 = Invoke-RestMethod "$b/recipes?scope=INDONESIA&limit=100&page=1"
$p2 = Invoke-RestMethod "$b/recipes?scope=INDONESIA&limit=100&page=2"
$all = @($p1.data) + @($p2.data)
$all.Count                                              # 190
$all | Group-Object difficulty | Select-Object Name, Count
$all | Group-Object spicinessLevel | Select-Object Name, Count
$all | Group-Object { $_.cuisineType.name } | Select-Object Name, Count
```

---

## 17. Risiko dan Mitigasi

| Risiko | Dampak | Mitigasi |
|---|---|---|
| API pihak ketiga mati, berubah, atau dibatasi | Konten API tidak tampil | Cache, seed JSON, Resep Komunitas, state error jelas; uji bersama sehari sebelum pengumpulan |
| Dokumentasi API tidak sesuai data asli | Parser crash | Model mengikuti respons nyata, semua angka diparse toleran dan nullable |
| Data `origin` dari API tidak konsisten | Filter wilayah meleset | `wilayahOf` berbasis kata kunci, kelompok "Tanpa daerah khusus", dan uji terhadap seluruh 190 resep |
| Google Sign-In gagal di komputer penguji (SHA-1) | Fitur tambahan tidak jalan | Email tetap jalur utama; daftarkan SHA-1 semua; opsi keystore proyek; bukti screenshot |
| Sinkronisasi Firestore dan cache rumit | Bug data tidak konsisten | Strategi sederhana (baca lokal, tulis ke keduanya), dikerjakan paling akhir |
| A terlambat (beban terberat) | Integrasi mundur | Repository dummy sejak awal, tenggat internal "service asli siap", pindahkan tugas ke C bila perlu |
| Konfigurasi Firebase gagal di komputer lain | Aplikasi tidak jalan | Sertakan `firebase_options.dart` dan `google-services.json`; uji di komputer lain |
| Aturan Firestore kedaluwarsa atau salah | Baca/tulis ditolak saat demo | Pasang aturan final lebih awal dan uji dengan dua akun |
| Konten tanpa moderasi | Isi atau URL gambar tidak pantas | Dicatat sebagai keterbatasan dan rencana pengembangan |
| Overflow layar | Nilai tampilan turun | Uji tiga ukuran, `SafeArea`, `SingleChildScrollView`, `Expanded` |
| ZIP tidak bersih / nama berkas salah | Pengurangan nilai | Checklist bagian 19 |
| Anggota tidak paham bagian lain | Nilai demo | Sesi saling menjelaskan kode |

---

## 18. Keputusan

### 18.1 Sudah diputuskan

1. Sumber utama: `api-resep-masakan`, cakupan `scope=INDONESIA`. TheMealDB tidak dipakai.
2. Resep Komunitas **publik** (terbaca semua pengguna login), hanya pemilik yang boleh mengubah dan menghapus.
3. Atribusi: lencana sumber di kartu; "Dibuat oleh {nama}" atau "Sumber: api-resep-masakan" di Detail.
4. Gambar resep **hanya via URL**; tidak ada unggah berkas.
5. Beranda dan Daftar Resep digabung menjadi satu tab **Jelajah**.
6. Navigasi: 4 tab + 1 tombol aksi tengah; **tanpa Drawer**; pengaturan menyatu di Profil.
7. Detail Resep memakai **Opsi B** (header ringkas, empat tab dengan isi kondisional).
8. Setelah **tambah** resep → pindah ke tab Resepku; setelah **ubah** → tetap di tempat.
9. Fitur opsional yang dikerjakan: **Mode Memasak saja**. Jelajah Daerah dan Daftar Belanja dikeluarkan.
10. Profil: nama dan telepon bisa diedit; email dan foto tidak; reset sandi via email sesuai Job 12.
11. Google Sign-In ditambahkan sebagai fitur tambahan, dengan email tetap jalur utama.
12. Nama koleksi mengikuti lab sheet: `pengguna`, dengan tambahan `resep`.
13. Seluruh 190 resep API dimuat sekali dan di-cache; pencarian dan filter dijalankan **di aplikasi**, bukan lewat parameter API.
14. Filter lanjutan final: **wilayah, jenis hidangan, kesulitan, pedas**. Filter kalori dan filter waktu memasak **tidak dibuat**. Kalori hanya tampil di tab Gizi pada Detail Resep.

### 18.2 Masih terbuka ⚠️

| Keputusan | Opsi | Batas waktu |
|---|---|---|
| Penyimpanan lokal | sqflite (default) atau Hive | Hari pertama |
| Label tingkat pedas 0–3 (Tidak pedas / Ringan / Sedang / Pedas) | Verifikasi dengan melihat contoh resep tiap tingkat | Minggu 1 |
| Keystore debug bersama untuk Google Sign-In | Pakai atau tidak | Minggu 3–4 |
| Tombol acak, menu ubah/hapus di AppBar Detail, "Ubah kata sandi" di Profil (P2) | Dikerjakan atau dilewati | Minggu 4 |
| Tenggat dan tempat pengumpulan | Mengikuti pengumuman dosen | – |

---

## 19. Produk yang Dikumpulkan dan Checklist

### ZIP — `TIN6145_ProyekAkhir_Kelompok<N>_ResepNusantara.zip`
- [ ] Berisi `lib/`, `assets/`, `android/`, `pubspec.yaml`, dan berkas pendukung
- [ ] `flutter clean` sudah dijalankan; **tanpa** `build/` dan `.dart_tool/`
- [ ] `README.md`: nama aplikasi, anggota, langkah menjalankan, akun uji, tabel pemetaan modul ke file dan layar, daftar sumber luar, catatan konfigurasi API
- [ ] Folder `screenshots/` berisi tangkapan layar tiap halaman utama
- [ ] `firebase_options.dart` dan `google-services.json` ikut; **tidak** ada service account, kata sandi pribadi, atau keystore rilis
- [ ] `pubspec.yaml` memuat semua paket wajib
- [ ] Aplikasi berjalan setelah `flutter pub get` di komputer lain

### PPT — `TIN6145_ProyekAkhir_Kelompok<N>_ResepNusantara.pptx`
- [ ] 12–16 slide mengikuti struktur dosen (bagian 14.7)
- [ ] Setiap slide implementasi memuat tangkapan layar, nama file, dan potongan kode
- [ ] Menjelaskan model layanan dan deployment cloud (Firebase sebagai BaaS di public cloud)

### Pengumpulan
- [ ] ZIP dan PPT dikumpulkan sekaligus oleh satu perwakilan
- [ ] Nama berkas sesuai format
- [ ] Siap demo dan tanya jawab; setiap anggota dapat menjelaskan bagian mana pun

---

## 20. Lampiran A — Kontrak Awal Antar Lapisan (usulan, difinalkan di hari pertama)

Nama method dan state di bawah menjadi kesepakatan tertulis antar A, B, dan C. Perubahan harus diberitahukan ke semua anggota.

**AuthProvider** (C) — state: `user`, `profile`, `isLoading`, `errorMessage`
`login(email, password)`, `register(email, password, nama, telepon)`, `signInWithGoogle()`, `resetPassword(email)`, `logout()`, `updateProfile(nama, telepon)`

**RecipeProvider** (C) — state: `categories`, `recipes`, `communityRecipes`, `myRecipes`, `filter`, `filteredRecipes`, `isLoading`, `errorMessage`
`loadCategories()`, `loadRecipes({refresh})` (memuat semua halaman API lalu cache), `applyFilter(filter)`, `loadDetail(source, id)`, `addRecipe(recipe)`, `updateRecipe(recipe)`, `deleteRecipe(id)`, `loadMyRecipes()`

**FavoriteProvider** (C) — state: `favorites`
`isFavorite(key)`, `toggleFavorite(recipe)`, `removeFavorite(key)`, `loadFavorites()`

**NoteProvider** (C) — `getNote(key)`, `saveNote(key, text)`

**SettingsProvider** (C) — state: `themeMode`, `textScale`
`toggleDarkMode(bool)`, `setTextScale(value)`, `clearCache()`

**Repository** (A) — `getCategories()`, `getAllApiRecipes()`, `getApiRecipeDetail(slug)`, `getCommunityRecipes(limit)`, `getMyRecipes(uid)`, `saveRecipe(recipe)`, `deleteRecipe(id)`, `getFavorites(uid)`, `saveFavorite(item)`, `removeFavorite(key)`, `getNote(uid, key)`, `saveNote(uid, key, text)`. Semua mengembalikan `Future` dan melempar exception yang terdefinisi (misalnya `NetworkException`, `TimeoutException`, `NotFoundException`, `PermissionException`).

---

## 21. Lampiran B — Sumber Luar yang Dicantumkan di README

| Sumber | Penggunaan |
|---|---|
| `api-resep-masakan` (github.com/Aldikurniawan19/api-resep-masakan) | Data resep Nusantara (REST API publik) |
| Dokumentasi FlutterFire dan Firebase | Auth, Firestore, Google Sign-In |
| Dokumentasi paket `provider`, `shared_preferences`, `sqflite`/`hive`, `http`, `google_sign_in` | Implementasi |
| Lab sheet TIN6145 Job 1–12 | Pola kode dasar |
| Seed JSON di `assets/seed/` | Salinan sebagian data API, untuk mode offline |

Kode dari sumber lain wajib ditulis ulang, dipahami anggota, dan dicantumkan beserta tautannya.
