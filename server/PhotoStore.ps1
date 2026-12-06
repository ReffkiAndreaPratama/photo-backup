# Penyimpanan foto: dedupe hash + folder per bulan

$script:PhotoRoot = $null
$script:PhotoHashes = $null

function Initialize-PhotoStore {
    param([string]$Root)
    $script:PhotoRoot = [System.IO.Path]::GetFullPath($Root).TrimEnd('\')
    if (-not (Test-Path -LiteralPath $script:PhotoRoot)) { New-Item -ItemType Directory -Path $script:PhotoRoot -Force | Out-Null }

    # indeks hash -> path (dimuat dari file tersembunyi .hashes.json)
    $hashPath = Join-Path $Root '.hashes.json'
    $script:PhotoHashes = @{}
    if (Test-Path -LiteralPath $hashPath) {
        try {
            $saved = Get-Content -LiteralPath $hashPath -Raw -Encoding UTF8 | ConvertFrom-Json
            foreach ($p in $saved.PSObject.Properties) { $script:PhotoHashes[$p.Name] = [string]$p.Value }
        } catch { $script:PhotoHashes = @{} }
    }
}

function Save-PhotoHashes {
    $hashPath = Join-Path $script:PhotoRoot '.hashes.json'
    $json = $script:PhotoHashes | ConvertTo-Json
    [System.IO.File]::WriteAllText($hashPath, $json, (New-Object System.Text.UTF8Encoding($false)))
}

function Get-SafePhotoName {
    param([string]$Name)
    $n = [System.IO.Path]::GetFileName([string]$Name)
    $n = $n -replace '[<>:"/\\|?*\x00-\x1F]', '_'
    $n = $n.Trim().TrimEnd('.')
    if (-not $n) { $n = 'foto.jpg' }
    return $n
}

function Save-PhotoFile {
    param($Request, [string]$Name, [string]$DateHint)
    $safe = Get-SafePhotoName -Name $Name

    # tentukan folder bulan dari tanggal (fallback: sekarang)
    $date = $null
    if ($DateHint -match '^(\d{4})-(\d{2})-(\d{2})') {
        try { $date = [datetime]::ParseExact("$($Matches[1])-$($Matches[2])-$($Matches[3])", 'yyyy-MM-dd', $null) } catch { }
    }
    if ($null -eq $date) { $date = Get-Date }
    $monthDir = Join-Path $script:PhotoRoot $date.ToString('yyyy-MM')
    if (-not (Test-Path -LiteralPath $monthDir)) { New-Item -ItemType Directory -Path $monthDir -Force | Out-Null }

    # simpan sementara dulu untuk menghitung hash
    $tmp = Join-Path $monthDir ('.incoming_' + [guid]::NewGuid().ToString('N'))
    Read-BodyToFile -Request $Request -Path $tmp
    try {
        $hash = (Get-FileHash -LiteralPath $tmp -Algorithm SHA256).Hash
        if ($script:PhotoHashes.ContainsKey($hash)) {
            return @{ ok = $true; duplicate = $true; saved = $script:PhotoHashes[$hash]; size = (Get-Item -LiteralPath $tmp).Length }
        }

        $target = Join-Path $monthDir $safe
        if (Test-Path -LiteralPath $target) {
            $base = [System.IO.Path]::GetFileNameWithoutExtension($safe)
            $ext = [System.IO.Path]::GetExtension($safe)
            for ($i = 1; $i -lt 1000; $i++) {
                $candidate = Join-Path $monthDir ("$base ($i)$ext")
                if (-not (Test-Path -LiteralPath $candidate)) { $target = $candidate; break }
            }
        }
        Move-Item -LiteralPath $tmp -Destination $target -Force
        $relative = ([System.IO.Path]::GetFullPath($target)).Substring($script:PhotoRoot.Length + 1).Replace('\', '/')
        $script:PhotoHashes[$hash] = $relative
        Save-PhotoHashes
        return @{ ok = $true; duplicate = $false; saved = $relative; size = (Get-Item -LiteralPath $target).Length }
    } finally {
        if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue }
    }
}

function Get-PhotoStats {
    $months = @{}
    $totalCount = 0
    $totalBytes = [int64]0
    if (Test-Path -LiteralPath $script:PhotoRoot) {
        foreach ($file in (Get-ChildItem -LiteralPath $script:PhotoRoot -File -Recurse -ErrorAction SilentlyContinue)) {
            if ($file.Name.StartsWith('.')) { continue }
            $rel = $file.FullName.Substring($script:PhotoRoot.Length + 1)
            $parts = $rel.Split([System.IO.Path]::DirectorySeparatorChar)
            $month = if ($parts.Length -gt 1) { $parts[0] } else { 'lainnya' }
            if (-not $months.ContainsKey($month)) { $months[$month] = @{ count = 0; bytes = [int64]0 } }
            $months[$month].count++
            $months[$month].bytes += $file.Length
            $totalCount++
            $totalBytes += $file.Length
        }
    }
    return @{
        root       = $script:PhotoRoot
        totalCount = $totalCount
        totalBytes = $totalBytes
        months     = @($months.Keys | Sort-Object -Descending | ForEach-Object {
            @{ month = $_; count = $months[$_].count; bytes = $months[$_].bytes }
        })
    }
}
