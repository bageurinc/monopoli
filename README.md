# Petak Rintis

Game papan bisnis untuk Android dan Chrome. Pemain membangun startup di kota-kota Indonesia.
Versi ini offline: 2 sampai 4 pemain di satu perangkat, melawan teman atau bot.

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

## Versi Chrome dan login Google

Alamat game: https://petak-rintis.bageur-inc.workers.dev (Cloudflare Worker `petak-rintis`, berkasnya di `cloudflare/`).

Setiap push ke `main` menguji aturan dan membangun versi Chrome lewat `.github/workflows/web.yml`. Hasilnya dipasang otomatis ke Cloudflare hanya jika repo punya rahasia `CLOUDFLARE_API_TOKEN` (izin Workers Scripts: Edit).

Login Google memakai Firebase Authentication. Isi `config/firebase` di `project.godot` dengan `firebaseConfig` dari Firebase Console. Nilainya memang ikut terkirim ke browser dan bukan rahasia. Alamat game di atas harus ada di Authentication > Settings > Authorized domains. Kunci service account tidak dipakai dan jangan dimasukkan ke repo.

`web/firebase-auth.js` adalah paket npm `firebase` 13.5.1 yang digabung dengan esbuild, berisi hanya fungsi yang dipakai `web/shell.html`.

## Ekspor Android

Ekspor Android butuh export template Godot 4.8 dan Android SDK (cmdline-tools, platform 36, build-tools 36.1.0, platform-tools).

## Isi

- `scripts/core/`: aturan, papan, dadu, dan bot. Tidak bergantung pada tampilan, sehingga bisa dipakai server untuk mode online.
- `scripts/world/`: papan 3D, model kota, bidak, dadu, dan kamera.
- `scripts/ui/`: semua layar.
- `tests/`: uji aturan dan simulasi.

## Aset pihak ketiga

- Huruf Fredoka, lisensi OFL (`assets/fonts/OFL-Fredoka.txt`).
- Ikon Lucide, lisensi ISC (`assets/icons/LICENSE-lucide.txt`).

Semua model 3D disusun dari kode (`scripts/world/models.gd`). Ikon aplikasi dan suara juga dibuat khusus untuk game ini.
