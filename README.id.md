# Photo Backup

**Backup foto dari HP ke PC lewat Wi-Fi rumah - tanpa cloud, tanpa aplikasi di HP.**

Buka halaman dari HP, pilih/drag foto, dan file tersimpan rapi per bulan di PC.
Duplikat otomatis dilewati dengan cek hash SHA-256.

![Platform: Windows 10/11](https://img.shields.io/badge/platform-Windows%2010%2F11-0078D6)
![PowerShell 5.1+](https://img.shields.io/badge/PowerShell-5.1%2B-5391FE)
![Dependencies: none](https://img.shields.io/badge/dependencies-none-success)
![License: MIT](https://img.shields.io/badge/license-MIT-green)

## Menjalankan

```powershell
.\Start-PhotoBackup.bat
# atau
powershell -ExecutionPolicy Bypass -File .\Start-PhotoBackup.ps1
```

Di HP (Wi-Fi sama): buka `http://IP-PC:8748/`.
Jika HP tidak bisa terhubung: jalankan sekali sebagai Admin dengan `-FirewallRule`.

| Opsi | Arti |
| --- | --- |
| `-Port 8749` | Pakai port lain (default `8748`). |
| `-NoBrowser` | Jangan buka browser saat mulai. |
| `-FirewallRule` | Tambah aturan firewall masuk (butuh Administrator). |

## Penyimpanan

```
photos/
  2025-11/
    IMG_001.jpg
  2026-01/
    VID_1.mp4
  .hashes.json        (indeks hash untuk deteksi duplikat)
```

Folder bulan diambil dari tanggal file (last modified dari HP); file tanpa tanggal masuk
bulan berjalan. Karakter tidak aman pada nama file diganti, dan nama yang sudah ada dengan
isi berbeda diberi akhiran ` (1)` alih-alih ditimpa.

## API

| Endpoint | Method | Keterangan |
| --- | --- | --- |
| `/api/photos?name=<nama>&date=<yyyy-mm-dd>` | PUT | unggah file (body biner) |
| `/api/stats` | GET | jumlah & ukuran per bulan |
| `/api/info` | GET | IP & port server |

## Otomatis begitu HP masuk Wi-Fi?

Browser modern tidak mengizinkan unggah file tanpa interaksi, jadi skenario yang paling praktis:

1. **Manual (paling mudah):** tambahkan halaman ini ke Home Screen HP, buka, pilih beberapa
   foto sekaligus dari galeri.
2. **Semi-otomatis (Tasker / MacroDroid):** profil "Wi-Fi terhubung ke SSID rumah" lalu aksi
   "Buka URL" `http://IP-PC:8748/` - halaman langsung tampil begitu HP masuk Wi-Fi.
3. **Sepenuhnya otomatis (aplikasi pihak ketiga):** aplikasi seperti FolderSync di Android
   bisa menyalin folder DCIM ke folder PC lewat SMB/WebDAV begitu Wi-Fi tersambung - PC
   hanya perlu folder share biasa.

## Tes mandiri

```powershell
powershell -ExecutionPolicy Bypass -File .\Test-PhotoBackup.ps1
```

Berjalan di salinan sementara repo dan menyalakan server di port bebas. Yang diperiksa: UI
statis, penempatan folder bulan dari tanggal, duplikat dilewati, dua versi disimpan saat
nama sama dengan isi berbeda, nama tidak aman dibersihkan, statistik per bulan dan `404`.
Tidak butuh HP atau jaringan.

## Batasan

- Hanya foto/video yang dipilih dari HP - tidak ada akses otomatis ke galeri.
- Tidak ada autentikasi - pakai di LAN rumah yang terpercaya.
- Unggahan dialirkan ke disk per 64 KB, jadi ukuran file tidak dibatasi memori PC.

## Lisensi

[MIT](LICENSE) © Reffki Andrea Pratama

English: [README.md](README.md)
