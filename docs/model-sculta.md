# Aturan membuat model 3D dengan Sculta

Berlaku untuk semua agen dan editor. Semua langkah hanya memakai perintah terminal, dijalankan dari akar repo.
"Wajib" berarti model tidak boleh dipasang bila dilanggar. Selebihnya patokan; bila menyimpang, sebutkan alasannya.

## 1. Pilih alat yang tepat

| Objek | Alat |
|---|---|
| Benda padat yang dilihat dekat: dadu, gelas, piala, peti, roket | Sculta |
| Landmark berlekuk yang sulit dari balok | Sculta, tetapi baca batas di bawah |
| Pohon, air, perahu, warga | `MeshKit`. Geraknya memakai penanda alpha pada warna verteks |
| Warung, ruko, gedung, dan bangunan lain yang dirakit di papan | `MeshKit`. Animasi merakit memakai data per bagian (`CUSTOM0`) |
| Bidak pemain | `MeshKit` di `avatar.gd`. Kepala, badan, tangan, dan kaki digerakkan terpisah |

Model Sculta di game ini diam: tidak bisa bergoyang, mengalir, atau dirakit per bagian. Objek yang butuh itu
tetap di `MeshKit`, atau tanyakan dulu ke pemilik proyek sebelum menambah jalur baru.

## 2. Siapkan

- Versi yang dipakai: Sculta 0.5.1. Cek dengan `sculta --version`. Bila belum ada, ganti `sculta` dengan `npx -y sculta-3d@0.5.1`.
- Baca bahasanya dengan `sculta spec`, dan topik tambahan seperti `sculta spec patterns`. Jangan menebak nama fungsi.
- Baca `assets/models/die_kayu.sculta` dan `cup_batik.sculta` sebagai contoh.
- Tentukan sebelum menulis: ukuran, titik tumpu, arah depan, warna, dan jarak lihatnya. Untuk pengganti model lama, ukur dulu yang lama.

## 3. Tulis skripnya

**Berkas (wajib)**
- `assets/models/<jenis>_<nama>.sculta` dan `.glb` bernama sama, huruf kecil, misalnya `cup_bambu`.
- Baris pertama: apa modelnya dan ukuran yang dipakai kode. Baris kedua: perintah pembuatnya.
- `.glb` selalu dibuat dari `.sculta`. Jangan mengedit `.glb` langsung.
- Commit `.sculta`, `.glb`, dan `.glb.import` bersama. CI tidak memasang Sculta.

**Bentuk (wajib)**
- Satu berkas menghasilkan **satu bagian**. Gabungkan dengan `add`, `cut`, atau `union`. Bagian yang tidak digabung
  dibuang diam-diam: Sculta hanya menulis `NOTE: ... omitted` dan tetap keluar dengan kode 0.
- Beri awalan `_` pada semua bagian pembantu.
- Sculta memakai Z ke atas. Di Godot, `z` menjadi `y`, dan **depan objek adalah `-y` di Sculta** (`+z` di Godot).
- Alas di `z=0` untuk benda yang berdiri. Pusat di titik nol untuk benda yang berputar, seperti dadu.
- Satu satuan Sculta sama dengan satu satuan game. Lahan landmark sekitar 1,9 x 1,7.

**Gaya**
- Siluet dulu, detail belakangan. Objek harus dikenali saat gambarnya hanya selebar 60 piksel.
- Tumpulkan tepi yang terlihat dengan `bevel` atau profil `revolve`. Detail timbul minimal 0,03 satuan; yang lebih tipis hilang di HP.
- Benamkan bagian tempelan sedikit ke badan supaya tidak melayang dan tidak berkedip.
- Akhiri dengan `smooth(35)` untuk benda bersudut atau `smooth(40)` untuk benda bulat.

**Warna**
- Setiap warna memakai `mat("nama", color=(r, g, b))` dengan nilai sRGB 0 sampai 1, yaitu nilai hex dibagi 255.
- Pakai 2 sampai 5 warna. Tiap warna menambah satu draw call.
- Ambil warna dari konstanta di `models.gd` bila cocok. Emas selalu `(0.918, 0.694, 0.235)`.
- Shader kertas hanya membaca warna dasar. `metallic`, `roughness`, `emissive`, transparansi, dan tekstur tidak berpengaruh.
- Jangan memakai `vcolor`. Shader game membaca warna verteks sebagai sRGB dan alpha-nya sebagai penanda gerak, jadi hasilnya salah.
- Jangan mencerahkan warna untuk mengejar cahaya. Cahaya senja sudah menambahkannya.
- `cut` mewariskan warna pemotongnya. Manfaatkan untuk bagian dalam atau titik dadu.

**Anggaran**

| Dilihat | Segitiga | Contoh |
|---|---|---|
| Dekat, satu atau dua buah | sampai 4.000, batas keras 10.000 | dadu 3.880, gelas kayu 2.304 |
| Di papan, kecil atau berulang | sampai 1.500 | landmark |

Bila terlalu berat, kurangi `segs` dan `rings` pada detail kecil yang berulang lebih dulu, bukan pada siluet.

## 4. Buat dan periksa

```bash
cd assets/models && sculta eval --strict --critique --profile visual --out cup_bambu.glb cup_bambu.sculta
```

Wajib: tertulis `OK`, `parts=1` atau semua bagian lain berawalan `_`, `WT=ok`, `NM=0`, `B=0`, dan tidak ada `ERR`, `WARN`, atau `omitted`.
Cocokkan `bbox` dengan ukuran rencana. Perbaiki baris yang disebut galat; jangan menulis ulang seluruh berkas.

## 5. Pasang

- Muat hanya lewat `Models._sculpted("res://assets/models/<nama>.glb")`, dibungkus fungsi bernama di `models.gd`.
  Fungsi itu memasang shader kertas dan menyimpan hasilnya, jadi jangan membuat pemuat atau bahan baru.
- Skin dadu cukup menambah `die_<nama>`, `cup_<nama>`, dan satu baris di `Models.SKINS`. Ukuran wajibnya:
  - Mulut gelas tepat di `z=1.72`, jari-jari paling besar 0,82, dan alas di `z=0`.
  - Badan dadu kubus 1 x 1 x 1 yang berpusat di titik nol. Mulai dari `die_kayu.sculta` dan jangan mengubah letak titiknya.
  - Titik dadu kontras kuat dengan badannya. Skin tidak boleh memengaruhi peluang atau aturan.
- Skin petak papan cukup menambah `petak_<nama>_modern`, `petak_<nama>_kerajaan`, dan satu baris di `Models.BOARD_SKINS`.
  Mulai dari `petak_kayu_*.sculta`; hanya bentuk tepi dan warna bingkai yang boleh berubah. Ukuran wajibnya:
  - Alas di `z=-0.08`, permukaan muka di `z=0.08`, dan bibir di `z=0.12`. Garis luar dan ukuran muka tetap.
  - Bagian muka memakai `mat("muka", ...)`. Game mengganti warnanya sesuai pemilik; bingkai tidak pernah diwarnai.

## 6. Buktikan di Godot

Pratinjau Sculta hanya untuk memeriksa bentuk. Warna dan cahayanya berbeda dari game.

```bash
godot --headless --path . --import
godot --headless --path . -s tests/run_tests.gd
godot --path . --rendering-method gl_compatibility --fixed-fps 60 -s tests/model_view.gd -- cup_bambu
godot --path . --rendering-method forward_plus --fixed-fps 60 -s tests/model_view.gd -- cup_bambu
```

Buka kedua gambar di `build/` dan **lihat sendiri**. Web dan Android memakai `gl_compatibility`, jadi gambar itu yang menentukan.
Lalu lihat objeknya di tempat pemakaiannya dalam game, di peta modern dan kerajaan.

## 7. Selesai bila

- [ ] Skrip, `.glb`, dan `.glb.import` ada, dan `.glb` dibuat dari skrip terakhir
- [ ] Langkah 4 bersih dan `tests/run_tests.gd` lolos
- [ ] Gambar dari kedua renderer sudah dilihat: siluet jelas, arah depan benar, tidak ada lubang atau bagian melayang
- [ ] Jumlah segitiga sesuai anggaran, atau alasannya disebutkan
- [ ] Laporan menyebutkan apa yang belum dicek, misalnya HP sungguhan

Jangan meniru karakter, logo, atau desain bermerek. Jangan menyatakan model selesai hanya karena Sculta menulis `OK`.
