# CALOREAT

[![CI](https://github.com/pbp-kelompok-d4/CALOREAT-mobile/actions/workflows/main.yaml/badge.svg)](https://github.com/pbp-kelompok-d4/CALOREAT-mobile/actions/workflows/main.yaml)

## Anggota Kelompok
2506584893 - Andranu Dhawy Purditya

2506592125 - Nathanael Orrick Hatmoko

2506612814 - Samuel Haganta Surbakti

2506618881 - Muhammad Fachri Novelino

2506656936 - Kusuma Putra Abdillah Adhimaya

## Deskripsi Aplikasi:
CALOREAT adalah aplikasi pemantau nutrisi dan kalkulator kalori harian berbasis Flutter yang menghadirkan pengalaman pengelolaan pola makan sehat langsung dari perangkat mobile. Aplikasi ini membantu pengguna mencatat asupan kalori (calorie intake) dan makronutrisi (karbohidrat, protein, dan lemak) secara cepat dan praktis, sekaligus menjaga konsistensi harian melalui target kalori personal dan pencatatan streak.

Mengusung prinsip Sustainable Living, CALOREAT Mobile tidak hanya berfokus pada kesehatan personal, tetapi juga mendorong kebiasaan konsumsi yang lebih bijak dan ramah lingkungan—termasuk pemahaman dampak lingkungan  serta pencegahan food waste. Melalui integrasi Food Catalog, Calorie Tracker, Portion Guide berbasis panduan Isi Piringku, pengguna dapat mengatur takaran porsi makan yang ideal sesuai kebutuhan gizi tanpa pembelian berlebih, kapan saja dan di mana saja.

## Tautan Penting
- Link Figma : https://www.figma.com/design/URF88q06htUJHL5Ft8GSpO/Caloreat-Mobile?node-id=0-1&t=6lXdprLIPiPiZoZx-1
- Promotional Video: https://drive.google.com/file/d/18r57w7tPlM-XRLzqow1eJAsKnB7_8RMs/view?usp=sharing

## Daftar Modul

- Halaman Autentikasi, Profil dan Admin Portal: Halaman login, register, profil pengguna, dan admin portal untuk mengelola pengguna serta basis data makanan. (Samuel Haganta Surbakti)

- Homepage, AppBar & Navigation Bar: Halaman utama yang menampilkan ringkasan kalori dan makronutrisi harian, daily streak, pencarian cepat makanan, catatan makan, edukasi singkat pola makan sehat, halaman Reviews dari pengguna, serta AppBar dan navigation bar untuk navigasi aplikasi. (Andranu Dhawy Purditya)

- Kalkulator & Pelacak Kalori: Pengguna dapat menghitung kebutuhan kalori harian (BMR/TDEE) serta mencatat asupan makanan harian secara teratur. (Nathanael Orrick Hatmoko)

- Katalog Nutrisi Makanan: Menyajikan daftar bahan dan menu makanan beserta detail informasi kandungan gizi sehat seperti makronutrisi (protein, karbohidrat, lemak) dan mikronutrisi (vitamin, mineral). (Muhammad Fachri Novelino)

- Panduan Porsi Makan Sehat: Menyajikan panduan takaran dan ukuran porsi makanan yang ideal untuk dikonsumsi harian sesuai kebutuhan gizi pengguna. (Kusuma Putra Abdillah Adhimaya)

## Setup Instruction
1. Unduh `Flutter SDK` (Dart `^3.12.2`) sesuai sistem operasi melalui halaman resmi: [Install Flutter](https://docs.flutter.dev/get-started/install).
2. Ekstrak arsip Flutter SDK ke direktori yang diinginkan.
3. Tambahkan direktori `flutter/bin` ke environment variable **`PATH`** agar perintah `flutter` dan `dart` dapat diakses dari terminal.
4. Verifikasi instalasi dengan menjalankan perintah berikut di terminal:
   ```bash
   flutter doctor
   ```
   Jika terdapat lisensi Android yang belum disetujui, jalankan:
   ```bash
   flutter doctor --android-licenses
   ```
5. Clone repositori lalu masuk ke direktori proyek:
   ```bash
   git clone https://github.com/pbp-kelompok-d4/CALOREAT-mobile.git
   cd CALOREAT-mobile
   ```
6. Unduh seluruh dependensi proyek:
   ```bash
   flutter pub get
   ```
7. Generate berkas serialisasi JSON (`*.g.dart`) dan adapter Hive (`lib/hive/*.g.dart`):
   ```bash
   dart run build_runner build --delete-conflicting-outputs
   ```
8. Pastikan tidak ada error atau peringatan pada kode:
   ```bash
   flutter analyze
   ```
9. Cek perangkat/emulator yang tersedia:
   ```bash
   flutter devices
   ```
10. Jalankan aplikasi pada emulator, perangkat fisik, atau browser yang tersedia (secara default sudah terhubung ke backend PWS):
    ```bash
    flutter run
    ```

## How to Connect to the Backend

Aplikasi CALOREAT Mobile berkomunikasi dengan backend Django REST Framework melalui `apiBaseUrl` pada [`lib/config.dart`](lib/config.dart), yang secara **default** mengarah ke server PWS:
- **Repository Backend:** [https://github.com/pbp-kelompok-d4/CALOREAT](https://github.com/pbp-kelompok-d4/CALOREAT)
- **Deployed Backend (PWS):** `https://muhammad-fachri54-caloreat.pws.cs.ui.ac.id`

### Prasyarat Backend Lokal & Code Generation
1. Jika ingin menjalankan backend secara lokal, di repositori **Django** (`CALOREAT`) pastikan dependensi terpasang, migrasi sudah dijalankan (termasuk `rest_framework.authtoken` dan tabel cache `caloreat_cache`), dan buat akun `superuser` bila perlu mengelola Portion Guide / moderasi Reviews:
   ```bash
   pip install -r requirements.txt
   python manage.py migrate
   python manage.py createsuperuser
   ```
2. Di repositori **Flutter** (`CALOREAT-mobile`), pastikan berkas hasil code generation (`json_serializable` & `hive_ce_generator`) sudah diperbarui:
   ```bash
   flutter pub get
   dart run build_runner build --delete-conflicting-outputs
   ```

### 1. Django Sudah Deploy di PWS (Default)

```bash
# Menjalankan Flutter secara lokal terhadap backend PWS
flutter run

# Membangun APK release yang mengarah ke backend PWS
flutter build apk --release --dart-define=API_BASE_URL=https://muhammad-fachri54-caloreat.pws.cs.ui.ac.id
```

### 2. Django Lokal + Emulator Android
Pastikan `10.0.2.2` sudah terdaftar di `ALLOWED_HOSTS` pada `caloreat/settings.py`.

```bash
# Terminal 1 (di repositori Django CALOREAT)
python manage.py runserver

# Terminal 2 (di repositori Flutter CALOREAT-mobile)
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000
```

### 3. Django Lokal + Chrome / Flutter Web
```bash
# Terminal 1 (di repositori Django CALOREAT)
python manage.py runserver

# Terminal 2 (di repositori Flutter CALOREAT-mobile)
flutter run -d chrome --dart-define=API_BASE_URL=http://localhost:8000
```

### 4. Django Lokal + Perangkat Android Fisik (via `adb`)
Aktifkan **USB Debugging** pada perangkat Android dan hubungkan ke PC via USB.

```bash
# Terminal 1 (di repositori Django CALOREAT)
python manage.py runserver

# Terminal 2 (di repositori Flutter CALOREAT-mobile)
adb reverse tcp:8000 tcp:8000
flutter run --dart-define=API_BASE_URL=http://localhost:8000
```

## Daftar REST API Endpoint

Base path: `/api/v1/` pada backend Django CALOREAT. Untuk endpoint yang membutuhkan autentikasi, dapatkan token melalui `POST /api/v1/auth/token/` lalu kirim header `Authorization: Token <token>` dengan format request/response JSON.

| No | Endpoint | Method | Fungsi |
|----|----------|--------|--------|
| 1 | `/api/v1/auth/register/` | `POST` | Membuat akun baru |
| 2 | `/api/v1/auth/token/` | `POST` | Memverifikasi username dan password, lalu mengembalikan auth token |
| 3 | `/api/v1/auth/logout/` | `POST` | Menghapus token di server (mengakhiri sesi) |
| 4 | `/api/v1/auth/me/` | `GET` | Mengambil data akun yang sedang login |
| 5 | `/api/v1/catalog/` | `GET` | Mengambil daftar katalog makanan, pencarian (`?q=`), pagination (`?page=`), serta detail makro dan mikronutrisi |
| 6 | `/api/v1/reviews/` | `GET` | Mengambil daftar ulasan pengguna, mendukung filter rating (`?star=1`–`5`) dan ulasan milik sendiri (`?mine=true`) |
| 7 | `/api/v1/reviews/` | `POST` | Membuat ulasan baru untuk pengguna yang sedang login |
| 8 | `/api/v1/reviews/<uuid:review_id>/` | `GET` | Mengambil detail satu ulasan berdasarkan `review_id` |
| 9 | `/api/v1/reviews/<uuid:review_id>/` | `PUT`, `PATCH` | Mengedit ulasan milik sendiri |
| 10 | `/api/v1/reviews/<uuid:review_id>/` | `DELETE` | Menghapus ulasan (pembuat ulasan atau superuser) |
| 11 | `/api/v1/portion-guides/` | `GET`, `HEAD` | Mengambil daftar panduan porsi. Bisa difilter dengan `?meal_type=` (`breakfast`, `lunch`, `dinner`, `snack`). Respons berisi `nutrition_needs`, `meal_targets`, dan `guides` (serta `personalized_portions` jika user login dan profil kalorinya lengkap). Dapat diakses publik. |
| 12 | `/api/v1/portion-guides/` | `POST` | Membuat panduan porsi baru. Hanya untuk staff. Mengembalikan data guide dengan status 201. |
| 13 | `/api/v1/portion-guides/<int:guide_id>/` | `GET`, `HEAD` | Mengambil detail satu panduan porsi, termasuk `personalized_portions` jika tersedia. Dapat diakses publik. Mengembalikan 404 jika id tidak ditemukan. |
| 14 | `/api/v1/portion-guides/<int:guide_id>/` | `PUT` | Mengubah seluruh data panduan porsi (semua field wajib dikirim). Hanya untuk staff. |
| 15 | `/api/v1/portion-guides/<int:guide_id>/` | `PATCH` | Mengubah sebagian data panduan porsi (cukup kirim field yang diubah). Hanya untuk staff. |
| 16 | `/api/v1/portion-guides/<int:guide_id>/` | `DELETE` | Menghapus panduan porsi. Hanya untuk staff. Mengembalikan status 204 tanpa isi. |
| 17 | `/api/v1/calorie/profile/` | `GET`, `PUT`, `PATCH` | Membaca atau memperbarui profil kalori (`sex`, `birth_date`, `height_cm`, `weight_kg`, `activity_level`, `goal`) beserta target BMR/TDEE dan kalori harian |
| 18 | `/api/v1/calorie/entries/` | `GET`, `POST` | Mengambil daftar catatan makan berdasarkan `?date=YYYY-MM-DD`, atau menambahkan catatan baru (wajib: `meal`, `name`, `grams`, `kcal_100g`; opsional: `date`, `brand`, `off_code`, `protein_100g`, `carbs_100g`, `fat_100g`, `nutriscore`) |
| 19 | `/api/v1/calorie/entries/<int:entry_id>/` | `GET`, `PUT`, `PATCH`, `DELETE` | Melihat, mengubah, atau menghapus catatan makan milik pengguna yang sedang login |
| 20 | `/api/v1/calorie/summary/` | `GET` | Mengambil ringkasan kalori dan makronutrisi harian (`?date=YYYY-MM-DD`) |
| 21 | `/api/v1/calorie/summary/week/` | `GET` | Mengambil ringkasan kalori 7 hari terakhir (`?end=YYYY-MM-DD`) |
| 22 | `/api/v1/calorie/foods/search/` | `GET` | Mencari produk makanan melalui Open Food Facts (`?q=<query>&page=1`; dapat terkena rate limit/throttling) |
| 23 | `/api/v1/calorie/foods/barcode/<str:code>/` | `GET` | Mencari informasi produk makanan berdasarkan barcode melalui Open Food Facts |

API Documentation (swagger): https://muhammad-fachri54-caloreat.pws.cs.ui.ac.id/api/docs/

## Peran Pengguna Aplikasi

- **Guest User**
  Dapat mengakses halaman Home, mencari dan menelusuri informasi gizi pada Food Catalog, melihat referensi takaran porsi, membaca dan memfilter ulasan pengguna di halaman Reviews (read-only), serta melakukan pendaftaran akun baru atau masuk ke akun yang sudah ada.

- **Authenticated User**
  Memiliki seluruh akses Guest disertai fitur personal yang tersinkronisasi dengan akun pada server PWS. Dapat melengkapi dan mengubah Profile, memantau ringkasan kalori, makronutrisi, dan daily streak di Home, mencatat serta mengelola asupan makan harian di Calorie Tracker, menggunakan Portion Guide yang dipersonalisasi, serta menambahkan, menghapus, dan memfilter ulasan miliknya sendiri pada halaman Reviews.

- **Superuser**
  Bertanggung jawab atas pengelolaan konten dan moderasi data pada ekosistem CALOREAT. Dapat menambah, mengubah, dan menghapus konten pada Portion Guide serta mengelola data katalog nutrisi, sekaligus memoderasi halaman Reviews dengan menghapus ulasan dari pengguna lain.

## Alur Pengintegrasian Data
Aplikasi CALOREAT Mobile terintegrasi dengan situs web CALOREAT yang di-deploy pada PWS (https://muhammad-fachri54-caloreat.pws.cs.ui.ac.id) melalui web service berbasis Django REST Framework (DRF). Komunikasi antara client Flutter dan backend Django berlangsung melalui protokol HTTP dengan pertukaran data berformat JSON, sehingga aplikasi mobile dan web berbagi satu basis data yang sama.

Saat pengguna berinteraksi di aplikasi mobile, Flutter mengirimkan request GET untuk mengambil data atau POST/PUT/PATCH/DELETE untuk mengirim perubahan data beserta sesi autentikasi. Di sisi backend, DRF memvalidasi request menggunakan serializer dan memeriksa hak akses melalui permission sebelum memproses data pada basis data, lalu mengembalikan respons JSON yang di-parse oleh Flutter ke dalam model Dart untuk ditampilkan ke UI.

## AI Disclosure

Dalam pengembangan **CALOREAT**, kelompok kami memanfaatkan AI secara bertanggung jawab sebagai alat bantu. Seluruh arsitektur, logika bisnis, integrasi antar-modul, dan pengujian akhir tetap diverifikasi serta dikendalikan penuh oleh anggota kelompok kami masing-masing.

### 1. Model dan Tools AI yang Digunakan
- **ChatGPT Luna 6**
- **Claude Opus 5.5**
- **Gemini 4 Neon** 

### 2. Tujuan Penggunaan
- **Interaktivitas Klien:** Membantu pembuatan JavaScript untuk menambah interaktivitas program kami.
- **Pembuatan Unit Test:** Mempercepat pembuatan unit test..
- **Styling & Responsivitas:** Membantu penyesuaian Layout CSS, dark theme, serta integrasi Tailwind CSS pada proyek kami.

### 3. Strategi Prompting
- **Context-First Prompting:** Kami selalu menyertakan konteks kode aktual dan deskripsi projek secara umum (`AGENT.md`) sebelum meminta saran implementasi agar kode yang dihasilkan sesuai dengan skema proyek.
- **Iterative & Modular Prompting:** Alih-alih meminta AI membuat satu halaman penuh sekaligus, kami memecah instruksi menjadi bagian-bagian kecil yang spesifik (contoh: Membuat widget lalu menyimpannya pada file terpisah sebelum digabungkan pada satu keseluruhan screen).
- **Verification-Driven Prompting:** Setiap kode yang dihasilkan AI langsung dijalankan `flutter analyze` dan `dart format .` untuk memeriksa jika ada kesalahan dan menjaga kerapihan kode.

### 4. Keterbatasan AI
Selama proses pengembangan, kami menemukan beberapa keterbatasan dari output AI yang harus diperbaiki secara manual:
- **Membuat kode yang redundant:** AI sering membuat kode yang sebenarnya tidak dibutuhkan sama sekali. Setiap kali AI selesai memberikan jawaban, kami tetap membaca setiap line untuk memastikan kode yang sudah dibuat memang dibutuhkan.
- **Kemampuan desain yang kurang:** Kemampuan desaign widget hasil buatan AI masih kurang bagus dan tidak menarik untuk dilihat.
- **Terlalu overcomplicated dalam mengerjakan tugas:** AI cenderung membuat pengerjaan tugas jadi terlalu berbelit-belit dan kompleks, sehingga mengurangi readability. Kami perlu mengarahkan AI untuk menyelesaikannya dengan lebih simpel.
- **Menggunakan endpoint yang salah:** AI salah dalam menggunakan endpoint API untuk API kami, sehingga kami harus memperbaiki secara manual.
