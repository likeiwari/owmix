param([int]$MapIndex = -1, [int]$MapStride = 1)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$openssl = 'C:\Program Files\Git\usr\bin\openssl.exe'
$heroes = Get-Content (Join-Path $root 'Shared/heroes.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$maps = Get-Content (Join-Path $root 'Shared/maps.json') -Raw -Encoding UTF8 | ConvertFrom-Json

function Fetch-Asset([string]$source, [string]$destination, [int]$rangeStart = -1, [int]$rangeEnd = -1) {
    $uri = [Uri]$source
    if ($uri.Host -eq 'overfast-api.tekrop.fr' -and $rangeStart -lt 0) {
        $request = "HEAD $($uri.PathAndQuery) HTTP/1.1`r`nHost: $($uri.Host)`r`nConnection: close`r`n`r`n"
        $ErrorActionPreference = 'Continue'
        $lines = @($request | & $openssl s_client -quiet -connect "$($uri.Host):443" -servername $uri.Host 2>$null)
        if ($lines[0] -notmatch '200 OK') { throw "Cannot inspect image: $source" }
        $lengthHeader = @($lines | Where-Object { $_ -match '^Content-Length: ' })[0]
        $total = [int]($lengthHeader -replace '^Content-Length: ', '')
        $output = New-Object IO.MemoryStream
        $partPath = "$destination.part"
        for ($offset = 0; $offset -lt $total; $offset += 16384) {
            $end = [Math]::Min($offset + 16383, $total - 1)
            [void](Fetch-Asset $source $partPath $offset $end)
            $part = [IO.File]::ReadAllBytes($partPath)
            if ($part.Length -ne ($end - $offset + 1)) { throw "Incomplete image range: $source at $offset" }
            $output.Write($part, 0, $part.Length)
        }
        Remove-Item -LiteralPath $partPath
        [IO.File]::WriteAllBytes($destination, $output.ToArray())
        return $total
    }
    $start = New-Object System.Diagnostics.ProcessStartInfo
    $start.FileName = $openssl
    $start.Arguments = "s_client -quiet -connect $($uri.Host):443 -servername $($uri.Host)"
    $start.UseShellExecute = $false
    $start.RedirectStandardInput = $true
    $start.RedirectStandardOutput = $true
    $start.RedirectStandardError = $true
    $process = [System.Diagnostics.Process]::Start($start)
    $stderr = $process.StandardError.ReadToEndAsync()
    $rangeHeader = if ($rangeStart -ge 0) { "Range: bytes=$rangeStart-$rangeEnd`r`n" } else { '' }
    $process.StandardInput.Write("GET $($uri.PathAndQuery) HTTP/1.1`r`nHost: $($uri.Host)`r`n$rangeHeader" + "Connection: close`r`n`r`n")
    $process.StandardInput.Close()
    $buffer = New-Object System.IO.MemoryStream
    $process.StandardOutput.BaseStream.CopyTo($buffer)
    $process.WaitForExit()
    [void]$stderr.Result
    $raw = $buffer.ToArray()
    $separator = -1
    for ($i = 0; $i -lt $raw.Length - 3; $i++) {
        if ($raw[$i] -eq 13 -and $raw[$i+1] -eq 10 -and $raw[$i+2] -eq 13 -and $raw[$i+3] -eq 10) {
            $separator = $i + 4
            break
        }
    }
    if ($separator -lt 0) { throw "Invalid HTTP response: $source" }
    $headers = [Text.Encoding]::ASCII.GetString($raw, 0, $separator)
    if ($headers -notmatch '^HTTP/1\.1 (200|206) ') { throw "Download failed: $source ($($headers.Split("`n")[0]))" }
    $body = New-Object System.IO.MemoryStream
    if ($headers -match 'Transfer-Encoding: chunked') {
        $position = $separator
        while ($position -lt $raw.Length) {
            $lineEnd = $position
            while ($lineEnd -lt $raw.Length - 1 -and -not ($raw[$lineEnd] -eq 13 -and $raw[$lineEnd+1] -eq 10)) { $lineEnd++ }
            $hex = [Text.Encoding]::ASCII.GetString($raw, $position, $lineEnd - $position).Split(';')[0]
            $size = [Convert]::ToInt32($hex, 16)
            if ($size -eq 0) { break }
            $position = $lineEnd + 2
            $body.Write($raw, $position, $size)
            $position += $size + 2
        }
    } else {
        $body.Write($raw, $separator, $raw.Length - $separator)
    }
    $bytes = $body.ToArray()
    if ($bytes.Length -lt 1000 -and $rangeStart -lt 0) { throw "Image is unexpectedly small: $source" }
    $directory = Split-Path $destination -Parent
    New-Item -ItemType Directory -Force -Path $directory | Out-Null
    [IO.File]::WriteAllBytes($destination, $bytes)
    return $bytes.Length
}

$downloaded = 0
$failed = @()
$items = if ($MapIndex -ge 0) {
    $allMaps = @($maps | Where-Object { $_.asset_source_url })
    for ($i = $MapIndex; $i -lt $allMaps.Count; $i += $MapStride) { $allMaps[$i] }
} else { @($heroes) + @($maps | Where-Object { $_.asset_source_url }) }
foreach ($item in $items) {
    if ($item.id -notmatch '^[a-z0-9-]+$') { throw "Invalid asset ID: $($item.id)" }
    $relative = if ($item.PSObject.Properties.Name -contains 'portrait_path') { $item.portrait_path } else { $item.preview_path }
    $destination = Join-Path (Join-Path $root 'WebApp/public') ($relative.TrimStart('/').Replace('/', '\'))
    if ((Test-Path $destination) -and (Get-Item $destination).Length -gt 1000) { continue }
    try {
        $size = Fetch-Asset $item.asset_source_url $destination
        $downloaded++
        Write-Output "$($item.id): $size bytes"
    } catch {
        $failed += "$($item.id): $($_.Exception.Message)"
        Write-Warning $failed[-1]
    }
}
Write-Output "Downloaded $downloaded assets; failures: $($failed.Count)"
if ($failed.Count -gt 0) { exit 1 }
