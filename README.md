# LastBite Mobile App

[Video Promosi Aplikasi](https://drive.google.com/file/d/1fHN2oINpdRfEsIq6-rtH-tOdgyAMXLVu/view?usp=drivesdk)

## 1. Nama dan NPM Anggota Kelompok
Kelompok A11:
- Salwa Alyani Naznin (2506622802)
- Khayla Syafira Ardiasih (2506656910)
- Fathir Atha Rizki Tasril (2506656734)
- Azzam Zawawi Al Rasyid (2506618723)
- Gde Maharta Putra Wicaksana Ridjasa (2506549051)

## 2. Deskripsi Aplikasi
LastBite Mobile adalah aplikasi marketplace penyelamatan makanan (food rescue) yang menghubungkan merchant makanan seperti bakery, kafe, dan restoran dengan pembeli di sekitar kampus dan area kos. Aplikasi ini dirancang khusus untuk menjual stok makanan surplus yang mendekati jam tutup toko. 

Merchant dapat menjual kelebihan makanan layak konsumsi tersebut dengan harga diskon 30–50% dalam bentuk Surprise Bag. Di sisi lain, pembeli dapat menikmati makanan berkualitas dengan harga hemat. Melalui alur ini, LastBite membantu mengurangi limbah makanan (food waste) sekaligus menekan jejak emisi karbon di lingkungan.

## 3. Daftar Modul dan Pembagian Kerja
- Modul Surprise Bag (Gde Maharta Putra Wicaksana Ridjasa):
  Mengelola inventaris paket makanan surplus harian. Merchant dapat membuat penawaran Surprise Bag (diskon 30–50%), mengedit harga diskon, stok, jam pickup, dan foto, menampilkan/menyembunyikan paket dari katalog, serta menghapus paket melalui halaman My Bags. Pengguna dapat melihat katalog makanan yang tersedia, melakukan pencarian, memfilter berdasarkan kategori dan harga, mengurutkan hasil, membuka detail paket, dan melanjutkan ke reservasi. Customer juga dapat menyimpan paket ke favorit (wishlist).

- Modul Order (Salwa Alyani Naznin):
  Mengelola alur pemesanan Surprise Bag dari awal reservasi hingga selesai. Merchant dapat memperbarui status pesanan (Pending, Ready to Pickup, Completed) dan memverifikasi pengambilan makanan dengan kode pickup unik. Customer dapat memantau riwayat pesanan aktif dan membatalkan pesanan yang belum diproses.

- Modul Merchant Store (Fathir Atha Rizki Tasril):
  Mengelola profil toko mitra (nama, deskripsi, alamat, jam operasional, kontak, dan foto). Merchant dapat membuat, mengedit, menonaktifkan, dan menghapus profil tokonya. Pengguna dapat mencari toko di direktori, menyaring berdasarkan radius 1/3/5 km dan toko yang sedang buka, mengganti lokasi pencarian dengan mengetik alamat (geocoding Nominatim) atau GPS, serta melihat toko di peta OpenStreetMap. Customer dapat menyimpan toko ke wishlist, melihat Surprise Bag yang tersedia di setiap toko, dan memberi rating bintang 1–5.

- Modul Community (Azzam Zawawi Al Rasyid):
  Menampung konten komunitas pengguna, yang terdiri dari ulasan toko setelah menyelesaikan pesanan (verified review) dan artikel tips penanganan makanan surplus (food hack), dilengkapi dengan fitur apresiasi upvote.

- Modul Eco Impact: Impact Journal & Green Wallet (Khayla Syafira Ardiasih):
  Mencatat dan menampilkan dampak lingkungan serta penghematan finansial customer. Menghitung akumulasi kilogram makanan terselamatkan, reduksi emisi CO2, ekuivalensi kilometer mobil, total rupiah yang dihemat (Green Wallet), grafik riwayat log dampak (dari pesanan otomatis maupun pencatatan manual), filter periode waktu mingguan/bulanan, dan sistem tingkatan gamifikasi pengguna.

## 4. Peran Pengguna (User Roles)
- Guest: Pengunjung umum yang belum masuk ke akun. Memiliki akses membaca (read-only) untuk melihat katalog Surprise Bag, peta lokasi toko, dan tips komunitas tanpa bisa bertransaksi.
- Customer: Konsumen terdaftar yang dapat memesan Surprise Bag, mengambil makanan di toko dengan kode pickup, mencatat log dampak lingkungan di Eco Impact, serta membuat ulasan dan tips di modul komunitas.
- Merchant: Pemilik usaha makanan terdaftar yang dapat mengelola profil toko, menginput stok Surprise Bag harian, dan memvalidasi kode pickup pesanan pembeli.

## 5. Alur Integrasi Mobile dan Situs Web (PWS) melalui Web Service Django REST Framework
Aplikasi mobile Flutter terhubung dengan situs web backend Django pada PWS melalui web service Django REST Framework (DRF) dengan format pertukaran data JSON:

- Autentikasi Pengguna: Flutter mengirimkan request HTTP POST berisi kredensial pengguna ke endpoint autentikasi Django. Backend memverifikasi data dan mengembalikan sesi login. Flutter menyimpan cookie sesi (sessionid dan csrftoken) menggunakan library pbp_django_auth agar sesi pengguna tetap aktif untuk request API berikutnya.
- Pengambilan Data (GET): Ketika aplikasi membuka halaman (seperti katalog makanan, riwayat pesanan, atau dasbor dampak lingkungan), Flutter mengirim HTTP GET ke endpoint Django REST Framework. Backend memvalidasi hak akses, mengambil data dari database, lalu mengubah data model tersebut menjadi format JSON menggunakan Django REST Framework serializers. Objek JSON tersebut kemudian dikonversi menjadi objek Dart di Flutter menggunakan fungsi fromJson untuk ditampilkan pada antarmuka aplikasi.
- Pengiriman Data (POST): Saat pengguna melakukan aksi penambahan data (seperti membuat pesanan baru atau mencatat log dampak manual), Flutter mengirimkan HTTP POST berisi payload JSON ke API endpoint Django. Web service Django REST Framework memproses validasi input data, menyimpannya ke database, lalu mengembalikan respons status keberhasilan (HTTP 200/201) agar tampilan Flutter dapat langsung diperbarui secara asinkron.

### Daftar Endpoint DRF (proyek web Django di PWS)
| Modul | Endpoint |
| --- | --- |
| Autentikasi | `POST /api/auth/login/`, `POST /api/auth/register/`, `POST /api/auth/logout/`, `GET /api/auth/me/` |
| Surprise Bag | `GET /api/surprise-bags/`, `GET /api/surprise-bags/catalog/`, `GET /api/surprise-bags/options/`, `GET /api/surprise-bags/<uuid>/`, `POST /api/surprise-bags/<uuid>/wishlist/`, `GET /api/surprise-bags/mine/`, `POST /api/surprise-bags/`, `POST /api/surprise-bags/<uuid>/edit/`, `POST /api/surprise-bags/<uuid>/stock/`, `POST /api/surprise-bags/<uuid>/toggle-active/`, `POST /api/surprise-bags/<uuid>/delete/` |
| Order | `GET /api/orders/` |
| Merchant Store | `GET /api/merchant-stores/`, `GET /api/merchant-stores/<id>/`, `POST /api/merchant-stores/<id>/wishlist/`, `POST /api/merchant-stores/<id>/rate/`, `GET /api/merchant-stores/wishlist/`, `GET /api/merchant-stores/geocode/`, `GET /api/merchant-stores/my/`, `POST /api/merchant-stores/my/`, `POST /api/merchant-stores/my/edit/`, `POST /api/merchant-stores/my/toggle-active/`, `POST /api/merchant-stores/my/delete/` |
| Community | `GET /api/community/food-hacks/`, `GET /api/community/reviews/` |
| Eco Impact | `GET /api/eco-impact/summary/`, `GET /api/eco-impact/logs/`, `POST /api/eco-impact/logs/create/`, `POST /api/eco-impact/logs/<uuid>/edit/`, `POST /api/eco-impact/logs/<uuid>/delete/` |

Base URL: https://fathir-atha-lastbite-pbp-kelompok-a11.pws.cs.ui.ac.id

## 6. Tautan Desain Figma
https://www.figma.com/design/04UhvXiCAE6hriMhXMqpQ1/LastBite-Flutter?node-id=0-1&t=My08NJVPuwsQ7UiV-1

## 7. Tautan APK
(https://github.com/pbp-kelompok-a11/lastbite-mobile/releases/latest/download/lastbite.apk)

## 8. Sumber Dataset
Aplikasi **tidak memakai data statis** di dalam Flutter. Semua data dibaca dan ditulis melalui endpoint Django REST Framework, lalu disimpan di basis data situs web LastBite (PostgreSQL di PWS, SQLite saat dijalankan lokal). Kelompok **tidak memakai dataset eksternal** (misalnya Kaggle). Data awal dibuat sendiri (fiktif) agar aplikasi bisa langsung dicoba, kemudian bertambah dari aktivitas pengguna.

| Data | Sumber | Keterangan |
| --- | --- | --- |
| Surprise Bag | Migration `surprise_bag/migrations/0004_seed_dummy_bags.py` (repositori Django) | 120 paket fiktif dari 10 merchant dummy (`dummy_merchant_1` s.d. `dummy_merchant_10`). Nama menu, kategori, harga per kategori, diskon 30–48%, jam pickup, stok (±15% sengaja habis), dan status (±10% nonaktif) dibuat acak dengan bilangan awal tetap (`random.Random(42)`) sehingga isinya sama di setiap database. Paket baru ditambahkan merchant lewat aplikasi atau situs web. |
| Merchant Store | Perintah `python manage.py seed_stores` | 10 toko demo di sekitar Depok/UI (nama, alamat, jam buka, koordinat). Toko asli dibuat merchant melalui aplikasi. |
| Koordinat toko | [OpenStreetMap Nominatim](https://nominatim.openstreetmap.org/) | Alamat toko diubah menjadi latitude/longitude (*geocoding*) di server, dipakai untuk peta dan urutan "Terdekat". |
| Peta | Tile [OpenStreetMap](https://www.openstreetmap.org/copyright) melalui `flutter_map` | © kontributor OpenStreetMap. |
| Order, Community, Eco Impact | Aktivitas pengguna | Pesanan, ulasan, food hack, dan log dampak dibuat oleh pengguna saat memakai aplikasi/situs web. |
| Perhitungan Eco Impact | Asumsi internal di `eco_impact/models.py` | 1 porsi ≈ 0,3 kg makanan dan faktor emisi 2,5 kg CO₂ per kg makanan terbuang. Angka ini estimasi untuk edukasi, bukan hasil pengukuran. |
| Font | [DM Serif Display](https://fonts.google.com/specimen/DM+Serif+Display) dan [Plus Jakarta Sans](https://fonts.google.com/specimen/Plus+Jakarta+Sans) | Lisensi SIL Open Font License (`assets/fonts/*/OFL.txt`). |

## 9. Cara Menjalankan Aplikasi
### Prasyarat
- [Flutter SDK](https://docs.flutter.dev/get-started/install) kanal stable (Dart ≥ 3.5). Cek dengan `flutter doctor`.
- Emulator Android (Android Studio), HP Android, atau Google Chrome.
- Git.
- Opsional, untuk backend lokal: Python 3 dan repositori Django LastBite.

> **Windows:** letakkan Flutter SDK di folder tanpa spasi (misalnya `C:\dev\flutter`). Path yang mengandung spasi seperti `C:\Users\Nama Lengkap\...` membuat proses build gagal.

### Langkah
```bash
git clone https://github.com/pbp-kelompok-a11/lastbite-mobile.git
cd lastbite-mobile
flutter pub get
flutter run
```

### Memilih server Django
Alamat server diatur di `lib/core/api_config.dart`, jadi tidak perlu mengubah kode.

| Kondisi | Server yang dipakai | Perintah |
| --- | --- | --- |
| Mode debug di emulator Android | `http://10.0.2.2:8000` (Django di laptop) | `flutter run` |
| Mode debug di Chrome | `http://localhost:8000` | `flutter run -d chrome` |
| Mode debug dengan data PWS | PWS | `flutter run --dart-define=USE_PROD=true` |
| HP fisik ke Django di laptop | IP laptop | `flutter run --dart-define=BASE_URL=http://<IP-laptop>:8000` |
| Membuat APK rilis | PWS | `flutter build apk --release` |

### Menjalankan Django secara lokal (opsional)
Dari folder repositori Django LastBite:
```bash
python -m venv env
env\Scripts\activate          # macOS/Linux: source env/bin/activate
pip install -r requirements.txt
python manage.py migrate      # sekaligus mengisi 120 Surprise Bag dummy
python manage.py seed_stores  # 10 toko demo
python manage.py runserver 0.0.0.0:8000
```
Tanpa file `.env`, Django memakai SQLite lokal (`local.sqlite3`). Untuk HP fisik, tambahkan IP laptop ke `ALLOWED_HOSTS` di `.env` (contoh di `.env.example`).

### Akun untuk mencoba
- **Customer:** daftar langsung lewat halaman Register di aplikasi.
- **Merchant:** daftar dengan peran Merchant, atau masuk sebagai merchant dummy `dummy_merchant_1` s.d. `dummy_merchant_10` pada backend lokal (kata sandinya diatur variabel `SEED_MERCHANT_PASSWORD`, lihat migration seed Surprise Bag).

### Pengujian
```bash
flutter analyze
flutter test
```
Kedua perintah ini juga dijalankan otomatis oleh GitHub Actions (`.github/workflows/ci.yml`) setiap kali ada push atau Pull Request ke `develop` dan `main`.

## 10. AI Disclosure
Kelompok A11 memakai alat bantu AI selama pengembangan. Setiap anggota menjelaskan secara terbuka **alat** yang dipakai, **strategi prompt**, **tujuan**, **keterbatasan AI yang ditemukan**, dan **perbaikan manual** yang dilakukan. Semua kode yang masuk ke repositori tetap ditinjau, dijalankan, dan diuji oleh anggota yang bertanggung jawab atas modulnya, lalu digabung melalui Pull Request yang diperiksa otomatis oleh GitHub Actions (`flutter analyze` dan `flutter test`).

### Modul Surprise Bag (Gde Maharta Putra Wicaksana Ridjasa)
**Alat:** Claude Opus 5.5.

**Tujuan dan cakupan:**
Claude Opus 5.5 digunakan sebagai alat bantu selama proses perencanaan dan pengembangan Modul Surprise Bag. Pemanfaatannya mencakup beberapa aspek berikut:
1. Perencanaan Struktur Pengerjaan: Membantu menyusun kerangka pengerjaan modul, termasuk mengidentifikasi file-file yang perlu dibuat atau dimodifikasi, pembagian tanggung jawab setiap file, serta urutan pengerjaan agar proses implementasi lebih terstruktur.

2. Identifikasi dan Penyusunan Endpoint API: Membantu
mengidentifikasi serta menyusun daftar endpoint Django REST Framework (DRF) yang dibutuhkan oleh Modul Surprise Bag. Endpoint tersebut mencakup kebutuhan pengambilan data katalog, pencarian, filter, pengurutan, detail Surprise Bag, pengelolaan paket oleh merchant, hingga fitur wishlist.

3. Panduan Implementasi Kode: Memberikan contoh syntax dan potongan kode yang dibutuhkan dalam pengembangan aplikasi Flutter menggunakan Dart. AI juga membantu menjelaskan fungsi, cara kerja, serta penerapan syntax tersebut agar saya dapat memahami implementasi yang dilakukan, bukan sekadar menyalin kode.


**Strategi prompt:**

Saya memberikan instruksi secara bertahap dengan menjelaskan kebutuhan dan cakupan Modul Surprise Bag terlebih dahulu. Selanjutnya, saya meminta AI untuk menyusun rencana pengerjaan yang mencakup file-file yang diperlukan beserta alur implementasinya.

Dalam proses integrasi dengan backend, saya memberikan konteks mengenai penggunaan Django REST Framework dan meminta AI membantu mengidentifikasi serta mengelompokkan endpoint berdasarkan fungsionalitas yang dibutuhkan oleh modul. Ketika memasuki tahap implementasi, saya memberikan pertanyaan yang lebih spesifik mengenai syntax Dart dan Flutter, kemudian meminta penjelasan mengenai fungsi serta cara penggunaannya. Pendekatan ini dilakukan secara iteratif agar rekomendasi AI tetap relevan dengan kebutuhan pengembangan modul.


**Keterbatasan AI yang ditemukan dan perbaikan manual:**
1. Ketepatan terhadap Instruksi Tugas: Rekomendasi AI tidak selalu secara otomatis mencerminkan seluruh ketentuan dalam panduan tugas. Oleh karena itu, saya tetap menjadikan panduan resmi tugas sebagai acuan utama dan meninjau kembali setiap rekomendasi yang diberikan sebelum menerapkannya.

2. Kesesuaian Implementasi: Struktur pengerjaan maupun solusi yang disarankan AI belum tentu menjadi pendekatan paling sesuai dengan kebutuhan proyek. Saya melakukan evaluasi terhadap setiap saran, menyesuaikan struktur file dan alur implementasi, serta memastikan pengembangan tetap mengikuti arsitektur aplikasi yang telah ditentukan.

3. Potensi Kesalahan Kode: Contoh syntax, potongan kode, maupun penjelasan teknis yang diberikan AI masih berpotensi mengandung kesalahan atau tidak sepenuhnya sesuai dengan konteks kode yang sedang dikerjakan. Oleh karena itu, saya memeriksa kembali setiap implementasi dan melakukan penyesuaian manual agar kode tetap konsisten dengan struktur proyek.

4. Validasi Hasil Akhir: Penjelasan dan pemeriksaan yang diberikan AI tidak sepenuhnya menjamin bahwa seluruh fungsionalitas berjalan sebagaimana mestinya. Saya tetap bertanggung jawab untuk meninjau implementasi, memeriksa kesesuaian integrasi dengan endpoint Django, serta memastikan hasil pengerjaan memenuhi kebutuhan Modul Surprise Bag.

**Verifikasi:** 

Seluruh rekomendasi dan potongan kode dari Claude Opus 5.5 ditinjau kembali sebelum digunakan. Saya memeriksa kesesuaian struktur file, syntax, serta implementasi integrasi API dengan kebutuhan Modul Surprise Bag. Selain itu, hasil pengerjaan diperiksa melalui analisis kode menggunakan flutter analyze dan pengujian menggunakan flutter test untuk membantu mengidentifikasi potensi kesalahan. Keputusan akhir mengenai penggunaan, penyesuaian, dan perbaikan kode tetap dilakukan secara manual oleh saya.

### Modul Order (Salwa Alyani Naznin)
**Alat:** OpenAI Codex.

**Tujuan dan cakupan:** Saya menggunakan AI untuk meminta arahan tentang alur Modul Order, mulai dari reservasi Surprise Bag, pembatalan pesanan, hingga verifikasi kode pickup oleh merchant. AI juga membantu menulis dan menyesuaikan kode Flutter dan Django, menyelaraskan tampilan dengan desain Figma, serta menjalankan pengujian.

**Strategi prompt:** Saya memberi konteks secara bertahap. Pertama, saya meminta AI memeriksa struktur repo Flutter dan Django agar Modul Order mengikuti pola yang dipakai tim. Setelah alur utama dibuat, saya memberikan tautan Figma dan mengarahkan AI untuk menyesuaikan layar reservasi, pesanan aktif, detail pickup, dan verifikasi merchant. Menjelang penggabungan ke branch `develop`, saya menyampaikan perubahan dari anggota tim dan meminta AI memeriksa apakah Modul Order perlu disesuaikan.

**Keterbatasan AI yang ditemukan dan perbaikan manual:**

1. **Kesesuaian dengan desain Figma.** Tampilan awal yang dibuat AI masih mengikuti tema bawaan aplikasi. Setelah mengecek hasilnya, saya memberikan kembali tautan Figma dan mengarahkan AI untuk menyesuaikan layar Modul Order dengan desain kelompok.
2. **Kesesuaian dengan perubahan tim.** Setelah mendapat informasi dari anggota tim tentang perbaikan tampilan foto di Chrome dan konfigurasi CORS di Django, saya meminta AI mengecek integrasinya. AI kemudian menyesuaikan cara foto Surprise Bag dimuat di halaman reservasi dan menguji ulang hasil penggabungan.

**Verifikasi:** Setelah integrasi, Codex menjalankan `flutter analyze`, `flutter test`, dan pengujian Django secara lokal. Analisis Flutter tidak menemukan masalah, dan **84 tes Flutter serta 227 tes Django lulus**. Skenario Order yang diuji mencakup reservasi, pengembalian stok saat pesanan dibatalkan, dan verifikasi kode pickup.

### Modul Merchant Store (Fathir Atha Rizki Tasril)
**Alat:** Claude

**Tujuan dan cakupan:** Saya menggunakan AI sebagai alat bantu dalam proses pengembangan Modul Merchant Store, terutama untuk:

1. **Perencanaan:** Mendiskusikan tahapan pengembangan, kebutuhan teknis, dan pendekatan implementasi agar pengerjaan Modul Merchant Store lebih sistematis.
2. **Pemahaman Logika:** Memperdalam pemahaman mengenai integrasi Flutter dengan Django, pengelolaan data toko, penggunaan API, serta penerapan logika bisnis seperti pencarian lokasi, filter radius, wishlist, dan pengelolaan profil toko pada aplikasi mobile.
3. **Eksplorasi Solusi:** Mempertimbangkan berbagai alternatif dalam menyelesaikan permasalahan teknis, termasuk struktur kode, penggunaan widget, pengelolaan state, dan penampilan peta.
4. **Referensi Implementasi:** Memperoleh referensi syntax, contoh penerapan, serta bantuan penulisan dan penyesuaian kode berdasarkan logika yang telah ditentukan.
5. **Evaluasi:** Mengidentifikasi potensi kesalahan, memahami penyebab error, dan mempertimbangkan solusi untuk meningkatkan kualitas implementasi.

**Strategi prompt:**
Pengerjaan modul saya lakukan secara bertahap, dan AI saya libatkan pada setiap tahap sesuai kebutuhan. Sebelum berdiskusi dengan AI, saya terlebih dahulu mempelajari modul Merchant Store di versi website, memahami struktur repositori tim, serta mengacu pada desain Figma, kemudian menetapkan fitur, alur penggunaan bagi setiap peran (Guest, Customer, dan Merchant), aturan bisnis, dan hasil akhir yang ingin dicapai. Rancangan tersebut menjadi dasar setiap pertanyaan yang saya ajukan.

AI saya manfaatkan sebagai rekan diskusi untuk menimbang pendekatan teknis yang paling sesuai. Ketika tersedia beberapa pilihan, misalnya dalam menentukan sumber lokasi pencarian atau bentuk navigasi aplikasi, saya mempertimbangkan kecocokannya dengan struktur proyek, kemudahan pemeliharaan kode, dan kebutuhan pengguna sebelum memutuskan pendekatan yang digunakan. Setiap hasil kemudian saya terapkan, jalankan, dan uji sendiri; apabila muncul error atau perilaku yang tidak sesuai, saya menelusuri penyebabnya, mendiskusikannya kembali, lalu melakukan penyesuaian hingga fitur berjalan sebagaimana mestinya.


**Keterbatasan AI yang ditemukan dan perbaikan manual:**
1. **Pemahaman Konteks:** AI belum sepenuhnya menangkap kebutuhan dan aturan bisnis aplikasi, misalnya pembatasan fitur untuk setiap peran atau keterbatasan `CookieRequest` yang tidak mendukung metode `PATCH` dan `DELETE`. Karena itu, saya menyesuaikan setiap saran agar tetap selaras dengan fungsi Modul Merchant Store.
2. **Ketepatan Solusi:** Beberapa pendekatan yang ditawarkan AI terasa lebih rumit dari yang dibutuhkan. Saya meninjau ulang pendekatan tersebut dan memilih cara yang lebih sederhana, mudah dibaca, serta mudah dirawat ke depannya.
3. **Konsistensi Proyek:** Tidak semua saran AI langsung cocok dengan struktur repositori, desain Figma, maupun komponen yang sudah dibuat anggota lain, seperti modul Order yang telah memiliki navigasi bawah sendiri. Dalam hal ini, aturan proyek dan kesepakatan kelompok tetap menjadi pegangan utama saya.
4. **Keterbatasan Validasi:** Kode yang disarankan AI tidak selalu berjalan sesuai harapan ketika dijalankan, contohnya beberapa test yang gagal atau data yang tidak termuat di Flutter web akibat pengaturan CORS. Oleh sebab itu, setiap hasil saya jalankan dan uji kembali, lalu saya perbaiki hingga perilakunya sesuai kebutuhan pengguna.

**Verifikasi:**
Untuk memastikan modul berjalan dengan benar, saya meninjau kembali kesesuaian logika bisnis dengan kebutuhan setiap peran, membandingkan tampilan aplikasi dengan desain Figma, serta mencoba seluruh fitur secara langsung sebagai Guest, Customer, dan Merchant. Pengujian otomatis juga saya jalankan melalui `flutter analyze`, `flutter test`, dan unit test Django (`python manage.py test merchant_store`), kemudian saya mencocokkan data di aplikasi dengan data yang tampil di website.

Selama pengembangan, AI berperan sebagai sumber referensi dan alat bantu teknis. Adapun penetapan kebutuhan, pemilihan pendekatan, penilaian hasil, hingga keputusan akhir implementasi sepenuhnya berada di tangan saya.

### Modul Community (Azzam Zawawi Al Rasyid)

**Alat:** OpenAI ChatGPT dan OpenAI Codex.

**Tujuan dan cakupan:**

Saya menggunakan AI sebagai alat bantu dalam proses pengembangan Modul Community, terutama untuk:

1. **Perencanaan:** Mendiskusikan tahapan pengembangan, kebutuhan teknis, dan pendekatan implementasi agar pengerjaan lebih sistematis.
2. **Pemahaman Logika:** Memperdalam pemahaman mengenai integrasi Flutter dengan Django, pengelolaan data, penggunaan API, serta penerapan logika bisnis pada aplikasi mobile.
3. **Eksplorasi Solusi:** Mempertimbangkan berbagai alternatif dalam menyelesaikan permasalahan teknis, termasuk struktur kode, penggunaan widget, dan pengelolaan state.
4. **Referensi Implementasi:** Memperoleh referensi syntax, contoh penerapan, serta bantuan penulisan dan penyesuaian kode berdasarkan logika yang telah ditentukan.
5. **Evaluasi:** Mengidentifikasi potensi kesalahan, memahami penyebab error, dan mempertimbangkan solusi untuk meningkatkan kualitas implementasi.

**Strategi prompt:**

Saya memberikan konteks dan pertanyaan secara bertahap sesuai dengan kebutuhan pengembangan. Sebelum memasuki tahap implementasi, saya terlebih dahulu menentukan fitur, alur penggunaan, logika bisnis, dan hasil yang ingin dicapai.

AI digunakan sebagai sarana diskusi untuk mempertimbangkan pendekatan teknis yang sesuai dengan kebutuhan tersebut. Apabila terdapat beberapa alternatif solusi, saya mengevaluasi kesesuaiannya dengan struktur proyek, keterbacaan kode, dan kebutuhan pengguna sebelum menentukan pendekatan yang akan digunakan.

**Keterbatasan AI yang ditemukan dan perbaikan manual:**

1. **Pemahaman Konteks:** AI tidak selalu memahami keseluruhan logika bisnis dan kebutuhan aplikasi. Oleh karena itu, saya melakukan penyesuaian terhadap rekomendasi yang diberikan agar tetap sesuai dengan fungsionalitas Modul Community.
2. **Ketepatan Solusi:** Pendekatan yang disarankan AI terkadang lebih kompleks daripada yang diperlukan. Saya mengevaluasi kembali pendekatan tersebut dengan mengutamakan kesederhanaan, keterbacaan, dan kemudahan pemeliharaan kode.
3. **Konsistensi Proyek:** Rekomendasi AI tidak selalu sesuai dengan struktur repositori, rancangan desain, dan komponen yang telah tersedia. Saya menjadikan ketentuan proyek dan hasil diskusi kelompok sebagai acuan dalam menentukan penyesuaian.
4. **Keterbatasan Validasi:** Solusi yang diberikan AI belum tentu menghasilkan perilaku aplikasi yang sesuai dengan kebutuhan pengguna. Oleh karena itu, hasil implementasi perlu diperiksa dan diuji kembali.

**Verifikasi:**

Verifikasi dilakukan melalui pemeriksaan kesesuaian logika bisnis, evaluasi tampilan, uji coba fungsionalitas, serta pengujian menggunakan `flutter analyze`, `flutter test`, dan pengujian Django.

AI digunakan sebagai referensi dan alat bantu teknis selama proses pengembangan, sedangkan penentuan kebutuhan, pemilihan solusi, evaluasi hasil, dan keputusan akhir implementasi tetap menjadi tanggung jawab saya.

### Modul Eco Impact (Khayla Syafira Ardiasih)
**Alat:** Google Antigravity

**Tujuan dan cakupan:** Menggunakan AI secara terbatas sebagai referensi teknis pada beberapa bagian pendukung, seperti draf awal struktur parsing model JSON (`ImpactLog` dan `ImpactSummary`), referensi implementasi grafik batang mandiri tanpa library eksternal, serta draf awal kasus uji unit dan widget. 

**Strategi prompt:** Meminta referensi secara modular dan terpisah untuk bagian spesifik saja, lalu membandingkan hasilnya secara manual dengan `CONTRIBUTING.md`, `AppHeader`, `AppBottomNav`, dan endpoint DRF di proyek web sebelum diterapkan.

**Keterbatasan AI yang ditemukan dan perbaikan manual:**
1. **Duplikasi `AppBottomNav` akibat `ModuleShell`:** Referensi awal AI menambahkan `bottomNavigationBar: AppBottomNav` langsung di `EcoImpactPage`, menyebabkan test navigasi gagal (`Bad state: Too many elements`) karena `AppNavigator.openModule` sudah otomatis membungkus halaman utama modul dengan `ModuleShell`. Saya menghapusnya secara manual dari `EcoImpactPage` dan hanya memasangnya pada sub-halaman (`EcoHistoryPage` dan `EcoLogDetailPage` dengan `reopenCurrent: true`).
2. **Overflow `RenderFlex` pada layar kecil (`320px`, `textScaler: 2`):** Draf widget filter periode menggunakan `Row`, sehingga meluber 93 pixel ke kanan saat diuji pada layar sempit di `module_navigation_test.dart`. Saya mengubahnya secara manual menjadi `Wrap` agar tombol `Minggu` dan `Bulan` responsif.
3. **Ketidaksesuaian palet warna dan header dengan Figma:** Draf UI yang dihasilkan AI awalnya memakai palet hijau dan `AppBar` standar yang tidak selaras dengan komponen bersama aplikasi. Saya menyesuaikannya secara manual menggunakan `AppHeader`, `MerchantStyles` (`#FFFEFA`, `#1E6B50`, `#123F32`, `#E8F2DD`), serta menambahkan kartu level gamifikasi yang selaras.
4. **Penanganan mode Guest memunculkan error server mentah:** Pada draf awal, `EcoImpactPage` tetap menembak endpoint API meskipun pengguna belum login, sehingga memunculkan pesan error mentah (`Data autentikasi tidak diberikan`). Saya menambahkan pengecekan `!request.loggedIn` di halaman agar menampilkan ajakan login yang ramah.
5. **Layar kosong (*blank state*) saat transisi sesi Customer:** Setelah menambahkan pengecekan login, muncul kondisi di mana indikator loading berhenti sementara `_summary` belum terisi setelah sesi login aktif. Saya menambahkan pemicu muat ulang otomatis dan fallback `EcoLoadingView` secara manual agar layar tidak pernah kosong.
6. **Proteksi imutabilitas log Order dan navigasi silang:** Draf awal halaman detail tidak membedakan alur aksi antara log `order` dan `manual`. Saya memastikan tombol `Edit catatan` dan `Hapus catatan` hanya tampil untuk log `manual`, serta menambahkan tautan *Lihat pesanan* ke modul Order khusus untuk log otomatis.
7. **Kesalahan parsing `DecimalField` dan struktur endpoint DRF (`eco_impact/api.py`):** Draf serializer dan API DRF menghasilkan angka desimal bertipe string yang rawan error casting di Dart serta sempat memicu `NameError` akibat penempatan helper dan import `timezone`. Saya menambahkan helper konversi `_parseDouble` di Dart dan merapikan struktur `eco_impact/api.py` hingga seluruh test Django lolos.
8. **Pelanggaran aturan linter Flutter:** Beberapa kode referensi AI memicu peringatan `flutter analyze` (`prefer_final_fields`, `duplicate_import`). Saya melakukan audit manual dan membersihkannya hingga `flutter analyze` bebas peringatan.

**Verifikasi:** Menguji seluruh endpoint DRF di Django menggunakan `./venv/bin/python manage.py test eco_impact api`, memastikan `flutter analyze` menghasilkan *No issues found*, menjalankan seluruh `flutter test` (termasuk unit test model, widget test Eco Impact, dan test navigasi lintas modul), serta menguji alur CRUD dan sinkronisasi data langsung di Chrome.