# Tes mandiri Photo Backup - berjalan di SALINAN sementara.
# Pakai: powershell -ExecutionPolicy Bypass -File .\Test-PhotoBackup.ps1

$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
$script:Pass = 0
$script:Fail = 0

function Test-Item {
    param([string]$Name, [scriptblock]$Body)
    try {
        & $Body
        Write-Host "  PASS  $Name" -ForegroundColor Green
        $script:Pass++
    } catch {
        Write-Host "  FAIL  $Name" -ForegroundColor Red
        Write-Host "        $($_.Exception.Message)" -ForegroundColor DarkRed
        $script:Fail++
    }
}

function Get-FreePort {
    $listener = [System.Net.Sockets.TcpListener]::new([System.Net.IPAddress]::Loopback, 0)
    $listener.Start()
    $port = $listener.LocalEndpoint.Port
    $listener.Stop()
    return $port
}

function Wait-Server {
    param([int]$Port, $Proc)
    for ($i = 0; $i -lt 40; $i++) {
        Start-Sleep -Milliseconds 500
        if ($Proc.HasExited) { throw "Server berhenti terlalu cepat (exit $($Proc.ExitCode))" }
        $client = [System.Net.Sockets.TcpClient]::new()
        try {
            if ($client.ConnectAsync('127.0.0.1', $Port).Wait(800) -and $client.Connected) { return }
        } catch { } finally { $client.Dispose() }
    }
    throw "Server tidak siap di port $Port"
}

Write-Host ''
Write-Host '  Photo Backup - Tes Mandiri' -ForegroundColor Cyan
Write-Host '  --------------------------' -ForegroundColor Cyan
Write-Host ''

$temp = Join-Path $env:TEMP ('photo_backup_test_' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $temp | Out-Null
Copy-Item (Join-Path $Root '*') $temp -Recurse -Force

$Port = Get-FreePort
$Base = "http://localhost:$Port"
$outFile = Join-Path $temp 'server.out'
$errFile = Join-Path $temp 'server.err'
$argLine = '-NoProfile -ExecutionPolicy Bypass -File "{0}" -Port {1} -NoBrowser' -f (Join-Path $temp 'Start-PhotoBackup.ps1'), $Port
$proc = Start-Process powershell -ArgumentList $argLine -PassThru -WindowStyle Hidden -RedirectStandardOutput $outFile -RedirectStandardError $errFile

try {
    Wait-Server -Port $Port -Proc $proc

    Test-Item 'API info merespons' {
        $info = Invoke-RestMethod "$Base/api/info"
        if ([int]$info.port -ne $Port) { throw "port salah: $($info.port)" }
        if ($info.version -ne '1.0.0') { throw "versi salah: $($info.version)" }
    }

    Test-Item 'UI & aset statis tersedia' {
        $html = (Invoke-WebRequest "$Base/" -UseBasicParsing).Content
        if ($html -notmatch 'Photo Backup') { throw 'index.html tidak valid' }
        $css = (Invoke-WebRequest "$Base/css/style.css" -UseBasicParsing).Content
        if ($css -notmatch '--lime') { throw 'style.css tidak valid' }
        $js = (Invoke-WebRequest "$Base/js/app.js" -UseBasicParsing).Content
        if ($js -notmatch 'uploadOne') { throw 'app.js tidak valid' }
    }

    # file uji: isi berbeda per byte pertama
    $fileA = Join-Path $temp 'a.bin'
    $fileB = Join-Path $temp 'b.bin'
    $fileC = Join-Path $temp 'c.bin'
    [System.IO.File]::WriteAllBytes($fileA, [byte[]](1..200))
    [System.IO.File]::WriteAllBytes($fileB, [byte[]](1..150))
    [System.IO.File]::WriteAllBytes($fileC, [byte[]](1..250))

    Test-Item 'Unggah foto ke folder bulan dari tanggal' {
        $r = Invoke-RestMethod "$Base/api/photos?name=IMG_001.jpg&date=2025-11-20" -Method Put -InFile $fileA -ContentType 'application/octet-stream'
        if (-not $r.ok -or $r.duplicate) { throw 'unggah pertama gagal' }
        if ($r.saved -ne '2025-11/IMG_001.jpg') { throw "path salah: $($r.saved)" }
        if (-not (Test-Path -LiteralPath (Join-Path $temp 'photos\2025-11\IMG_001.jpg'))) { throw 'file tidak ada di disk' }
        $r2 = Invoke-RestMethod "$Base/api/photos?name=VID_002.mp4&date=2026-01-05" -Method Put -InFile $fileB -ContentType 'application/octet-stream'
        if ($r2.saved -ne '2026-01/VID_002.mp4') { throw "path salah: $($r2.saved)" }
    }

    Test-Item 'Duplikat (isi sama) dilewati' {
        $r = Invoke-RestMethod "$Base/api/photos?name=salinan.jpg&date=2025-11-21" -Method Put -InFile $fileA -ContentType 'application/octet-stream'
        if (-not $r.duplicate) { throw 'isi sama harus terdeteksi duplikat' }
        if ($r.saved -ne '2025-11/IMG_001.jpg') { throw "harus menunjuk file asli, dapat $($r.saved)" }
    }

    Test-Item 'Nama sama isi beda tidak menimpa' {
        $r = Invoke-RestMethod "$Base/api/photos?name=IMG_001.jpg&date=2025-11-22" -Method Put -InFile $fileC -ContentType 'application/octet-stream'
        if ($r.duplicate) { throw 'isi beda tidak boleh dianggap duplikat' }
        if ($r.saved -ne '2025-11/IMG_001 (1).jpg') { throw "nama unik salah: $($r.saved)" }
        $a = [System.IO.File]::ReadAllBytes((Join-Path $temp 'photos\2025-11\IMG_001.jpg'))
        if ($a.Length -ne 200) { throw 'file asli tertimpa' }
    }

    Test-Item 'Nama file tidak aman dibersihkan' {
        $fileD = Join-Path $temp 'd.bin'
        [System.IO.File]::WriteAllBytes($fileD, [byte[]](2..251))
        $r = Invoke-RestMethod ("$Base/api/photos?name=" + [uri]::EscapeDataString('../keluar.jpg') + "&date=2025-11-23") -Method Put -InFile $fileD -ContentType 'application/octet-stream'
        if ($r.saved -match '\.\.' -or $r.saved -notmatch '^2025-11/keluar') { throw "path tidak aman: $($r.saved)" }
        if (Test-Path -LiteralPath (Join-Path $temp 'keluar.jpg')) { throw 'file keluar dari folder photos' }
    }

    Test-Item 'Statistik per bulan' {
        $s = Invoke-RestMethod "$Base/api/stats"
        if ([int]$s.totalCount -ne 4) { throw "harusnya 4 file, dapat $($s.totalCount)" }
        if ([int64]$s.totalBytes -ne 850) { throw "harusnya 850 byte, dapat $($s.totalBytes)" }
        $m = $s.months | Where-Object { $_.month -eq '2025-11' }
        if (-not $m -or [int]$m.count -ne 3) { throw "bulan 2025-11 harusnya 3 file" }
        $m2 = $s.months | Where-Object { $_.month -eq '2026-01' }
        if (-not $m2 -or [int]$m2.count -ne 1) { throw "bulan 2026-01 harusnya 1 file" }
    }

    Test-Item '404 untuk path yang tidak ada' {
        try {
            Invoke-WebRequest "$Base/tidak-ada.xyz" -UseBasicParsing | Out-Null
            throw 'seharusnya 404'
        } catch {
            $resp = $_.Exception.Response
            if (-not ($resp -and [int]$resp.StatusCode -eq 404)) { throw }
        }
    }
} finally {
    if ($proc -and -not $proc.HasExited) { Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue }
    Remove-Item $temp -Recurse -Force -ErrorAction SilentlyContinue
    Write-Host ''
    Write-Host "  Hasil: $script:Pass lulus, $script:Fail gagal" -ForegroundColor $(if ($script:Fail -eq 0) { 'Green' } else { 'Red' })
    Write-Host ''
    if ($script:Fail -gt 0) { exit 1 }
}
