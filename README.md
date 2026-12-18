# TikDL

Aplikasi Android (Flutter) untuk mengunduh video TikTok tanpa watermark, dengan UI glassmorphism dan animasi halus.

## Cara mendapatkan APK

1. Buat repository baru di GitHub, lalu upload / push seluruh isi folder ini ke branch `main`.
2. Buka tab **Actions** → workflow **Build APK** akan jalan otomatis (±5–8 menit).
3. Unduh `TikDL.apk` dari tab **Releases** (atau dari Artifacts di run tersebut).
4. Install di HP (izinkan "install dari sumber tidak dikenal").

Build ulang kapan saja lewat Actions → Build APK → **Run workflow**.

## Catatan

- Pengambilan video memakai API publik tikwm.com. Jika API berubah/limit, edit `lib/tiktok_service.dart`.
- APK ditandatangani dengan debug key (cukup untuk dipasang pribadi). Untuk Play Store, siapkan keystore sendiri.
- Gunakan hanya untuk konten milik sendiri atau yang diizinkan kreatornya.
