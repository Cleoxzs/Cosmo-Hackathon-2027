# ArtifactTone

MVP aplikasi mobile Flutter untuk komunitas hobi & kolektor: memotret atau mengunggah foto artefak/benda koleksi, lalu mengubah spektrum warna dan kecerahannya menjadi musik ambient pentatonik yang menenangkan.

## Fitur Utama
- **Visual-to-Music Sonification**: Resize gambar kecil (16x16), pemindaian kolom kiri-ke-kanan (16 step), ekstraksi RGB & brightness ke tangga nada **C Major Pentatonic** / **A Minor Pentatonic**, lengkap dengan *warmth chordNote* dan *velocity* dinamis.
- **Scanner Interaktif**: Preview foto artefak dengan garis scanner vertikal bercahaya (`AnimatedPositioned`), kontrol Tempo (Slow 800ms / Medium 600ms / Fast 450ms), toggle Scale, dan indikator step/nada/warna dominan.
- **Arsip Komunitas & Mix / Layer**: Koleksi tersimpan (dengan 3 data dummy awal), tombol *Play Preview*, serta fitur **Mix / Layer** untuk memutar 2 artefak bersamaan.
- **Audio Engine + Fallback**: Menggunakan `flutter_midi_pro` dengan file SoundFont `.sf2` lokal, serta fallback otomatis ke `sound_generator` jika `.sf2` belum dimasukkan.

## Cara Menjalankan
1. Install dependencies:
   ```bash
   flutter pub get
   ```
2. (Opsional tapi disarankan) Tambahkan file SoundFont `.sf2` ke:
   ```
   assets/soundfont.sf2
   ```
3. Jalankan di emulator atau HP Android/iOS:
   ```bash
   flutter run
   ```
