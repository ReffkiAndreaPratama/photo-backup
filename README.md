# Photo Backup

**Back up photos from your phone to the PC over home Wi-Fi - no cloud, no app on the phone.**

Open the page from the phone, pick or drag photos, and the files are stored per month on
the PC. Duplicates are skipped automatically with a SHA-256 hash check.

![Platform: Windows 10/11](https://img.shields.io/badge/platform-Windows%2010%2F11-0078D6)
![PowerShell 5.1+](https://img.shields.io/badge/PowerShell-5.1%2B-5391FE)
![Dependencies: none](https://img.shields.io/badge/dependencies-none-success)
![License: MIT](https://img.shields.io/badge/license-MIT-green)

## Run

```powershell
.\Start-PhotoBackup.bat
# or
powershell -ExecutionPolicy Bypass -File .\Start-PhotoBackup.ps1
```

On the phone (same Wi-Fi): open `http://PC-IP:8748/`.
If the phone cannot connect, run once as Administrator with `-FirewallRule`.

| Option | Meaning |
| --- | --- |
| `-Port 8749` | Use another port (default `8748`). |
| `-NoBrowser` | Do not open the browser on start. |
| `-FirewallRule` | Add an inbound firewall rule (needs Administrator). |

## Storage

```
photos/
  2025-11/
    IMG_001.jpg
  2026-01/
    VID_1.mp4
  .hashes.json        (hash index for duplicate detection)
```

The month folder comes from the file date (last modified from the phone); files without a
date go to the current month. Unsafe characters in file names are replaced, and an existing
name with different content gets a ` (1)` suffix instead of being overwritten.

## API

| Endpoint | Method | Description |
| --- | --- | --- |
| `/api/photos?name=<name>&date=<yyyy-mm-dd>` | PUT | Upload a file (binary body) |
| `/api/stats` | GET | Count and size per month |
| `/api/info` | GET | Server IP and port |

## Automatic upload when the phone joins Wi-Fi?

Modern browsers do not allow file uploads without user interaction, so the practical options are:

1. **Manual (simplest):** add the page to the phone home screen, open it, select several
   photos from the gallery.
2. **Semi-automatic (Tasker / MacroDroid):** profile "Wi-Fi connected to home SSID" with an
   action "open URL" `http://PC-IP:8748/` - the page appears as soon as the phone is home.
3. **Fully automatic (third-party app):** apps like FolderSync on Android can copy the DCIM
   folder to a PC folder over SMB/WebDAV - the PC only needs a normal shared folder.

## Self test

```powershell
powershell -ExecutionPolicy Bypass -File .\Test-PhotoBackup.ps1
```

Runs on a temporary copy of the repo and starts the server on a free port. It checks the
static UI, month-folder placement from the date, duplicate skipping, keeping both versions
when a name repeats with different content, unsafe name cleanup, per-month statistics and
`404` handling. No phone or network is needed.

## Limitations

- Only photos/videos selected on the phone - no automatic gallery access.
- No authentication - use it on a trusted home LAN.
- File size is limited by PC memory? No: uploads are streamed to disk in 64 KB chunks.

## License

[MIT](LICENSE) © Reffki Andrea Pratama

Bahasa Indonesia: [README.id.md](README.id.md)
