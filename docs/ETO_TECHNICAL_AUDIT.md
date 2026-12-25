# Audit Teknis dan Dokumentasi Implementasi Aplikasi ETO (EWF Utility)

## 1. Pendahuluan

### 1.1 Gambaran Umum
Aplikasi yang diimplementasikan bernama **EWF Utility**. Nama aplikasi didefinisikan melalui `AppConstants.appName` pada `lib/core/constants/app_constants.dart` dan digunakan sebagai judul `MaterialApp` pada `lib/app.dart`. Repository menggunakan package name Dart `kalkulator_pivot`.

Berdasarkan implementasi sumber, EWF Utility adalah aplikasi mobile internal untuk mendukung staf Equityworld Futures dalam kegiatan:

- kalkulasi estimasi keuntungan emas fisik;
- kalkulasi Pivot Point;
- kalkulasi sinyal Konsep NEST;
- pemantauan grafik komoditas dan indeks melalui TradingView;
- pembacaan berita pasar;
- penyimpanan serta pengelolaan riwayat perhitungan;
- pengaturan tema aplikasi.

Klaim bahwa aplikasi ditujukan untuk penggunaan internal atau staf terdukung oleh tampilan “STAFF UTILITY”, informasi organisasi pada layar Settings, dan fungsi-fungsi utilitas operasional. Tidak ditemukan mekanisme login, registrasi, atau otorisasi pengguna.

### 1.2 Tujuan dan Ruang Lingkup Audit
Audit ini memeriksa implementasi aktual berdasarkan source code. Dokumen membedakan fitur yang benar-benar terimplementasi, fitur yang hanya tersedia pada lapisan UI, penggunaan data aktual atau cache, serta bagian yang tidak dapat dibuktikan melalui repository.

Ruang lingkup mencakup struktur proyek, arsitektur, dependency, routing, state management, penyimpanan SQLite, integrasi API/RSS/WebView, fitur utama, pengujian, dan gap implementasi.

## 2. Identitas dan Teknologi

### 2.1 Identitas Aplikasi

| Aspek | Implementasi |
|---|---|
| Nama tampilan | EWF Utility |
| Nama package Flutter | kalkulator_pivot |
| Versi | `1.0.0+1` |
| Versi UI | v1.0.0 (Build 1) |
| Organisasi yang ditampilkan | PT Equityworld Futures |
| Target | Staf/operasional internal |
| Login dan registrasi | Tidak ditemukan |

Bukti: `pubspec.yaml`, `lib/core/constants/app_constants.dart`, `lib/app.dart`, dan `lib/features/settings/presentation/views/settings_screen.dart`.

### 2.2 Platform dan Toolchain

| Komponen | Versi atau keterangan |
|---|---|
| Framework | Flutter stable |
| Versi Flutter saat audit | 3.41.9 |
| Bahasa | Dart |
| Versi Dart saat audit | 3.11.5 |
| SDK Dart yang disyaratkan proyek | `^3.11.5` |
| Platform konfigurasi yang ditemukan | Android, iOS, web, Windows, Linux, dan macOS |
| State management | `provider` dengan `ChangeNotifier` |

Konfigurasi platform didukung oleh direktori platform seperti `android/`, `ios/`, `web/`, `windows/`, `linux/`, dan `macos/`. Versi Flutter dan Dart diperoleh dari eksekusi `flutter --version`.

### 2.3 Dependency Utama
Dependency aktual pada `pubspec.yaml` meliputi:

- `provider`: penyedia state berbasis `ChangeNotifier`;
- `http`: permintaan HTTP ke API dan RSS;
- `webfeed_plus`: parsing RSS;
- `html`: pemrosesan HTML untuk lapisan scraping;
- `sqflite`: penyimpanan SQLite;
- `path`: pembentukan path database;
- `shared_preferences`: dibaca melalui source code, tetapi tidak tercantum pada dependency manifest;
- `webview_flutter`: pemuatan widget TradingView;
- `url_launcher`: membuka WhatsApp, TradingView, dan tautan eksternal;
- `gal`: penyimpanan tangkapan layar ke galeri;
- `pdf` dan `printing`: pembuatan dan cetak/preview PDF;
- `device_preview`: dependency yang tersedia, tetapi penggunaan aktifnya tidak terbukti pada alur aplikasi utama;
- `cupertino_icons`: icon tambahan.

Dependency `shared_preferences` merupakan temuan inkonsistensi. Walaupun diimpor pada `lib/core/theme/theme_controller.dart`, package tersebut tidak dinyatakan pada `dependencies` di `pubspec.yaml`; `flutter analyze` melaporkan `depend_on_referenced_packages`.

### 2.4 Assets
`pubspec.yaml` mendaftarkan:

- `assets/trade_mark.png` sebagai watermark pada seluruh layar;
- `assets/logo.png` sebagai konfigurasi icon launcher.

File gambar yang ditemukan: `assets/trade_mark.png` dan `assets/logo.png`.

## 3. Arsitektur Aplikasi

### 3.1 Kesimpulan Pola Arsitektur
Repository **tidak sepenuhnya konsisten dengan satu pola arsitektur**. Terdapat kecenderungan MVVM pada semua ViewModel dan pemisahan folder `domain/data/presentation` pada modul Kalkulator Emas dan Pivot Point. Namun implementasinya belum sepenuhnya menerapkan MVVM secara utuh.

| Modul | Implementasi aktual |
|---|---|
| Kalkulator Emas | ViewModel mengelola input, validasi, kalkulasi, dan riwayat; entity/repository/use case tersedia, tetapi ViewModel tidak memanggil use case/repository tersebut |
| Pivot Point | ViewModel memanggil use case, repository, data source API/cache; lapisan domain/data/presentation paling jelas |
| NEST | Hampir seluruh logika berada pada ViewModel; tidak memiliki lapisan domain terpisah |
| Dashboard dan Berita | ViewModel/Service dan entity ringan, pola MVVM dasar |
| History | ViewModel membungkus HistoryService dan daftar cache SQLite |
| Settings | View membaca dan mengubah ThemeController |

Dokumentasi tidak menyebut penerapan Clean Architecture secara menyeluruh karena tidak ditemukan mekanisme dependency container tunggal atau pemisahan infrastructure aplikasi yang konsisten.

### 3.2 Diagram Arsitektur

```mermaid
flowchart TD
    UI[View/Screens/Widgets] --> VM[ChangeNotifier ViewModel]
    VM --> UC[Use Case, apabila tersedia]
    UC --> REPO[Repository]
    REPO --> DS[Data Source/API/Service]
    VM --> HS[HistoryService]
    VM --> DB[DatabaseHelper SQLite]
    HS --> DB
    DS --> NET[HTTP/RSS/Website/TradingView]
    UI --> ROUTER[AppRouter]
    UI --> THEME[ThemeController]
    THEME --> PREF[SharedPreferences]
```

```mermaid
flowchart LR
    MAIN[main.dart] --> DBINIT[DatabaseHelper.database]
    DBINIT --> HISINIT[HistoryService.loadHistory]
    HISINIT --> APP[App.dart]
    APP --> PROVIDER[ThemeController Provider]
    PROVIDER --> ROUTER[onGenerateRoute]
    ROUTER --> DASH[Dashboard]
```

### 3.3 Alur Startup
`main()` memastikan binding Flutter, membuka SQLite melalui `DatabaseHelper.instance.database`, memuat data riwayat ke cache `HistoryService`, kemudian menjalankan `App`. Kegagalan inisialisasi ditangkap dan dicetak dalam mode debug, sementara aplikasi tetap dijalankan.

### 3.4 Pemisahan UI dan Logic
Sebagian besar layar memakai `Provider` dan `ChangeNotifier`; perhitungan Pivot diterapkan melalui use case; sedangkan Kalkulator Emas menghitung langsung pada ViewModel meskipun lapisan domain/repository sudah tersedia.

## 4. Struktur Folder dan File

```text
lib/
  app.dart
  main.dart
  core/
    constants/
    database/
    routes/
    services/
    theme/
    utils/
  features/
    dashboard/
    gold_calculator/
      data/
      domain/
      presentation/
    pivot_point/
      data/
      domain/
      presentation/
    nest/
      presentation/
    commodity_chart/
      presentation/
    news/
      data/
      presentation/
    history/
      presentation/
    settings/
      presentation/
test/
assets/
docs/
```

### Tanggung Jawab Utama

| Lokasi | Tanggung Jawab |
|---|---|
| `lib/main.dart` | Inisialisasi binding, SQLite, HistoryService, dan aplikasi |
| `lib/app.dart` | Root aplikasi, tema global, dan provider tema |
| `lib/core/routes/app_routes.dart` | Nama route dan generator navigasi |
| `lib/core/database/database_helper.dart` | Pembukaan SQLite, migrasi ringan, dan operasi umum |
| `lib/core/services/history_service.dart` | Cache dan CRUD riwayat kalkulasi |
| `lib/core/theme/` | Warna, radius, spacing, typography, tema, dan penyimpanan tema |
| `lib/features/*/presentation/viewmodels/` | State aplikasi dan orkestrasi logika |
| `lib/features/*/presentation/views/` | Tampilan dan interaksi pengguna |
| `lib/features/*/domain/` | Entity, repository abstrak, dan use case pada modul yang menerapkannya |
| `lib/features/*/data/` | Repository implementasi dan service/data source |
| `test/` | Unit/widget test |

## 5. Navigasi dan Routing
Navigasi menggunakan `onGenerateRoute` pada `AppRouter`. Route utama meliputi:

- `/` Dashboard;
- `/gold-calculator`;
- `/gold-calculator/result`;
- `/pivot-point`;
- `/history`;
- `/settings`;
- `/commodity-chart`;
- `/gold-detail`;
- `/pivot-detail`;
- `/nest-detail`.

Konstanta `/live-gold` tetap didefinisikan, tetapi tidak memiliki case route dan tidak mengarah ke layar. Nilai fallback router mengarah ke `HomeShellScreen`. `NestScreen` dibuka secara langsung melalui `Navigator.push` dan bukan melalui route bernama.

## 6. Audit Fitur

### 6.1 Dashboard

Dashboard diimplementasikan pada `lib/features/dashboard/presentation/views/dashboard_screen.dart` dengan `DashboardViewModel` pada `lib/features/dashboard/presentation/viewmodels/dashboard_viewmodel.dart`.

Komponen yang ditemukan:

- header aplikasi dan waktu real-time;
- kartu identitas PT Equityworld Futures;
- daftar berita yang dimuat dari RSS CNBC Indonesia;
- carousel berita dengan auto-slide lima detik;
- daftar fitur kalkulator emas, NEST, Pivot Point, dan grafik komoditas;
- pengaturan;
- layanan pelanggan WhatsApp;
- tiga riwayat perhitungan terbaru.

`DashboardViewModel.loadNews()` memanggil `NewsService.fetchNews()`. Berita berhasil dipetakan ke `NewsItem`; jika gagal, pesan error ditampilkan pada section berita. Fitur refresh memuat ulang berita.

Data harga emas seperti `$2,345.60` pada `DashboardViewModel` merupakan nilai hard-coded. Variabel tersebut tidak digunakan sebagai sumber kalkulasi atau grafik yang terbukti aktual. Saat ini dashboard tidak menampilkan grafik atau harga pasar berdasarkan API utama.

Status: **Terimplementasi sebagian**. Navigasi dan berita terhubung, tetapi beberapa informasi pasar adalah placeholder.

### 6.2 Kalkulator Emas Fisik

#### Input dan Validasi
Layar input berada pada `lib/features/gold_calculator/presentation/views/gold_calculator_input_view.dart`, sedangkan state dan kalkulasi berada pada `GoldCalculatorViewModel`.

Input:

- HB dalam USD/troy oz;
- HJ dalam USD/troy oz;
- modal awal dalam Rupiah;
- kurs USD/IDR;
- TOZ tetap 31,1 gram pada implementasi UI.

Nilai default input:

- modal awal: Rp100.000.000;
- kurs awal: Rp18.000;
- TOZ: 31,1 gram.

`validateInputs()` menolak HB, HJ, modal, dan kurs yang kosong atau bukan positif.

#### Kurs Live
`GoldCalculatorViewModel.fetchLiveExchangeRate()` memanggil `ApiService.fetchLiveUsdIdrRate()`. Urutan fallback:

1. Google Finance;
2. Frankfurter API;
3. Open Exchange Rate.

Data kurs tidak disimpan sebagai preferensi. Jika gagal semua sumber, UI tetap memakai kurs terakhir/input manual.

#### Rumus Aktual
Implementasi aktual pada `GoldCalculatorViewModel.calculate()`:

- modal dibulatkan ke bawah menjadi bilangan bulat;
- kurs dibulatkan ke bawah menjadi bilangan bulat;
- `HHB = (HB × kurs / 31,1)`, kemudian dipotong ke bilangan bulat;
- `HHJ = (HJ × kurs / 31,1)`, kemudian dipotong ke bilangan bulat;
- `selisih = HHJ - HHB`, dipotong menjadi bilangan bulat;
- `gramEmasRaw = modal / HHB`;
- `gramEmasLayar = truncate(gramEmasRaw × 100) / 100`;
- `keuntunganBersih = gramEmasLayar × selisih`.

Sedangkan `GoldCalculatorRepositoryImpl.calculate()` menghitung keuntungan sebagai `truncate(gramEmas × selisih)`, tetapi repository ini tidak dipanggil oleh ViewModel. Oleh karena itu hasil aktual bisa berbeda dari implementasi repository.

Referensi rumus yang diberikan:

```text
HHB = (HB × Kurs) / 31,1
HHJ = (HJ × Kurs) / 31,1
Selisih = HHJ - HHB
Gram Emas = Modal / HHB
Keuntungan Bersih = Gram Emas × Selisih
```

Bagian konsep rumus sesuai. Namun karena ViewModel melakukan truncation pada HHB, HHJ, selisih, gram hasil tampilan, dan menggunakan gram dua desimal untuk keuntungan, nilai aktual merupakan interpretasi yang dipotong, bukan perhitungan floating-point penuh. Implementasi repository lain menggunakan truncation yang lebih luas pada keuntungan.

#### Output dan Penyimpanan
Hasil ditampilkan pada `GoldCalculatorResultView`:

- HB dan HJ;
- HHB dan HHJ;
- selisih;
- estimasi gram;
- keuntungan atau kerugian;
- modal, kurs, dan TOZ.

Riwayat disimpan melalui `GoldCalculatorViewModel.saveToHistory()` ke `HistoryService`, yang menambah cache memori dan tabel `gold_history` SQLite.

Status: **Terimplementasi dan berfungsi**, dengan catatan perbedaan pembulatan/truncation dan ketidakselarasan antara ViewModel dan repository.

### 6.3 Pivot Point

Implementasi Pivot Point berada pada:

- `lib/features/pivot_point/domain/usecases/calculate_pivot_point.dart`;
- `lib/features/pivot_point/presentation/viewmodels/pivot_point_viewmodel.dart`;
- `lib/features/pivot_point/presentation/views/pivot_point_screen.dart`;
- `lib/features/pivot_point/data/datasources/newsmaker_api_service.dart`;
- `lib/features/pivot_point/data/datasources/pivot_point_local_data_source.dart`.

#### Mode Input
Layar menyediakan dua tab:

- **Manual**: High, Low, Close, dan Open (opsional);
- **Data Historis**: memilih Gold, Hang Seng, atau Nikkei dan menghitung dari baris historis.

Mode historis memuat cache SQLite, melakukan sinkronisasi API di belakang layar, dan menyimpan maksimal 100 data terbaru per kategori API, kemudian cache dibatasi satu tahun saat `_initData`.

#### Rumus Aktual
Rumus yang diterapkan sesuai referensi:

- PP = (High + Low + Close) / 3;
- Range = High - Low;
- R1 = 2 × PP - Low;
- R2 = PP + Range;
- R3 = PP + 2 × Range;
- R4 = PP + 3 × Range;
- S1 = 2 × PP - High;
- S2 = PP - Range;
- S3 = PP - 2 × Range;
- S4 = PP - 3 × Range.

Arah sinyal:

- jika Open tidak diisi, rekomendasi adalah `-`;
- PP > Open → `BUY`;
- PP < Open → `SELL`;
- PP = Open → `NEQUAL` atau `NEUTRAL`? Implementasi aktual mengembalikan string `NEUTRAL`; test mengharapkan `NEUTRAL`.

Validasi menolak nilai High, Low, dan Close yang tidak positif. Open opsional juga harus positif jika diisi.

#### Data Historis
Sumber API: `https://www.newsmaker.id/api/historical-data` menggunakan parameter kategori `LGD Daily`, `HSI Daily`, dan `SNI Daily`. Response diparse sebagai JSON, difilter tanggal lima tahun dan hari libur, serta dibalik urutan agar data terbaru berada di awal.

Cache SQLite terdapat pada tabel `market_data`. Cache dibaca lebih dahulu, setelah itu API disinkronkan apabila tersedia.

Status: **Terimplementasi dan berfungsi** untuk kalkulasi serta cache/API historis, dengan ketergantungan pada ketersediaan Newsmaker.

### 6.4 NEST

NEST diimplementasikan pada `lib/features/nest/presentation/viewmodels/nest_viewmodel.dart` dan `lib/features/nest/presentation/views/nest_screen.dart`.

Input manual:

- Close hari sebelumnya;
- Open hari ini.

Implementasi sinyal aktual:

```text
Open < Close → BUY
Open > Close → SELL
Open == Close → WAIT / HOLD
```

Ini setara dengan:

```text
Close > Open → BUY
Close < Open → SELL
```

Oleh karena itu implementasi kode dan teks pada layar konsisten satu sama lain, tetapi **berbeda dari aturan referensi yang menyatakan Open hari ini > Close sebelumnya = BUY dan Open hari ini < Close sebelumnya = SELL**.

Pada mode Data Historis, widget `NewsmakerTableWidget` disembunyikan tombol Aksi karena `NestScreen` tidak memberi parameter `onCalculate`. Data historis dapat ditampilkan/dipaginasi, tetapi pengguna tidak memiliki tombol Hitung dari tabel pada mode tersebut. Hasil manual tetap dapat disimpan ke SQLite pada tabel `nest_history`.

Status: **Terimplementasi sebagian**. Logika manual dan riwayat tersedia, tetapi arah sinyal tidak cocok dengan referensi prompt dan mode historis tidak menyediakan aksi kalkulasi.

### 6.5 Grafik Harga Komoditas

Grafik terimplementasi melalui WebView pada `lib/features/commodity_chart/presentation/widgets/tradingview_widget.dart`. Data dan interaksi grafik berasal dari widget TradingView:

```text
https://s3.tradingview.com/tv.js
new TradingView.widget(...)
```

Instrumen yang tersedia:

- Emas XAU/USD;
- Perak XAG/USD;
- Minyak;
- Gas alam;
- Tembaga;
- Hang Seng;
- Nikkei.

Perioda bawaan widget adalah harian (`interval: "D"`) dengan zona waktu Asia/Jakarta dan bahasa Indonesia. Tema chart berubah sesuai tema aplikasi.

Terdapat pula `EmbeddedChartSection` pada Pivot dan NEST untuk menampilkan instrumen yang dipilih dalam ukuran 300 piksel.

Tidak ada transformasi data market oleh aplikasi karena data ditangani sepenuhnya oleh TradingView. Tidak ada mekanisme cache TradingView lokal yang dapat dipastikan.

Status: **Terhubung dengan penyedia eksternal**. Tidak dapat diklaim sebagai data real-time berdasarkan sumber repository tanpa verifikasi respons TradingView secara runtime.

### 6.6 Berita Terkini

Sumber berita aktual yang diimplementasikan adalah RSS CNBC Indonesia Market:

```text
https://www.cnbcindonesia.com/market/rss
```

`NewsService.fetchNews()` melakukan HTTP GET, membaca RSS melalui `RssFeed.parse`, dan memetakan item ke `NewsModel`.

`DashboardViewModel` dan `NewsViewModel` memetakan RSS ke `NewsItem` dan menampilkan judul, gambar, tanggal, dan tautan. Gambar yang kosong memakai placeholder `via.placeholder.com`.

Detail artikel dibuka pada bottom sheet atau tautan eksternal, tergantung implementasi widget.

Tidak ditemukan cache berita. Jika jaringan gagal atau response bukan 200, layanan melempar exception dan ViewModel menampilkan pesan error. Tidak ada state fallback berita statis.

Temuan tambahan:

- sumber RSS aktual adalah CNBC Indonesia, sedangkan beberapa komentar/viewmodel menyebut Investing.com;
- category dan source yang ditampilkan dimodifikasi menjadi `Komoditas` dan `Investing.com`, meskipun feed sumber aktual berasal dari CNBC Indonesia;
- gambar, judul, dan tautan berasal dari RSS, bukan scraping situs artikel penuh.

Status: **Aktual dari RSS**, tetapi metadata sumber pada UI dapat tidak akurat dan tidak ada cache.

### 6.7 History

`HistoryScreen` menyediakan tiga tab:

- Gold;
- Pivot;
- Nest.

Data berasal dari `HistoryService` dan cache dalam memori, yang dimuat dari tabel SQLite pada startup atau reload paksa oleh `HistoryViewModel`.

Fungsi yang tersedia:

- tambah pada aksi “Simpan” dari kalkulator;
- baca dan tampilkan daftar;
- tampilkan detail;
- hapus per item melalui tombol atau swipe;
- hapus semua riwayat melalui dialog.

Detail tersedia pada:

- `gold_detail_screen.dart`;
- `pivot_detail_screen.dart`;
- `nest_detail_screen.dart`.

Tiga riwayat terbaru ditampilkan dashboard dengan penggabungan timestamp dari ketiga tipe.

Status: **Terimplementasi**. SQLite menjadi sumber persistensi, cache memori dipakai untuk tampilan cepat.

### 6.8 Settings dan Tema

Settings menyediakan pilihan Mode Terang dan Mode Gelap.

`ThemeController`:

- menyimpan nilai `theme_mode` ke SharedPreferences;
- memuat pref saat controller dibuat;
- mengubah `ThemeMode.light` atau `ThemeMode.dark`;
- memanggil `notifyListeners()`;
- menyimpan preferensi setelah perubahan.

`App` membungkus aplikasi dalam `ChangeNotifierProvider<ThemeController>` dan menyediakan `lightTheme` serta `darkTheme`.

Implementasi database memiliki tabel `app_settings`, tetapi kode tema aktual tidak menggunakannya; tema disimpan melalui SharedPreferences, bukan tabel tersebut.

Status: **Terimplementasi**, dengan satu sumber penyimpanan preferensi tema yang aktual (SharedPreferences) dan tabel SQLite tema yang tampaknya tidak dipakai.

## 7. Database dan Penyimpanan Data

Database SQLite bernama `pivot_kalkulator.db` dikelola oleh `lib/core/database/database_helper.dart`.

### 7.1 Tabel

| Tabel | Isi utama | Operasi |
|---|---|---|
| `pivot_history` | hasil Pivot dan rekomendasi | insert, query, delete |
| `market_data` | Open, High, Low, Close, tanggal, simbol | insert batch, query, pagination, delete, purge |
| `gold_history` | parameter dan hasil emas fisik | insert, query, delete |
| `app_settings` | pasangan key/value, termasuk tema default | dibuat dan diisi; tidak terbukti digunakan untuk tema kode |
| `nest_history` | Close, Open, rekomendasi | insert, query, delete |

Lokasi fisik database ditentukan oleh `getDatabasesPath()` dan `join`.

### 7.2 Struktur Pivot History
Kolom meliputi id, timestamp, high, low, close, openingPrice, pp, range, R1-R4, S1-S4, dan recommendation. `id` adalah primary key string. `openingPrice` nullable pada skema upgrade.

### 7.3 Struktur Gold History
Kolom meliputi id, timestamp, hb, hj, kurs, toz, modalAwal, hhb, hhj, selisih, gramEmas, dan keuntunganBersih.

### 7.4 Struktur Market Data
Kolom meliputi id auto increment, simbol, tanggal, open, high, low, dan close.

### 7.5 Struktur Nest History
Kolom meliputi id, timestamp, close, openingPrice, dan recommendation.

### 7.6 Migrasi
Database memakai `version: 3`.

- versi lama <2 membuat tabel Gold, Nest, dan Market Data serta merekonstruksi Pivot;
- versi lama <3 memastikan beberapa tabel dibuat jika belum ada.

Migrasi lama dapat merekonstruksi tabel Pivot pada upgrade dari versi 1 dan berpotensi memengaruhi data lama, tetapi tidak ditemukan bukti bahwa migrasi pernah dijalankan pada database aktual.

### 7.7 Penyimpanan Lain

- cache memori: `HistoryService`;
- preferensi tema: SharedPreferences;
- chart: tidak ada penyimpanan market lokal dari widget TradingView;
- berita: tidak ada cache;
- hasil kalkulasi sebelum disimpan: hanya state ViewModel.

## 8. Integrasi API dan Sumber Data

### 8.1 Ringkasan Sumber Eksternal

| Sumber | Penggunaan | Metode | Output |
|---|---|---|---|
| Newsmaker Historical Data | Pivot/NEST historis dan cache | HTTP GET | JSON |
| Google Finance | kurs USD/IDR | HTTP GET + scraping regex | HTML |
| Frankfurter API | kurs fallback | HTTP GET | JSON |
| Open Exchange Rate API | kurs fallback | HTTP GET | JSON |
| CNBC Indonesia RSS | berita dashboard/all news | HTTP GET | RSS/XML |
| TradingView | grafik komoditas dan indeks | WebView/JavaScript | widget web |
| WhatsApp | customer service | URL eksternal | notifikasi/tombol |

### 8.2 API Newsmaker
Endpoint digunakan dengan parameter `category`. Nilai yang dipakai adalah LGD Daily, HSI Daily, dan SNI Daily. Kode menyaring hari bank dan batas tanggal, membalik urutan, serta membatasi 100 data terbaru.

### 8.3 Kurs Live
Saat init Kalkulator Emas, service mencoba Google Finance lalu dua API cadangan. Kode tidak menampilkan API key pada fallback. Satu service market lain mempunyai credential terprogram, tetapi penggunaannya tidak ditemukan pada alur kalkulator atau chart yang diperiksa.

### 8.4 Penanganan Error
Pada API Newsmaker, kegagalan API ditangkap dan cache SQLite tetap dipakai. Pada RSS, error ditampilkan sebagai pesan user-facing. Pada kurs live, kegagalan per provider dilewati ke provider berikutnya. Pada TradingView, tidak ada handler error jaringan spesifik selain loading controller dan buka browser.

## 9. Implementasi UI dan Navigasi

UI dibangun menggunakan Material 3? Implementasi sumber tidak secara eksplisit mengatur `useMaterial3`, sehingga penggunaan paling tepat adalah theme Flutter bawaan yang dikonfigurasi secara manual.

Tema mengatur:

- warna latar;
- card;
- border;
- teks;
- warna positif/negatif;
- chart WebView.

Fitur navigasi utama:

- dashboard ke fitur lewat route atau `Navigator.push`;
- tombol back pada layar kalkulator/detail;
- accordion “Konsep Transaksi” menuju NEST dan Pivot;
- detail riwayat melalui argumen route;
- tautan eksternal melalui `url_launcher`.

UI menyediakan loading state pada berita, Newsmaker, dan kalkulasi; empty state pada riwayat dan data historis. Beberapa error hanya dicetak ke debug print dan tidak disampaikan ke user.

## 10. Testing dan Kualitas Kode

### 10.1 File Test

| File | Jenis | Fokus |
|---|---|---|
| `test/pivot_point_logic_test.dart` | unit test | rumus dan rekomendasi Pivot |
| `test/history_viewmodel_test.dart` | unit test/ViewModel | perubahan state local dan hapus riwayat |
| `test/gold_calculator_ui_test.dart` | widget test | teks entri Kalkulator Emas |
| `test/widget_test.dart` | widget test | teks shell aplikasi |

Tidak ditemukan integration test atau test end-to-end.

### 10.2 Eksekusi Test
`flutter test` dijalankan pada 9 Desember 2026. Hasil:

- suite terkait `pivot_point_logic_test.dart` lulus;
- suite terkait `history_viewmodel_test.dart` lulus pada state lokal, tetapi mencatat SQLite belum terinisialisasi pada environment test;
- `gold_calculator_ui_test.dart` gagal karena teks yang diuji tidak ada pada UI aktual;
- `widget_test.dart` gagal karena teks lama `"EWF Staff Utility"` tidak sesuai UI aktual.

Seluruh suite tidak lulus secara keseluruhan.

### 10.3 Static Analysis
`flutter analyze` dijalankan dan menghasilkan 8 issue:

- satu isu dependency: `shared_preferences` belum tercantum pada manifest;
- dua atau lebih warning unused pada dashboard dan import berita;
- beberapa lint informasi pada kode;
- beberapa `avoid_print`;
- satu lint super parameter pada `TradingViewWidget`.

Tidak ditemukan error compiler pada hasil analyze, tetapi status analyze exit code bukan nol karena warning/info sesuai konfigurasi.

### 10.4 Potensi Bug dan Kode Tidak Digunakan

- test widget memakai copy teks lama yang tidak sesuai UI;
- `shared_preferences` bisa menjadi dependency tidak tersedia pada build bersih;
- label sumber berita UI tidak konsisten dengan feed aktual;
- tabel `app_settings` tidak terbukti dipakai untuk theme;
- `CommodityChartViewModel` dan beberapa entity/widget lama tidak terhubung pada jalur utama;
- `_FeatureItem` pada dashboard dinyatakan tetapi tidak digunakan;
- beberapa komentar menonjolkan “Investing.com”, sedangkan service aktual CNBC;
- `NestViewModel.calculateManual()` memakai delay 300 ms tanpa kebutuhan asynchronous yang jelas;
- `NestScreen` tidak meneruskan `onCalculate` pada widget tabel historis;
- CRUD History menambahkan entry ke memori sebelum operasi SQLite selesai; kegagalan DB belum mengembalikan error ke UI;
- `_initData()` pada Pivot dan NEST membungkus cache/API dalam catch tetapi tidak menyampaikan status ke user;
- parsing market mengabaikan data yang memiliki nilai nol tanpa validasi lengkap.

## 11. Analisis Potensi Keamanan

### 11.1 Credential
Repository menyimpan satu nilai API key sebagai konstanta source pada `lib/core/services/api_service.dart`. Nilai tersebut tidak disalin ke dokumen ini. Potensi risikonya adalah penyalahgunaan credential jika aplikasi dibongkar atau repository tidak privat.

Rekomendasi umum: jangan menyimpan secret yang sensitif di binary; gunakan konfigurasi backend atau key yang dibatasi berdasarkan domain/package serta mekanisme server proxy. Namun hal ini merupakan rekomendasi, bukan temuan pembobolan atau penyalahgunaan.

### 11.2 Data dan URL Eksternal

- data riwayat disimpan lokal pada SQLite;
- tidak ditemukan autentikasi atau enkripsi database pada level aplikasi;
- tabel tidak menyimpan password atau credential login;
- API key tidak terenkripsi;
- tautan eksternal memakai URL yang sudah tertulis pada source.

### 11.3 Keamanan WebView
TradingView ditampilkan melalui WebView dengan JavaScript unrestricted. Ini diperlukan untuk widget TradingView, tetapi menambah permukaan risiko jika konten yang dimuat tidak berasal dari domain yang dipercaya atau diperluas ke navigasi web bebas.

## 12. Audit Implementasi dan Gap

| No. | Modul/Fitur | Kondisi Implementasi | Bukti Source Code | Kekurangan/GAP | Rekomendasi |
|---|---|---|---|---|---|
| 1 | Dashboard | Terimplementasi | `dashboard_screen.dart`, `dashboard_viewmodel.dart` | Harga emas hard-coded dan tidak terbukti aktual | Hubungkan ke sumber data atau beri label jelas sebagai placeholder |
| 2 | Kalkulator Emas | Terimplementasi dan berfungsi | `gold_calculator_viewmodel.dart`, `gold_calculator_result_view.dart` | Logic tidak memakai use case/repository; beberapa truncation menghasilkan perbedaan hasil | Satu sumber kalkulasi tunggal dengan unit test dan rule pembulatan eksplisit |
| 3 | Validasi Kalkulator | Terimplementasi | `GoldCalculatorViewModel.validateInputs()` | Tidak ada pesan per baris atau pemrosesan batas nilai yang sangat besar | Tambahkan batas nilai dan validasi format terstruktur |
| 4 | Kurs Live | Terimplementasi | `api_service.dart`, `gold_calculator_viewmodel.dart` | Bergantung pada scraping Google dan fallback eksternal | Pindahkan fetching ke backend/API stabil atau dokumentasikan SLA |
| 5 | Pivot Point | Terimplementasi | use case dan test | Terjadi ketergantungan API Newsmaker | Pertahankan cache dan tambahkan status sinkronisasi user-facing |
| 6 | Sinyal Pivot | Terimplementasi | `calculate_pivot_point.dart` | OP tidak diisi menghasilkan `-`, bukan sinyal | Pertahankan perilaku atau nyatakan bahwa rekomendasi membutuhkan OP |
| 7 | NEST | Terimplementasi sebagian | `nest_viewmodel.dart` | Sinyal terbalik terhadap rumus referensi pada prompt | Sesuaikan requirement atau dokumentasikan secara eksplisit jika behavior saat ini merupakan aturan bisnis yang disetujui |
| 8 | NEST Historis | UI tersedia, aksi hitung tidak terhubung | `nest_screen.dart`, `newsmaker_table_widget.dart` | No `onCalculate` pada widget tabel | Tambahkan aksi hitung untuk baris historis |
| 9 | Grafik TradingView | Terhubung eksternal | `tradingview_widget.dart`, `commodity_chart_screen.dart` | Tidak dapat diverifikasi sebagai real-time melalui repository saja | Tambahkan status loading/error dan verifikasi availability di device |
| 10 | Berita | Terimplementasi dari RSS | `news_service.dart`, `news_viewmodel.dart` | Tidak ada cache; metadata source salah/inkonsisten | Sinkronkan label sumber dan tambahkan cache/fallback |
| 11 | History | Terimplementasi | `history_service.dart`, `history_viewmodel.dart` | Kegagalan SQLite dapat bersifat tersembunyi | Return error dan tampilkan feedback |
| 12 | SQLite | Terimplementasi | `database_helper.dart` | Migrasi lama berpotensi kompleks dan tabel app_settings tidak dipakai | Tambahkan migration test dan konsolidasi source tema |
| 13 | Tema | Terimplementasi | `theme_controller.dart`, `settings_screen.dart` | `shared_preferences` tidak tercantum pada pubspec | Tambahkan dependency secara resmi |
| 14 | Testing | Sebagian tersedia | folder `test/` | Dua widget test gagal; tidak ada integration test | Perbarui teks test dan tambahkan test usecase, SQLite, dan error state |
| 15 | Static Analysis | Menemukan isu | `flutter analyze` | 8 warning/info | Bersihkan unused, print, dan manifest dependency |
| 16 | Kontribusi tim | Sebagian dapat dibuktikan | git log | Pembagian mahasiswa/anggota tim belum dapat diverifikasi | Lampirkan attribution, commit owner, atau catatan pembagian tugas resmi |

## 13. Kesimpulan Kondisi Aplikasi

EWF Utility merupakan aplikasi Flutter dengan implementasi fitur yang cukup lengkap untuk kalkulator emas, Pivot Point, NEST, riwayat, berita, grafik TradingView, dan tema. State management memakai `Provider/ChangeNotifier`, routing menggunakan `MaterialApp.onGenerateRoute`, dan penyimpanan lokal menggunakan SQLite serta SharedPreferences.

Lapisan domain/data/presentation tersedia pada Kalkulator Emas dan Pivot Point, tetapi penerapan MVVM tidak seragam. Gold Calculator memiliki implementasi domain yang tersedia tetapi tidak dipakai oleh ViewModel. Pivot Point memiliki use case/repository/data source yang lebih lengkap. NEST dan Dashboard masih berpusat pada ViewModel/Service.

Temuan gap paling penting:

1. aturan NEST berbeda dari aturan referensi prompt;
2. Kalkulator Emas memotong beberapa nilai dan menggunakan logika yang tidak sinkron dengan repository;
3. dependency SharedPreferences belum tercantum;
4. test widget gagal karena teks lama dan dua suite membutuhkan penyesuaian;
5. berita menampilkan metadata sumber yang tidak konsisten;
6. dashboard memiliki data harga emas placeholder;
7. satu API key terprogram terdapat pada source code;
8. mode historis NEST tidak memiliki aksi kalkulasi.

## 14. Rekomendasi Penyempurnaan

1. Tetapkan satu rumus Kalkulator Emas dan satu pembulatan yang konsisten dalam use case.
2. Konfirmasikan aturan bisnis NEST dengan pemilik aplikasi, lalu sesuaikan kode/teks/test.
3. Aktifkan Kalkulator Emas untuk memanggil repository/use case.
4. Tambahkan `shared_preferences` ke dependency manifest.
5. Perbarui widget test agar mencocokkan teks UI aktual.
6. Tambahkan unit test untuk Kalkulator Emas, NEST, kurs fallback, dan migration SQLite.
7. Tambahkan integration test dengan database FFI atau mock database.
8. Pastikan label sumber berita aktual dan sumber fallback terdokumentasi.
9. Tampilkan status sinkronisasi API/cache di UI serta pesan error yang spesifik.
10. Pindahkan API key ke mekanisme backend atau konfigurasi rahasia yang tidak dikompilasi langsung ke aplikasi.
11. Tambahkan aksi Hitung pada tabel historis NEST.
12. Rapikan import dan elemen UI yang tidak digunakan berdasarkan hasil analyzer.

## 15. Kontribusi dan Pembagian Pekerjaan

Repository tidak memuat dokumen tim atau pembagian tugas yang dapat menjadi bukti formal. Dari git log lima commit terakhir, ditemukan author:

- MahendraStevioly;
- Hizkia Triputra Gultom.

Pesan commit menunjukkan beberapa revisi pada bug historis, API, history, dan kalkulator. Namun repository tidak cukup untuk membuktikan bahwa Mahendra berfokus pada backend dan Hizkia pada frontend, atau pembagian tugas detail pada setiap fitur.

Kesimpulan yang dapat diverifikasi:

- terdapat kontribusi yang tercatat oleh lebih dari satu author;
- commit Mahendra berkaitan dengan revisi bug data historis/history;
- commit Hizkia berkaitan dengan perbaikan delete history/kalkulator.

Kontribusi mahasiswa atau anggota tim secara terperinci tetap harus diverifikasi melalui catatan PLK, wawancara, atau bukti kerja tambahan.

## 16. Lampiran Referensi Source Code

### Identitas dan Startup
- `pubspec.yaml`
- `lib/main.dart`
- `lib/app.dart`
- `lib/core/constants/app_constants.dart`

### Routing dan Arsitektur
- `lib/core/routes/app_routes.dart`
- `lib/features/gold_calculator/domain/usecases/calculate_physical_gold.dart`
- `lib/features/gold_calculator/domain/repositories/gold_calculator_repository.dart`
- `lib/features/gold_calculator/data/repositories/gold_calculator_repository_impl.dart`
- `lib/features/pivot_point/domain/usecases/calculate_pivot_point.dart`
- `lib/features/pivot_point/data/repositories/pivot_point_repository_impl.dart`

### Kalkulator dan Konsep Transaksi
- `lib/features/gold_calculator/presentation/viewmodels/gold_calculator_viewmodel.dart`
- `lib/features/gold_calculator/presentation/views/gold_calculator_input_view.dart`
- `lib/features/gold_calculator/presentation/views/gold_calculator_result_view.dart`
- `lib/features/pivot_point/presentation/viewmodels/pivot_point_viewmodel.dart`
- `lib/features/pivot_point/presentation/views/pivot_point_screen.dart`
- `lib/features/nest/presentation/viewmodels/nest_viewmodel.dart`
- `lib/features/nest/presentation/views/nest_screen.dart`

### Dashboard, News, dan Chart
- `lib/features/dashboard/presentation/views/dashboard_screen.dart`
- `lib/features/dashboard/presentation/viewmodels/dashboard_viewmodel.dart`
- `lib/features/news/data/services/news_service.dart`
- `lib/features/news/presentation/viewmodels/news_viewmodel.dart`
- `lib/features/commodity_chart/presentation/views/commodity_chart_screen.dart`
- `lib/features/commodity_chart/presentation/widgets/tradingview_widget.dart`
- `lib/features/commodity_chart/presentation/widgets/embedded_chart_section.dart`

### History dan Database
- `lib/core/database/database_helper.dart`
- `lib/core/services/history_service.dart`
- `lib/features/history/presentation/viewmodels/history_viewmodel.dart`
- `lib/features/history/presentation/views/history_screen.dart`
- `lib/features/history/presentation/views/gold_detail_screen.dart`
- `lib/features/history/presentation/views/pivot_detail_screen.dart`
- `lib/features/history/presentation/views/nest_detail_screen.dart`

### Theme dan Integrasi Eksternal
- `lib/core/theme/theme_controller.dart`
- `lib/features/settings/presentation/views/settings_screen.dart`
- `lib/core/services/api_service.dart`
- `lib/features/pivot_point/data/datasources/newsmaker_api_service.dart`
- `lib/core/services/scraping_service.dart`
- `lib/core/services/pdf_export_service.dart`

### Testing
- `test/pivot_point_logic_test.dart`
- `test/history_viewmodel_test.dart`
- `test/gold_calculator_ui_test.dart`
- `test/widget_test.dart`
