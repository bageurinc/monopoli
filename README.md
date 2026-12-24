# Petak Rintis

Game papan bisnis untuk Android dan Chrome. Pemain membangun startup di kota-kota Indonesia.
Bisa dimainkan 2 sampai 4 orang di satu perangkat, melawan bot, atau online dengan kode ruangan.

<img src="docs/menu.png" alt="Layar utama Petak Rintis" width="320">

## Kenapa adil

- Semua pemain, termasuk bot, memakai aturan dan jalur aksi yang sama (`RintisGame.apply`).
- Dadu dan kocokan kartu berasal dari satu kunci acak. SHA-256 kunci itu tampil sejak awal, dan kunci aslinya dibuka setelah permainan selesai (`scripts/core/fair_random.gd`).
- Urutan main diacak. Pemain yang jalan belakangan mendapat tambahan modal 50 jt per urutan.
- Tidak ada pembelian apa pun yang memengaruhi permainan.

Peluang menang empat bot identik, 1.500 permainan 20 putaran:

| Urutan main | Tanpa modal tambahan | Dengan modal tambahan |
|---|---|---|
| 1 | 32,1% | 27,9% |
| 2 | 24,9% | 24,8% |
| 3 | 23,6% | 24,7% |
| 4 | 19,4% | 22,6% |

## Menjalankan

Butuh [Godot 4.8](https://godotengine.org/download). Buka folder ini di Godot lalu tekan F5.

```sh
godot --headless --path . --import                                 # sekali setelah clone
godot --headless --path . -s tests/run_tests.gd                    # uji aturan
godot --headless --path . -s tests/simulate.gd -- 1500 4 20        # simulasi keadilan
godot --headless --path . --export-debug Android build/petak-rintis.apk
```

## Mode online

Satu pemain membuat ruangan, yang lain masuk dengan kode 6 angka atau link `?ruang=123456`. Tamu boleh ikut, tanpa login.

- Server ada di `cloudflare/`: satu Durable Object per ruangan (`room.js`). Dadu, kartu, dan uang dihitung di sana; pemain hanya mengirim pilihan. Kunci dadu baru dikirim setelah permainan selesai.
- `cloudflare/rules.js` dan `bot.js` adalah padanan `scripts/core/`. Ubah aturan di GDScript dulu, lalu di sana. Uji paritas gagal bila hasilnya berbeda.
- `cloudflare/board.json` dibuat dari `board.gd` oleh `tests/export_board.gd`.
- Satu keputusan dibatasi 60 detik. Setelah itu bot memilihkan, dan setelah dua kali bot menggantikan sampai pemain kembali. Pemain yang terputus digantikan setelah 20 detik.
- Permainan yang ditinggal semua pemain disimpan 24 jam, ruang tunggu 1 jam.

```sh
godot --headless --path . -s tests/export_board.gd                 # setelah mengubah board.gd
godot --headless --path . -s tests/parity.gd && node tests/parity.test.mjs
npx wrangler@4 dev -c cloudflare/wrangler.jsonc                    # server lokal, setelah ekspor Web dan siapkan.sh
node tests/online.test.mjs ws://localhost:8787                     # uji ruangan
tests/online_client.sh ws://localhost:8787                         # dua layar game sampai selesai, beberapa menit
```

## Versi Chrome dan login Google

Alamat game: https://petak-rintis.bageur-inc.workers.dev (Cloudflare Worker `petak-rintis`, berkasnya di `cloudflare/`).

Setiap push ke `main` menguji aturan dan membangun versi Chrome lewat `.github/workflows/web.yml`. Hasilnya dipasang otomatis ke Cloudflare hanya jika repo punya rahasia `CLOUDFLARE_API_TOKEN` (izin Workers Scripts: Edit).

Login Google memakai Firebase Authentication. Isi `config/firebase` di `project.godot` dengan `firebaseConfig` dari Firebase Console. Nilainya memang ikut terkirim ke browser dan bukan rahasia. Alamat game di atas harus ada di Authentication > Settings > Authorized domains. Kunci service account tidak dipakai dan jangan dimasukkan ke repo.

`web/firebase-auth.js` adalah paket npm `firebase` 13.5.1 yang digabung dengan esbuild, berisi hanya fungsi yang dipakai `web/shell.html`.

## Ekspor Android

Ekspor Android butuh export template Godot 4.8 dan Android SDK (cmdline-tools, platform 36, build-tools 36.1.0, platform-tools).

## Isi

- `scripts/core/`: aturan, papan, dadu, dan bot. Tidak bergantung pada tampilan.
- `scripts/net/`: sambungan ke ruangan online.
- `scripts/world/`: papan 3D, model kota, bidak, dadu, dan kamera.
- `scripts/ui/`: semua layar.
- `cloudflare/`: Worker, server ruangan, dan aturan untuk server.
- `tests/`: uji aturan, simulasi, dan uji mode online.

## Aset pihak ketiga

- Huruf Fredoka, lisensi OFL (`assets/fonts/OFL-Fredoka.txt`).
- Ikon Lucide, lisensi ISC (`assets/icons/LICENSE-lucide.txt`).

Semua model 3D disusun dari kode (`scripts/world/models.gd`). Ikon aplikasi dan suara juga dibuat khusus untuk game ini.
