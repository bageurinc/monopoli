# Petak Rintis

Game papan bisnis untuk Android dan Chrome. Pemain membangun usaha di kota-kota Indonesia.
Bisa dimainkan 2 sampai 4 orang di satu perangkat, melawan bot, atau online dengan kode ruangan.

<img src="docs/menu.png" alt="Layar utama Petak Rintis" width="320">

## Dua peta

Di **Main baru → Pilih peta**, pilih Nusantara Modern atau Kerajaan Nusantara. Geser pratinjau untuk memutar papan atau menggeser pandangan. Di lobi online hanya pemilik ruangan yang bisa mengubah pilihan. Setelah mulai, ikon peta mengatur tampilan papan. Simpanan lama memakai Nusantara Modern.

Kerajaan Nusantara memakai jalur melingkar dengan empat gerbang. Di mode Cepat, miliki semua kerajaan dalam satu wilayah tanpa menggadaikan satu pun (5, 7, 5 atau 7 kerajaan) untuk menang. Petak kartu dan pajak tidak diperlukan. Harga memakai emas dengan nilai transaksi yang sama seperti di peta modern. Miniatur terinspirasi oleh berbagai masa dan wilayah Nusantara.

Sebelum merilis, jalankan migrasi D1 sampai `0003_talent.sql` dan perbarui server serta klien bersama. Pilihan talent menggunakan protokol 5 dengan pesan lobi tambahan.

## Dua mode

| | Cepat | Klasik |
|---|---|---|
| Papan | 24 kota, 8 warna | 18 kota dan 3 transportasi |
| Menang | Kuasai 3 warna atau semua kota di satu sisi papan, atau terkaya saat putaran habis | Pemain terakhir yang bertahan, atau terkaya saat putaran habis |
| Rebut kota | Setelah membayar sewa, boleh diambil alih seharga 2x nilai kota, kecuali yang sudah punya Ikon Kota | Tidak ada |
| Lelang dan tawar-menawar | Hanya lelang aset milik sendiri | Lelang aset sendiri, lelang petak kosong, dan tawar-menawar |
| Kemampuan karakter | Berlaku | Tidak berlaku |
| Tantangan | Ada | Ada |
| Batas putaran | 12, 20, atau tanpa batas | 15, 25, atau tanpa batas |

Kota tumbuh dari lahan ke warung, ruko, gedung, lalu Ikon Kota, bangunan khas kota itu.

## Misi rahasia

Misi aktif secara bawaan dan bisa dimatikan saat menyiapkan permainan. Di lobi online hanya pemilik ruangan yang memilih. Simpanan lama tetap dilanjutkan tanpa misi.

Ketuk **Misi** untuk melihat progres. Saat berbagi perangkat, serahkan perangkat kepada pemain yang namanya tampil sebelum membuka misi. Di ruang online, server hanya mengirim misi milik pemain tersebut. Setelah permainan selesai, semua misi tampil di hasil akhir.

Setiap pemain mendapat satu target acak yang berbeda. Hadiah 150 jt atau 150 emas langsung dibayarkan satu kali ketika target tercapai.

- Miliki lima kota atau kerajaan tanpa gadai.
- Miliki tiga bangunan tingkat tiga atau lebih tinggi.
- Kumpulkan 2.000 jt atau 2.000 emas tunai setelah dikurangi sisa pinjaman.
- Lewati tiga putaran berturut-turut tanpa membayar sewa. Kartu Bebas Sewa menjaga rentetan ini.
- Kuasai ketiga petak transportasi tanpa gadai. Target ini hanya tersedia di mode Klasik.

## Bank dan pemulihan

Nilai berikut memakai juta rupiah di peta Modern dan emas di peta Kerajaan.

- **Bank** memberi satu pinjaman 200 per pemain per permainan. Bunga tetap 10% membuat total pembayaran 220. Setiap melewati Mulai, bank memotong 110 dari bonus sampai lunas. Pemain bisa melunasi lebih awal di Bank. Sisa pinjaman mengurangi kekayaan bersih.
- **Bantuan darurat** memberikan 100 sekali saat uang tunai tidak cukup untuk tagihan wajib. Ketuk bantuan lalu pilih Bayar jika dana sudah cukup.
- **Lelang aset** tersedia di kedua mode melalui Bank → Kelola dan lelang aset → pilih aset. Setiap pemain bisa mengadakan satu lelang per putaran untuk petak tanpa bangunan yang tidak digadai. Tawaran pertama minimal 10 di atas nilai gadai. Penjual tidak ikut menawar. Jika semua mundur, aset tetap menjadi milik penjual. Tagihan yang tertunda dilanjutkan setelah lelang.
- **Kartu Pemulihan** memberi 150 secara langsung, maksimal sekali per pemain. Mulai putaran ke-3, pemain di peringkat terbawah yang tertinggal setidaknya 200 dari pemimpin punya peluang 25% pada awal gilirannya.
- Jika jumlah maksimal dari dana, penjualan, gadai, bantuan, dan pinjaman masih tidak cukup, pemain bangkrut.

## Talent, level, dan misi harian

Pilih satu talent di pengaturan pemain lokal atau di lobi online. Dari beranda, ketuk avatar di kanan atas lalu pilih **Talent**. Ketuk salah satu cabang untuk menyimpannya sebagai bawaan online di ruangan berikutnya. Untuk tamu, pilihan ini berlaku bagi Pemain 1 saat memulai permainan lokal baru selama aplikasi terbuka. Proteksi I menjadi pilihan awal. Server mengunci pilihan saat permainan dimulai. Semua pilihan tersedia sejak level 1 di kedua peta dan mode, termasuk untuk tamu. Simpanan lama dilanjutkan tanpa menambahkan talent di tengah permainan.

| Jalur | Pemicu bantuan bank |
|---|---|
| Proteksi | Terkena sewa yang tidak dibatalkan kartu. Pemilik tetap menagih sewa penuh. |
| Tabungan | Mendapat bonus saat melewati Mulai. |
| Kontraktor | Membayar pembangunan. Renovasi gratis tidak menghabiskan jatah. |

Cabang I memberi hingga 10 sekali, cabang II hingga 6 masing-masing dua kali per permainan. Bantuan otomatis dibatasi nilai transaksi dalam jt atau emas. Buka Aset untuk melihat jatah yang terpakai. Angka bantuan tetap dan tidak dikalikan kemampuan karakter.

Profil memakai hasil online berpoin yang sudah tersimpan di server, termasuk riwayat sebelum pembaruan. Satu laga memberi 20 XP dan kemenangan memberi tambahan 10 XP. Setiap 100 XP naik satu level hingga level 50. XP tetap tercatat setelah itu. Gelar berubah pada level 5, 10, 15, 20, 30, 40 dan 50. Setiap jalur talent naik dari Pemula ke Terampil setelah 5 laga berpoin dan Ahli setelah 20. Riwayat tanpa pilihan talent tidak menambah penguasaan. Gelar dan penguasaan tidak memengaruhi modal, dadu, hadiah atau batas penggunaan.

**Skin dadu** mengubah tampilan dadu dan gelas: Kayu klasik (level 1), Bambu (level 5), dan Batik emas (level 10). Daftarnya ada di `Models.SKINS`. Pilihan tersimpan di perangkat bersama akun, dan kembali ke kayu saat keluar dari akun. Skin dipakai untuk lemparan pemain di permainan lokal. Bot dan permainan online tetap memakai kayu.

Misi harian terpisah dari misi rahasia dalam pertandingan. Selesaikan satu laga berpoin (+15 XP), menang sekali (+20 XP), dan selesaikan tiga laga berpoin (+25 XP). Bonus otomatis dihitung satu kali per misi per tanggal WIB dari waktu laga berakhir. Buka **Misi harian** dari menu avatar untuk melihat progres terbaru. Bermain lokal, keluar sebelum selesai atau hanya melawan bot dan tamu tidak menghasilkan XP.

## Karakter

Semua karakter gratis dan terbuka sejak awal. Kemampuannya kecil dan hanya berlaku di mode Cepat. Angka simulasi dalam dokumen ini berasal dari versi sebelum penambahan misi dan pinjaman.

| Karakter | Kemampuan | Menang, 2 pemain | 3 pemain | 4 pemain |
|---|---|---|---|---|
| Mandor | Biaya bangun lebih murah 15% | 53,1% | 35,5% | 25,6% |
| Juragan | Menerima sewa 10% lebih besar | 46,0% | 31,9% | 25,2% |
| Kurir | Membayar sewa 12% lebih murah | 47,7% | 32,5% | 25,4% |
| Pelaut | Bonus lewat Mulai 15% lebih besar | 51,5% | 35,2% | 24,4% |
| Pengacara | Bebas pajak dan lolos dari petak Masuk Penjara | 52,9% | 32,7% | 24,6% |
| Makelar | Ambil alih kota lebih murah 35% | 48,9% | 32,0% | 24,8% |

Angka dari 3.600 permainan antarbot per jumlah pemain, 20 putaran. Nilai seimbangnya 50%, 33,3%, dan 25%. Kemampuan diatur di `scripts/core/characters.gd`.

Dalam simulasi yang sama, 1% sampai 7% permainan 20 putaran berakhir lewat menang kilat (3 warna atau satu sisi). Sisanya hampir semua ditentukan kekayaan.

## Tantangan

Di kedua mode dan peta, pilih frekuensi sebelum bermain. Di ruang online, pemilik ruangan yang mengaturnya. Peristiwa global dapat dimulai sejak putaran ke-3, kecuali pada putaran terakhir.

| Frekuensi | Peluang per putaran yang memenuhi syarat |
|---|---|
| Mati | Tidak ada peristiwa global |
| Rendah | 25%, dengan satu putaran jeda |
| Normal (bawaan) | 50%, dengan satu putaran jeda |
| Tinggi | 100%, tanpa jeda selama tidak ada peristiwa yang masih berlangsung |

| Tantangan | Akibat untuk semua pemain |
|---|---|
| Izin Dipersulit | Tidak ada yang bisa membangun selama satu putaran |
| Banjir | Satu bangunan acak milik tiap pemain turun satu tingkat |
| Gempa Bumi | Bangunan tertinggi milik tiap pemain turun satu tingkat |
| Mati Lampu | Sewa tinggal separuh selama satu putaran |
| Harga Semen Naik | Biaya bangun naik 50% selama satu putaran |
| Musim Mudik | Sewa naik 50% selama satu putaran |
| Iuran Dadakan | Tiap pemain membayar 10% uang tunainya |
| Gunung Meletus | Satu kelompok warna acak bebas sewa selama satu putaran |
| Angin Puting Beliung | Satu bangunan acak per pemain turun satu tingkat |
| Krisis Ekonomi | Sewa turun 50% selama satu putaran |
| Ledakan Ekonomi | Sewa menjadi dua kali lipat selama satu putaran |
| Program Pembangunan | Biaya bangun turun 50% selama satu putaran |
| Festival Nasional atau Festival Kerajaan | Tiap pemain menerima 100 jt atau 100 emas |
| Pandemi | Sewa turun 25% selama dua putaran, termasuk putaran terakhir bila sudah berlangsung |
| Kebakaran | Satu bangunan acak per pemain turun hingga dua tingkat |

## Kartu dan inventori

- Kejutan dan Gotong Royong masing-masing berisi 30 kartu. Ketuk **Kartu** untuk melihat hingga tiga kartu simpanan. Saat penuh, kartu simpanan baru ditukar dengan 50 jt atau 50 emas. Nilai yang sama berlaku untuk kartu perlindungan bencana saat peristiwa dimatikan dan kelebihan kartu dari simpanan lama.
- Sebelum lemparan, gunakan Renovasi Gratis atau Subsidi 50% pada lokasi yang boleh dibangun. Tiket Perjalanan menggantikan satu lemparan dan memindahkan pemain maju ke kota atau kerajaan lain pilihannya. Bonus melewati Mulai dan aturan petak tujuan tetap berlaku.
- Bebas Penjara atau Bebas Kurungan bisa dipakai saat ditahan. Bebas Sewa dan Bebas Pajak otomatis terpakai saat ada tagihan yang sesuai.
- Bebas Bencana melindungi dari satu kejadian yang akan merusak bangunan. Asuransi Properti melindungi dari dua kejadian. Setelah perlindungan pertama, kartu berubah menjadi Bebas Bencana.
- Saat bencana, ganti rugi otomatis menutup separuh biaya bangun per tingkat yang hilang. Ini terpisah dari bantuan saat kekurangan uang. Ikon Kota tahan bencana.
- Daftarnya di `Board.CHALLENGES` (`scripts/core/board.gd`), jadwalnya di `RintisGame._new_round`.

## Saat uang tidak cukup

Pemain bisa memakai bantuan, meminjam, memilih aset sendiri, atau menekan **Jual otomatis**. Tiga kriterianya: Jaga bangunan, Jaga kepemilikan, dan Sesedikit mungkin. Aset yang dilepas tampil sebelum dipilih, lalu tagihan langsung dibayar. Bantuan, pinjaman, dan lelang tidak dipakai otomatis. Kriterianya ada di `scripts/core/auto_sell.gd`.

## Kenapa adil

- Semua pemain, termasuk bot, memakai aturan dan jalur aksi yang sama (`RintisGame.apply`).
- Dadu, kocokan kartu, dan tantangan berasal dari satu kunci acak. SHA-256 kunci itu tampil sejak awal, dan kunci aslinya dibuka setelah permainan selesai (`scripts/core/fair_random.gd`).
- Urutan main diacak. Pemain yang jalan belakangan mendapat tambahan modal 50 jt per urutan.
- Tidak ada pembelian apa pun yang memengaruhi permainan.

Peluang menang empat bot identik di mode Klasik, 1.500 permainan 20 putaran:

| Urutan main | Tanpa modal tambahan | Dengan modal tambahan |
|---|---|---|
| 1 | 32,1% | 27,9% |
| 2 | 24,9% | 24,8% |
| 3 | 23,6% | 24,7% |
| 4 | 19,4% | 22,6% |

Di mode Cepat, urutan 1 sampai 4 menang 25,8%, 24,0%, 26,2%, dan 24,0% (3.600 permainan 20 putaran).

## Menjalankan

Butuh [Godot 4.8](https://godotengine.org/download). Buka folder ini di Godot lalu tekan F5.

```sh
godot --headless --path . --import                                 # sekali setelah clone
godot --headless --path . -s tests/run_tests.gd                    # uji aturan
godot --headless --fixed-fps 60 -s tests/card_view.gd             # uji misi, bank, lelang, inventori dan animasi
godot --headless --path . -s tests/opening.gd                      # uji suara pembuka
godot --headless --path . -s tests/simulate.gd -- 1500 4 20 "" cepat   # simulasi keadilan; pilihan lain ada di berkasnya
godot --headless --path . --export-debug Android build/petak-rintis.apk
```

## Simulasi keseimbangan

Gunakan Node 24. Satu blok mencakup 432 permainan bot dengan kedua peta, mode Cepat 20 putaran dan Klasik 25 putaran, masing-masing untuk 2, 3 dan 4 pemain. Setiap posisi mencoba setiap pasangan karakter dan talent sekali per blok. Benih tetap membuat hasil bisa diulang. Nomor talent 0–5 berurutan dari Proteksi I, Proteksi II hingga Kontraktor II.

```sh
godot --headless --fixed-fps 60 -s tests/progress_view.gd
mkdir -p build
node tests/balance.mjs 100 > build/balance.json
node tests/balance.mjs 144 --paired > build/paired.json
```

Laporan memuat frekuensi menang per urutan main, karakter, talent dan kombinasinya. Sasaran tiap kelompok adalah 1 dibagi jumlah pemain dengan toleransi 2 poin persentase. Interval Wilson 95% yang seluruhnya di luar sasaran ditandai `timpang`, seluruhnya di dalam `sesuai`, sisanya `belum pasti`. Tambahkan `--strict` setelah jumlah blok untuk keluar dengan status gagal bila ada tanda ketimpangan. Periksa kembali sinyal individual dengan sampel tambahan karena banyak kelompok diuji sekaligus. CI menjalankan satu blok sebagai uji fungsi simulator.

Untuk mengisolasi pengaruh talent, `--paired` mengulang kondisi awal yang sama untuk tiap pilihan bot pertama. Pemain lain, karakter, urutan awal dan benih tetap. Angka 144 berarti 144 kondisi per peta, mode dan jumlah pemain. Dalam JSON, `gained` dan `lost` menghitung hasil menang yang berubah dibanding Proteksi I. Nilai `delta` adalah selisih proporsi menang keseluruhan dibanding Proteksi I.

### Hasil awal enam pilihan talent

Simulasi 100 blok (43.200 laga) dan uji berpasangan 144 kondisi per kelompok (10.368 laga) menghasilkan angka berikut. Kolom biasa memakai 21.600 penampilan tiap talent, termasuk semua jumlah pemain. Kolom berpasangan membandingkan bot yang sama pada 1.728 kondisi per pilihan.

| Talent | Menang biasa | Menang berpasangan |
|---|---:|---:|
| Proteksi I | 7.206 | 634 |
| Proteksi II | 7.157 | 631 |
| Tabungan I | 7.191 | 639 |
| Tabungan II | 7.259 | 637 |
| Kontraktor I | 7.314 | 626 |
| Kontraktor II | 7.073 | 622 |

Selisih tertinggi dan terendah pada uji berpasangan sebesar 0,98 poin persentase. Dari 72 kelompok talent per peta, mode, dan jumlah pemain, 9 sesuai sasaran dan 63 belum pasti. Ada 14 sinyal lain yang perlu diperiksa lagi, yaitu 9 kombinasi karakter dan talent, 4 urutan main, dan 1 karakter. Pengacara menang 56,6% pada Cepat Modern dua pemain. Angka ini berasal dari bot dan belum membuktikan keseimbangan di setiap kelompok pemain manusia.

## Mode online

Satu pemain membuat ruangan, yang lain masuk dengan kode 6 angka atau link `?ruang=123456`. Tamu boleh ikut, tanpa login.

- Server ada di `cloudflare/`: satu Durable Object per ruangan (`room.js`). Dadu, kartu, dan uang dihitung di sana; pemain hanya mengirim pilihan. Kunci dadu baru dikirim setelah permainan selesai.
- `cloudflare/rules.js` dan `bot.js` adalah padanan `scripts/core/`. Ubah aturan di GDScript dulu, lalu di sana. Uji paritas gagal bila hasilnya berbeda.
- `PROTOCOL` di `room.js` dan `online_room.gd` harus sama. Naikkan bila aplikasi lama tidak bisa ikut lagi; pemainnya diminta memperbarui.
- `cloudflare/board.json` dibuat dari `board.gd` dan `characters.gd` oleh `tests/export_board.gd`.
- Satu keputusan dibatasi 60 detik. Setelah itu bot memilihkan, dan setelah dua kali bot menggantikan sampai pemain kembali. Pemain yang terputus digantikan setelah 20 detik.
- Jeda bot di server (`playTime` di `room.js`) mengikuti kecepatan gerakan bawaan, "santai" (`PACES` di `game_screen.gd`). Ubah keduanya bersama.
- Permainan yang ditinggal semua pemain disimpan 24 jam, ruang tunggu 1 jam.
- Chat (`chat_box.gd`) ada di ruang tunggu, selama bermain, dan di layar hasil. Pesan paling panjang 120 huruf, 5 pesan per 10 detik. Ruangan menyimpan 40 pesan terakhir untuk pemain yang menyambung lagi, dan semuanya terhapus saat ruangan ditutup. Emoji dibuang karena hurufnya tidak ada di versi Chrome.

```sh
godot --headless --path . -s tests/export_board.gd                 # setelah mengubah board.gd atau characters.gd
godot --headless --path . -s tests/parity.gd && node tests/parity.test.mjs
npx wrangler@4 dev -c cloudflare/wrangler.jsonc                    # server lokal, setelah ekspor Web dan siapkan.sh
node tests/online.test.mjs ws://localhost:8787                     # uji ruangan
tests/online_client.sh ws://localhost:8787                         # dua layar game sampai selesai, beberapa menit
```

## Profil, riwayat, dan peringkat

Ketuk bilah XP di atas beranda untuk melihat profil atau masuk dengan Google di web. Avatar kanan atas membuka **Profil dan statistik**, **Talent**, **Skin dadu**, **Misi harian**, **Riwayat**, dan **Peringkat**. Tutup halaman dengan tombol × untuk kembali ke menu avatar.

Pemain yang masuk dengan Google punya profil: nama, jumlah menang, dan 20 permainan online terakhir. Hanya permainan online yang dicatat, karena hanya itu yang dihitung server. Tamu tetap bisa main, tanpa riwayat dan poin.

- Tiap lawan yang dikalahkan memberi 10 poin, tiap lawan yang mengalahkan atau seri memberi 3. Lawan dihitung hanya bila ia juga masuk dengan Google.
- Yang meninggalkan permainan mendapat 0. Melawan orang yang sama, 5 permainan per hari yang berpoin.
- Peringkat bulanan mulai dari nol tiap tanggal 1 (WIB). Ada juga peringkat sepanjang masa.
- `cloudflare/accounts.js` memeriksa token Firebase di setiap permintaan, lalu membaca dan menulis D1 `petak-rintis`. Tabelnya di `cloudflare/migrations/`. ID akun tidak pernah dikirim ke pemain lain.
- Hasil yang gagal disimpan tetap ada di ruangan dan dicoba lagi tiap jam, sampai 24 kali.

```sh
godot --headless --fixed-fps 60 -s tests/map_view.gd               # pemilihan petak dan perpindahan pion
node tests/accounts.test.mjs                                       # login, poin, dan data, tanpa server
npx wrangler@4 d1 migrations apply petak-rintis --local -c cloudflare/wrangler.jsonc
npx wrangler@4 dev -c cloudflare/wrangler.jsonc --var AUTH_KEYS:http://localhost:8788
node tests/accounts.test.mjs ws://localhost:8787                   # satu permainan online sampai tercatat
```

Sebelum memasang versi yang punya migrasi baru, jalankan `d1 migrations apply` dengan `--remote`.

## Versi Chrome dan login Google

Alamat game: https://petak-rintis.bageur-inc.workers.dev (Cloudflare Worker `petak-rintis`, berkasnya di `cloudflare/`).

Setiap push ke `main` menguji aturan dan membangun versi Chrome lewat `.github/workflows/web.yml`. Hasilnya dipasang otomatis ke Cloudflare hanya jika repo punya rahasia `CLOUDFLARE_API_TOKEN` (izin Workers Scripts: Edit dan D1: Edit).

Layar pemuatan ada di `web/shell.html`. Langkahnya nyata: unduhan dan mesin 3D dicatat di sana, sedangkan penataan papan, pembukaan menu, dan penutupnya dilaporkan `scripts/ui/main.gd` lewat `petakLoading`.

Login Google memakai Firebase Authentication. Isi `config/firebase` di `project.godot` dengan `firebaseConfig` dari Firebase Console. Nilainya memang ikut terkirim ke browser dan bukan rahasia. Alamat game di atas harus ada di Authentication > Settings > Authorized domains. Kunci service account tidak dipakai dan jangan dimasukkan ke repo.

Sesi login disimpan Firebase di browser pemain. `web/firebase-auth.js` adalah paket npm `firebase` 13.5.1 yang digabung dengan esbuild, berisi hanya fungsi yang dipakai `web/shell.html`.

## Ekspor Android

Ekspor Android butuh export template Godot 4.8 dan Android SDK (cmdline-tools, platform 36, build-tools 36.1.0, platform-tools).

Sebelum ekspor pertama, pasang template Gradle dan plugin Android (login Google dan pembaruan):

```sh
python3 tools/firebase/prepare.py
```

AAB untuk Play Store dibangun dan ditandatangani dengan `tools/build_aab.sh`. Naikkan `version/code` di `export_presets.cfg` lebih dulu. Skrip ini butuh `~/.android/petak-rintis-upload.p12` dan kata sandinya di Keychain Mac (layanan `com.gintekno.petakrintis.upload`, akun `upload`).

Nilai Firebase untuk Android ada di `tools/firebase/res/values/firebase.xml`, diambil dari `google-services.json`. SHA-1 setiap kunci penanda tangan harus terdaftar di Firebase Console > Project settings > `com.gintekno.petakrintis`: kunci debug, kunci upload, dan kunci Play App Signing (Play Console > App integrity).

Pembaruan memakai Play In-App Updates mode flexible (`tools/firebase/java/PetakUpdate.java`). Saat beranda dibuka, Play menawarkan versi baru dan mengunduhnya di latar belakang. Setelah selesai, tombol **Pasang pembaruan** muncul di beranda. Ini hanya jalan bila game dipasang dari Play Store dan `version/code` di `export_presets.cfg` lebih tinggi dari versi terpasang; uji lewat jalur internal testing.

## Isi

- `scripts/core/`: aturan, papan, karakter, dadu, dan bot. Tidak bergantung pada tampilan.
- `scripts/net/`: sambungan ke ruangan online.
- `scripts/world/`: papan 3D, model kota, bidak, dadu, kamera, dan shader kertas, batik, dan air.
- `scripts/ui/`: semua layar.
- `cloudflare/`: Worker, server ruangan, dan aturan untuk server.
- `tests/`: uji aturan, simulasi, dan uji mode online.

## Aset pihak ketiga

- Huruf Fredoka, lisensi OFL (`assets/fonts/OFL-Fredoka.txt`).
- Ikon Lucide, lisensi ISC (`assets/icons/LICENSE-lucide.txt`).
- Suara pembuka permainan (`assets/vo/mulai.mp3`) dibuat dengan ElevenLabs, model `eleven_v4`, suara Elara (`v0BDBRzkDfMWBTyRzQZr`).

Model 3D disusun dari kode (`scripts/world/models.gd`), kecuali dadu dan gelas kocok yang dibuat dengan [Sculta](https://github.com/wrong-nebula/sculta) dari skrip `.sculta` di `assets/models/`. Setelah mengubah skrip, buat ulang `.glb` dengan perintah di baris atasnya. Aturan lengkapnya ada di `docs/model-sculta.md`. Tekstur kertas dan motif batik kawung (`assets/paper/`), ikon aplikasi, dan suara juga dibuat khusus untuk game ini.
