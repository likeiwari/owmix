$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$openssl = 'C:\Program Files\Git\usr\bin\openssl.exe'
$hostName = 'overfast-api.tekrop.fr'

function Get-ApiJson([string]$path) {
    $request = "GET $path HTTP/1.1`r`nHost: $hostName`r`nConnection: close`r`n`r`n"
    $ErrorActionPreference = 'Continue'
    $lines = @($request | & $openssl s_client -quiet -connect "$($hostName):443" -servername $hostName 2>$null)
    if ($lines[0] -notmatch '200 OK') { throw "Catalog request failed: $path ($($lines[0]))" }
    $blank = [Array]::IndexOf($lines, '')
    $body = ($lines[($blank + 1)..($lines.Length - 1)] | Where-Object { $_ -notmatch '^[0-9A-Fa-f]+$' -and $_ -ne '' }) -join ''
    return ($body | ConvertFrom-Json)
}

$englishHeroes = @(Get-ApiJson '/heroes')
$russianHeroes = @(Get-ApiJson '/heroes?locale=ru-ru')
$russianNames = @{}
foreach ($hero in $russianHeroes) { $russianNames[$hero.key] = $hero.name }
$season2026 = @{
    'domina' = '2026 Season 1'; 'emre' = '2026 Season 1'; 'mizuki' = '2026 Season 1'
    'anran' = '2026 Season 1'; 'jetpack-cat' = '2026 Season 1'; 'sierra' = '2026 Season 2'
    'shion' = '2026 Season 3'; 'dmon' = '2026 Season 4'; 'doctrine' = '2026 Season 5'
    'hudson' = '2026 Season 6'
}
$releaseYears = @{
    'ana'=2016;'sombra'=2016;'orisa'=2017;'doomfist'=2017;'moira'=2017
    'brigitte'=2018;'wrecking-ball'=2018;'ashe'=2018;'baptiste'=2019;'sigma'=2019
    'echo'=2020;'sojourn'=2022;'junker-queen'=2022;'kiriko'=2022;'ramattra'=2022
    'lifeweaver'=2023;'illari'=2023;'mauga'=2023;'venture'=2024;'juno'=2024
    'hazard'=2024;'freja'=2025;'wuyang'=2025;'vendetta'=2025
}
$heroes = @($englishHeroes | ForEach-Object {
    $year = if ($releaseYears.ContainsKey($_.key)) { $releaseYears[$_.key] } else { 2016 }
    [ordered]@{
        id = $_.key
        name_en = $_.name
        name_ru = $russianNames[$_.key]
        role = (Get-Culture).TextInfo.ToTitleCase($_.role)
        subrole = $_.subrole
        release = if ($season2026.ContainsKey($_.key)) { $season2026[$_.key] } else { [string]$year }
        portrait_path = "/assets/heroes/$($_.key).png"
        icon_path = "/assets/heroes/icons/$($_.key).png"
        asset_source_url = $_.portrait
        enabled = $true
        competitive_eligible = $true
        source_url = "https://overwatch.blizzard.com/en-us/heroes/$($_.key)/"
    }
})
if ($heroes.Count -ne 55) { throw "Expected 55 heroes, found $($heroes.Count)" }

$englishMaps = @(Get-ApiJson '/maps')
$mapRu = @{
    'aatlis'='Аатлис';'antarctic-peninsula'='Антарктический полуостров';'anubis'='Храм Анубиса'
    'ayutthaya'='Аюттайя';'black-forest'='Черный лес';'blizzard-world'='Близзард Ворлд'
    'busan'='Пусан';'castillo'='Кастильо';'chateau-guillard'='Шато-Гийяр';'circuit-royal'='Сёркит-Рояль'
    'colosseo'='Колизей';'dorado'='Дорадо';'ecopoint-antarctica'='Экостанция: Антарктика'
    'eichenwalde'='Айхенвальд';'esperanca'='Эсперанса';'grimsvotn'='Гримсвётн'
    'hanamura'='Ханамура';'hanaoka'='Ханаока';'havana'='Гавана';'hollywood'='Голливуд'
    'horizon'='Горизонт';'ilios'='Илиос';'junkertown'='Джанкертаун';'kanezaka'='Канедзака'
    'kings-row'='Кингс Роу';'lijiang-tower'='Башня Лицзян';'midtown'='Мидтаун'
    'nepal'='Непал';'neon-junction'='Неон-Джанкшен';'new-junk-city'='Новая Джанкертаун'
    'new-queen-street'='Нью-Квин-стрит';'numbani'='Нумбани';'oasis'='Оазис'
    'paraiso'='Параисо';'paris'='Париж';'petra'='Петра';'rialto'='Риальто'
    'route-66'='Рут 66';'runasapi'='Рунасапи';'samoa'='Самоа';'shambali-monastery'='Шамбали'
    'suravasa'='Суравеса';'volskaya'='КБ Вольской';'watchpoint-gibraltar'='Наблюдательный пункт: Гибралтар'
}
$standardModes = @('control','escort','hybrid','push','flashpoint')
$stadiumIds = @('arena-victoriae','gogadoro','place-lacroix','redwood-dam','powder-keg-mine','thames-district','wuxing-university','hanaoka','throne-of-anubis')
$maps = @($englishMaps | ForEach-Object {
    $mode = [string]$_.gamemodes[0]
    $standard = ('standard' -in $_.uses) -and ($mode -in $standardModes)
    [ordered]@{
        id = $_.key
        name_en = $_.name
        name_ru = if ($mapRu.ContainsKey($_.key)) { $mapRu[$_.key] } else { $_.name }
        mode = $mode
        category = if ($_.key -in $stadiumIds) { 'stadium' } elseif ($mode -in @('deathmatch','elimination','capture-the-flag')) { 'arena' } elseif ($mode -eq 'assault') { 'legacy' } else { 'standard' }
        canonical_id = $null
        voting_mode_group = if ($mode -in @('escort','hybrid')) { 'payload' } else { $mode }
        game_modes = @($_.gamemodes)
        preview_path = "/assets/maps/$($_.key).jpg"
        asset_source_url = $_.screenshot
        competitive_eligible = $standard
        six_vs_six_eligible = $standard
        enabled = $standard
        legacy = ($mode -eq 'assault')
        seasonal_variant = $false
        new_map = ($_.key -in @('neon-junction','grimsvotn'))
        reworked_map = ($_.key -in @('blizzard-world','antarctic-peninsula','busan','eichenwalde','paraiso'))
        source_url = 'https://overwatch.blizzard.com/en-us/news/patch-notes/'
    }
})
$maps += [ordered]@{
    id='serenza';name_en='Serenza';name_ru='Серенца';mode='push';category='stadium';canonical_id=$null
    voting_mode_group='push';game_modes=@('push','stadium');preview_path=$null;asset_source_url=$null
    competitive_eligible=$false;six_vs_six_eligible=$false;enabled=$false;legacy=$false;seasonal_variant=$false
    new_map=$true;reworked_map=$false;source_url='https://overwatch.blizzard.com/en-us/news/patch-notes/live/2026/2/'
}
$variants = @(
    @('winter-kings-row',"King's Row (Winter)",'Кингс Роу (зима)','kings-row'),
    @('winter-blizzard-world','Blizzard World (Winter)','Близзард Ворлд (зима)','blizzard-world'),
    @('winter-lijiang-tower','Lijiang Tower (Winter)','Башня Лицзян (зима)','lijiang-tower'),
    @('halloween-hollywood','Hollywood (Halloween)','Голливуд (Хэллоуин)','hollywood'),
    @('halloween-chateau-guillard','Château Guillard (Halloween)','Шато-Гийяр (Хэллоуин)','chateau-guillard')
)
foreach ($entry in $variants) {
    $parent = @($maps | Where-Object { $_.id -eq $entry[3] })[0]
    $maps += [ordered]@{
        id=$entry[0];name_en=$entry[1];name_ru=$entry[2];mode=$parent.mode
        category='seasonal'
        voting_mode_group=$parent.voting_mode_group;game_modes=@($parent.mode)
        preview_path=$null;asset_source_url=$null;competitive_eligible=$false
        six_vs_six_eligible=$false;enabled=$false;legacy=$false;seasonal_variant=$true
        canonical_id=$entry[3];new_map=$false;reworked_map=$false
        source_url='https://overwatch.blizzard.com/en-us/news/patch-notes/'
    }
}
$shared = Join-Path $root 'Shared'
$heroes | ConvertTo-Json -Depth 8 | Set-Content -Encoding utf8 (Join-Path $shared 'heroes.json')
$maps | ConvertTo-Json -Depth 8 | Set-Content -Encoding utf8 (Join-Path $shared 'maps.json')
Write-Output "Heroes: $($heroes.Count); Maps: $($maps.Count); competitive maps: $(($maps | Where-Object competitive_eligible).Count)"
