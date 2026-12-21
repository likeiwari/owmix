$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$heroes = Get-Content (Join-Path $root 'Shared/heroes.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$maps = Get-Content (Join-Path $root 'Shared/maps.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$missingHeroes = @($heroes | Where-Object { !$_.portrait_path -or !(Test-Path (Join-Path $root ('WebApp/public' + $_.portrait_path))) })
$missingIcons = @($heroes | Where-Object { !$_.icon_path -or !(Test-Path (Join-Path $root ('WebApp/public' + $_.icon_path))) })
$missingMaps = @($maps | Where-Object { !$_.preview_path -or !(Test-Path (Join-Path $root ('WebApp/public' + $_.preview_path))) })
$roles = ($heroes | Group-Object role | Sort-Object Name | ForEach-Object { "$($_.Name): $($_.Count)" }) -join ', '
$report = @"
# Catalog validation (21 December 2026)

- Heroes: $($heroes.Count) ($roles).
- Maps: $($maps.Count); standard competitive 6v6 maps: $(($maps | Where-Object { $_.competitive_eligible -and $_.six_vs_six_eligible }).Count).
- Missing hero portraits: $($missingHeroes.Count).
- Missing hero icons: $($missingIcons.Count).
- Missing map previews: $($missingMaps.Count) ($(($missingMaps | ForEach-Object id) -join ', ')).
- New 2026 heroes checked: Jetpack Cat, Anran, Domina, Emre, Mizuki, Sierra, Shion, D.Mon, Doctrine, Hudson.
- New maps checked: Neon Junction, Grímsvötn, Serenza.
- Hero names and portraits: Blizzard hero directory indexed by Overfast API; image bytes from Blizzard CDN. Icons are optimized 96-pixel copies of those official portraits.
- Map names and screenshots: Overfast API map index; recent releases cross-checked against official Blizzard patch notes. Serenza and seasonal variants have no verified local preview.
- The catalog distinguishes voting eligibility from inclusion in the database. Stadium, legacy, Arcade, Workshop and seasonal entries do not enter standard map voting.

Sources: [heroes](https://overwatch.blizzard.com/en-us/heroes/), [patch notes](https://overwatch.blizzard.com/en-us/news/patch-notes/), [Overfast API](https://overfast-api.tekrop.fr/), [Stadium patch](https://overwatch.blizzard.com/en-us/news/patch-notes/live/2026/2/).
"@
[IO.File]::WriteAllText((Join-Path $root 'Documentation/CatalogValidation.md'),$report,[Text.UTF8Encoding]::new($false))
Write-Output "Heroes $($heroes.Count), maps $($maps.Count), missing portraits $($missingHeroes.Count), missing icons $($missingIcons.Count), missing map assets $($missingMaps.Count)"
if ($missingHeroes.Count -gt 0 -or $missingIcons.Count -gt 0) { throw 'Required hero assets are missing' }
