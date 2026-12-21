$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$root = Split-Path $PSScriptRoot -Parent
$sourceDir = Join-Path $root 'WebApp/public/assets/heroes'
$targetDir = Join-Path $sourceDir 'icons'
[IO.Directory]::CreateDirectory($targetDir) | Out-Null
foreach ($file in Get-ChildItem $sourceDir -Filter '*.png' -File) {
    $targetPath = Join-Path $targetDir $file.Name
    $source = [System.Drawing.Image]::FromFile($file.FullName)
    try {
        $target = [System.Drawing.Bitmap]::new(96,96)
        try {
            $graphics = [System.Drawing.Graphics]::FromImage($target)
            try {
                $graphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
                $graphics.DrawImage($source,0,0,96,96)
            } finally { $graphics.Dispose() }
            $target.Save($targetPath,[System.Drawing.Imaging.ImageFormat]::Png)
        } finally { $target.Dispose() }
    } finally { $source.Dispose() }
}
Write-Output "Built $((Get-ChildItem $targetDir -Filter '*.png').Count) hero icons"
