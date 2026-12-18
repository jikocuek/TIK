# TikDL

Aplikasi Android (Flutter) untuk menyimpan video TikTok tanpa watermark, atau musiknya saja. Tema AMOLED hitam, bahasa English / Indonesia.

## Cara mendapatkan APK

1. Push seluruh isi folder ini ke repository GitHub (branch `main`).
2. Buka tab **Actions** → workflow **Build APK** jalan otomatis (±5–8 menit).
3. Unduh `TikDL.apk` dari tab **Releases** atau dari Artifacts.

## Catatan

- Font: Inter (SIL OFL), disertakan di `assets/fonts/`. Mirip San Francisco milik iOS, yang tidak boleh didistribusikan ulang.
- Pengambilan data lewat API publik tikwm.com. Bila berubah, edit `lib/tiktok_service.dart`.
- Video disimpan ke Galeri (album TikDL). Musik disimpan lewat pemilih lokasi sistem.
- APK memakai debug key (untuk pemakaian pribadi).
- Gunakan hanya untuk konten milik sendiri atau yang diizinkan kreatornya.
