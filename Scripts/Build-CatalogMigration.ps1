$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot -Parent
$heroes = (Get-Content (Join-Path $root 'Shared/heroes.json') -Raw -Encoding UTF8).Replace("'", "''")
$maps = (Get-Content (Join-Path $root 'Shared/maps.json') -Raw -Encoding UTF8).Replace("'", "''")
$sql = @'
-- Additive catalog upgrade. Existing enabled switches and usage counters are preserved.
alter table public.hero_catalog add column if not exists subrole text;
alter table public.hero_catalog add column if not exists release_label text;
alter table public.hero_catalog add column if not exists icon_url text;
alter table public.hero_catalog add column if not exists asset_source_url text;
alter table public.hero_catalog add column if not exists competitive_eligible boolean not null default true;
alter table public.map_catalog add column if not exists voting_mode_group text;
alter table public.map_catalog add column if not exists category text;
alter table public.map_catalog add column if not exists canonical_id text;
alter table public.map_catalog add column if not exists asset_source_url text;
alter table public.map_catalog add column if not exists competitive_eligible boolean not null default false;
alter table public.map_catalog add column if not exists six_vs_six_eligible boolean not null default false;
alter table public.map_catalog add column if not exists legacy boolean not null default false;
alter table public.map_catalog add column if not exists seasonal_variant boolean not null default false;
alter table public.map_catalog add column if not exists new_map boolean not null default false;
alter table public.map_catalog add column if not exists reworked_map boolean not null default false;
'@
$sql += "`nwith source as (select * from jsonb_to_recordset('" + $heroes + "'::jsonb) as x(id text,name_en text,name_ru text,role text,subrole text,release text,portrait_path text,icon_path text,asset_source_url text,enabled boolean,competitive_eligible boolean)) insert into public.hero_catalog(id,name_en,name_ru,role,image_url,subrole,release_label,icon_url,asset_source_url,competitive_eligible) select id,name_en,name_ru,role,portrait_path,subrole,release,icon_path,asset_source_url,competitive_eligible from source on conflict(id) do update set name_en=excluded.name_en,name_ru=excluded.name_ru,role=excluded.role,image_url=excluded.image_url,subrole=excluded.subrole,release_label=excluded.release_label,icon_url=excluded.icon_url,asset_source_url=excluded.asset_source_url,competitive_eligible=excluded.competitive_eligible;`n"
$sql += "with source as (select * from jsonb_to_recordset('" + $maps + "'::jsonb) as x(id text,name_en text,name_ru text,mode text,category text,canonical_id text,voting_mode_group text,preview_path text,asset_source_url text,competitive_eligible boolean,six_vs_six_eligible boolean,enabled boolean,legacy boolean,seasonal_variant boolean,new_map boolean,reworked_map boolean)) insert into public.map_catalog(id,name_en,name_ru,mode,category,canonical_id,image_url,voting_mode_group,asset_source_url,competitive_eligible,six_vs_six_eligible,legacy,seasonal_variant,new_map,reworked_map) select id,name_en,name_ru,mode,category,canonical_id,preview_path,voting_mode_group,asset_source_url,competitive_eligible,six_vs_six_eligible,legacy,seasonal_variant,new_map,reworked_map from source on conflict(id) do update set name_en=excluded.name_en,name_ru=excluded.name_ru,mode=excluded.mode,category=excluded.category,canonical_id=excluded.canonical_id,image_url=excluded.image_url,voting_mode_group=excluded.voting_mode_group,asset_source_url=excluded.asset_source_url,competitive_eligible=excluded.competitive_eligible,six_vs_six_eligible=excluded.six_vs_six_eligible,legacy=excluded.legacy,seasonal_variant=excluded.seasonal_variant,new_map=excluded.new_map,reworked_map=excluded.reworked_map;`n"
[IO.File]::WriteAllText((Join-Path $root 'Database/migrations/008_catalog.sql'),$sql,[Text.UTF8Encoding]::new($false))
