# Photo Backup

Backup foto dari HP ke PC lewat Wi-Fi rumah - tanpa cloud, tanpa aplikasi di HP.
Buka halaman dari HP, pilih/drag foto, dan file tersimpan rapi per bulan di PC.
Duplikat otomatis dilewati dengan cek hash SHA-256.

## Menjalankan

```powershell
.\Start-PhotoBackup.bat
# atau
powershell -ExecutionPolicy Bypass -File .\Start-PhotoBackup.ps1
```

Di HP (Wi-Fi sama): buka `http://IP-PC:8748/`.
Jika HP tidak bisa terhubung: jalankan sekali sebagai Admin dengan `-FirewallRule`.

## Penyimpanan

```
photos/
  2025-11/
    IMG_001.jpg
  2026-01/
    VID_1.mp4
  .hashes.json        (indeks hash untuk deteksi duplikat)
```

Folder bulan diambil dari tanggal file (last modified dari HP).

## API

| Endpoint | Method | Keterangan |
| --- | --- | --- |
| `/api/photos?name=<nama>&date=<yyyy-mm-dd>` | PUT | unggah file (body biner) |
| `/api/stats` | GET | jumlah & ukuran per bulan |
| `/api/info` | GET | IP & port server |

## Otomatis begitu HP masuk Wi-Fi?

Browser modern tidak mengizinkan unggah file tanpa interaksi, jadi skenario yang
paling praktis:

1. **Manual (paling mudah):** tambahkan halaman ini ke Home Screen HP, buka,
   pilih beberapa foto sekaligus dari galeri.
2. **Semi-otomatis (Tasker / MacroDroid):** buat profil "Wi-Fi terhubung ke SSID
   rumah" lalu aksi "Buka URL" `http://IP-PC:8748/` - halaman langsung tampil
   begitu HP masuk Wi-Fi.
3. **Sepenuhnya otomatis (aplikasi pihak ketiga):** aplikasi seperti FolderSync
   di Android bisa menyalin folder DCIM ke folder PC lewat SMB/WebDAV begitu Wi-Fi
   tersambung - PC hanya perlu folder share biasa.

## Sudah diuji

Di PC: unggah 2 file + 1 video - tersimpan ke folder bulan yang benar (2025-11,
2026-01), file berisi sama dilewati sebagai duplikat, `/api/stats` melaporkan
2 file/5 KB. UI: simulasi drop dari browser - satu tersimpan, satu duplikat
dilewati, statistik naik 2 -> 3 file.

## Batasan

- Hanya foto/video yang dipilih dari HP - tidak ada akses otomatis ke galeri.
- Tidak ada autentikasi - pakai di LAN rumah yang terpercaya.
- Ukuran file dibatasi oleh memori PC (bukan streaming penuh ke disk? sudah streaming per 64 KB ke disk).
