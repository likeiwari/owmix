-- OW Mix Manager competitive upgrade. Apply once after existing setup/upgrade_after_setup.
begin;
-- Database/migrations/008_catalog.sql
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
with source as (select * from jsonb_to_recordset('[
    {
        "id":  "ana",
        "name_en":  "Ana",
        "name_ru":  "Ана",
        "role":  "Support",
        "subrole":  "tactician",
        "release":  "2016",
        "portrait_path":  "/assets/heroes/ana.png",
        "icon_path":  "/assets/heroes/icons/ana.png",
        "asset_source_url":  "https://d15f34w2p8l1cc.cloudfront.net/overwatch/985b06beae46b7ba3ca87d1512d0fc62ca7f206ceca58ef16fc44d43a1cc84ed.png",
        "enabled":  true,
        "competitive_eligible":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/heroes/ana/"
    },
    {
        "id":  "anran",
        "name_en":  "Anran",
        "name_ru":  "Ань Жань",
        "role":  "Damage",
        "subrole":  "flanker",
        "release":  "2026 Season 1",
        "portrait_path":  "/assets/heroes/anran.png",
        "icon_path":  "/assets/heroes/icons/anran.png",
        "asset_source_url":  "https://d15f34w2p8l1cc.cloudfront.net/overwatch/2c38b41d79a1ce9a08b9ad8eb7edf3ff819bd448af16a5815be8c7fdb7203aa0.png",
        "enabled":  true,
        "competitive_eligible":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/heroes/anran/"
    },
    {
        "id":  "ashe",
        "name_en":  "Ashe",
        "name_ru":  "Эш",
        "role":  "Damage",
        "subrole":  "sharpshooter",
        "release":  "2018",
        "portrait_path":  "/assets/heroes/ashe.png",
        "icon_path":  "/assets/heroes/icons/ashe.png",
        "asset_source_url":  "https://d15f34w2p8l1cc.cloudfront.net/overwatch/4076bbaa2eb52a0bfe612434071e56e7702d5454473dbbea2f9e392a9d997a94.png",
        "enabled":  true,
        "competitive_eligible":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/heroes/ashe/"
    },
    {
        "id":  "baptiste",
        "name_en":  "Baptiste",
        "name_ru":  "Батист",
        "role":  "Support",
        "subrole":  "tactician",
        "release":  "2019",
        "portrait_path":  "/assets/heroes/baptiste.png",
        "icon_path":  "/assets/heroes/icons/baptiste.png",
        "asset_source_url":  "https://d15f34w2p8l1cc.cloudfront.net/overwatch/d4e6f1ca45d9f88fa89260787397f141a6f007b14e5b26698883b6a17bab9680.png",
        "enabled":  true,
        "competitive_eligible":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/heroes/baptiste/"
    },
    {
        "id":  "bastion",
        "name_en":  "Bastion",
        "name_ru":  "Бастион",
        "role":  "Damage",
        "subrole":  "specialist",
        "release":  "2016",
        "portrait_path":  "/assets/heroes/bastion.png",
        "icon_path":  "/assets/heroes/icons/bastion.png",
        "asset_source_url":  "https://d15f34w2p8l1cc.cloudfront.net/overwatch/4ede795c2a681aaccfa72d0c901cba0cb8a2c292fd6a97b2ba9faed161c2d184.png",
        "enabled":  true,
        "competitive_eligible":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/heroes/bastion/"
    },
    {
        "id":  "brigitte",
        "name_en":  "Brigitte",
        "name_ru":  "Бригитта",
        "role":  "Support",
        "subrole":  "survivor",
        "release":  "2018",
        "portrait_path":  "/assets/heroes/brigitte.png",
        "icon_path":  "/assets/heroes/icons/brigitte.png",
        "asset_source_url":  "https://d15f34w2p8l1cc.cloudfront.net/overwatch/795fba91376d87d441a7f359ae12a3175dfa95825ccc4414cc6b95b129fc4cb0.png",
        "enabled":  true,
        "competitive_eligible":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/heroes/brigitte/"
    },
    {
        "id":  "cassidy",
        "name_en":  "Cassidy",
        "name_ru":  "Кэссиди",
        "role":  "Damage",
        "subrole":  "sharpshooter",
        "release":  "2016",
        "portrait_path":  "/assets/heroes/cassidy.png",
        "icon_path":  "/assets/heroes/icons/cassidy.png",
        "asset_source_url":  "https://d15f34w2p8l1cc.cloudfront.net/overwatch/9240cd64cc8ef58df9acbf55204ab1b5d8578f743fda5931f0dbccbd75ab841b.png",
        "enabled":  true,
        "competitive_eligible":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/heroes/cassidy/"
    },
    {
        "id":  "dmon",
        "name_en":  "D.Mon",
        "name_ru":  "D.Mon",
        "role":  "Tank",
        "subrole":  "stalwart",
        "release":  "2026 Season 4",
        "portrait_path":  "/assets/heroes/dmon.png",
        "icon_path":  "/assets/heroes/icons/dmon.png",
        "asset_source_url":  "https://d15f34w2p8l1cc.cloudfront.net/overwatch/a46c60b8562fdbd0b8308396d0808f7606fba208bc67cccf3f82fe56d2c73b9d.png",
        "enabled":  true,
        "competitive_eligible":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/heroes/dmon/"
    },
    {
        "id":  "doctrine",
        "name_en":  "Doctrine",
        "name_ru":  "Догмат",
        "role":  "Support",
        "subrole":  "survivor",
        "release":  "2026 Season 5",
        "portrait_path":  "/assets/heroes/doctrine.png",
        "icon_path":  "/assets/heroes/icons/doctrine.png",
        "asset_source_url":  "https://d15f34w2p8l1cc.cloudfront.net/overwatch/2492a15c575c12314907d0d77501ec337b4d56796bc7f03e5dfb50d415612bae.png",
        "enabled":  true,
        "competitive_eligible":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/heroes/doctrine/"
    },
    {
        "id":  "domina",
        "name_en":  "Domina",
        "name_ru":  "Домина",
        "role":  "Tank",
        "subrole":  "stalwart",
        "release":  "2026 Season 1",
        "portrait_path":  "/assets/heroes/domina.png",
        "icon_path":  "/assets/heroes/icons/domina.png",
        "asset_source_url":  "https://d15f34w2p8l1cc.cloudfront.net/overwatch/1161c112292c56c052c0ae711792fcde06e3251b98bc9709e582dd7585b5dcd6.png",
        "enabled":  true,
        "competitive_eligible":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/heroes/domina/"
    },
    {
        "id":  "doomfist",
        "name_en":  "Doomfist",
        "name_ru":  "Кулак Смерти",
        "role":  "Tank",
        "subrole":  "initiator",
        "release":  "2017",
        "portrait_path":  "/assets/heroes/doomfist.png",
        "icon_path":  "/assets/heroes/icons/doomfist.png",
        "asset_source_url":  "https://d15f34w2p8l1cc.cloudfront.net/overwatch/ff5c54f43ad253c7faeda9c4ed31d42582ea6b19205d197866f3dd0c0aa14c16.png",
        "enabled":  true,
        "competitive_eligible":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/heroes/doomfist/"
    },
    {
        "id":  "dva",
        "name_en":  "D.Va",
        "name_ru":  "D.Va",
        "role":  "Tank",
        "subrole":  "initiator",
        "release":  "2016",
        "portrait_path":  "/assets/heroes/dva.png",
        "icon_path":  "/assets/heroes/icons/dva.png",
        "asset_source_url":  "https://d15f34w2p8l1cc.cloudfront.net/overwatch/df5a5532862d9292634fb3dc0e51a4705aa601de65e5e815513ccc663d84de56.png",
        "enabled":  true,
        "competitive_eligible":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/heroes/dva/"
    },
    {
        "id":  "echo",
        "name_en":  "Echo",
        "name_ru":  "Эхо",
        "role":  "Damage",
        "subrole":  "recon",
        "release":  "2020",
        "portrait_path":  "/assets/heroes/echo.png",
        "icon_path":  "/assets/heroes/icons/echo.png",
        "asset_source_url":  "https://d15f34w2p8l1cc.cloudfront.net/overwatch/d4f2d5b0c2b7e82d61353186c5f23152ccba9d3569b50839aa580dca3e9114ba.png",
        "enabled":  true,
        "competitive_eligible":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/heroes/echo/"
    },
    {
        "id":  "emre",
        "name_en":  "Emre",
        "name_ru":  "Эмре",
        "role":  "Damage",
        "subrole":  "specialist",
        "release":  "2026 Season 1",
        "portrait_path":  "/assets/heroes/emre.png",
        "icon_path":  "/assets/heroes/icons/emre.png",
        "asset_source_url":  "https://d15f34w2p8l1cc.cloudfront.net/overwatch/c51e2f698138861c0e3b6cfab3c3ca9d67fd709be175e7c397aa6f2649712a30.png",
        "enabled":  true,
        "competitive_eligible":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/heroes/emre/"
    },
    {
        "id":  "freja",
        "name_en":  "Freja",
        "name_ru":  "Фрейя",
        "role":  "Damage",
        "subrole":  "recon",
        "release":  "2025",
        "portrait_path":  "/assets/heroes/freja.png",
        "icon_path":  "/assets/heroes/icons/freja.png",
        "asset_source_url":  "https://d15f34w2p8l1cc.cloudfront.net/overwatch/811963897c352d9f178bec882d94bd0281074feee7c429c5145b6b8ea8ebe862.png",
        "enabled":  true,
        "competitive_eligible":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/heroes/freja/"
    },
    {
        "id":  "genji",
        "name_en":  "Genji",
        "name_ru":  "Гэндзи",
        "role":  "Damage",
        "subrole":  "flanker",
        "release":  "2016",
        "portrait_path":  "/assets/heroes/genji.png",
        "icon_path":  "/assets/heroes/icons/genji.png",
        "asset_source_url":  "https://d15f34w2p8l1cc.cloudfront.net/overwatch/156b12c20b1aea872c1eeb5bb37a7de1047b2ab30ecefd0663a8925badde1ea8.png",
        "enabled":  true,
        "competitive_eligible":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/heroes/genji/"
    },
    {
        "id":  "hanzo",
        "name_en":  "Hanzo",
        "name_ru":  "Хандзо",
        "role":  "Damage",
        "subrole":  "sharpshooter",
        "release":  "2016",
        "portrait_path":  "/assets/heroes/hanzo.png",
        "icon_path":  "/assets/heroes/icons/hanzo.png",
        "asset_source_url":  "https://d15f34w2p8l1cc.cloudfront.net/overwatch/78b61c3e806fb26b02b8980fba62189155074fc15bd865b0883268e546030be5.png",
        "enabled":  true,
        "competitive_eligible":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/heroes/hanzo/"
    },
    {
        "id":  "hazard",
        "name_en":  "Hazard",
        "name_ru":  "Азарт",
        "role":  "Tank",
        "subrole":  "initiator",
        "release":  "2024",
        "portrait_path":  "/assets/heroes/hazard.png",
        "icon_path":  "/assets/heroes/icons/hazard.png",
        "asset_source_url":  "https://d15f34w2p8l1cc.cloudfront.net/overwatch/ca48b96dbae6ea7f58ce8a5e73513c8c62b1685bdbf258020fb78bb21a008b5f.png",
        "enabled":  true,
        "competitive_eligible":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/heroes/hazard/"
    },
    {
        "id":  "hudson",
        "name_en":  "Hudson",
        "name_ru":  "Хадсон",
        "role":  "Damage",
        "subrole":  "specialist",
        "release":  "2026 Season 6",
        "portrait_path":  "/assets/heroes/hudson.png",
        "icon_path":  "/assets/heroes/icons/hudson.png",
        "asset_source_url":  "https://d15f34w2p8l1cc.cloudfront.net/overwatch/d264b22e6ddd205ff85afb6711ad1c1eeaeb812a9f2b0b9a0a54d3df0db9c10e.png",
        "enabled":  true,
        "competitive_eligible":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/heroes/hudson/"
    },
    {
        "id":  "illari",
        "name_en":  "Illari",
        "name_ru":  "Иллари",
        "role":  "Support",
        "subrole":  "survivor",
        "release":  "2023",
        "portrait_path":  "/assets/heroes/illari.png",
        "icon_path":  "/assets/heroes/icons/illari.png",
        "asset_source_url":  "https://d15f34w2p8l1cc.cloudfront.net/overwatch/ce42d1455e03e79f321345fea84b27a8918b5db8bd7ab9b2ca9e569606ede9e4.png",
        "enabled":  true,
        "competitive_eligible":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/heroes/illari/"
    },
    {
        "id":  "jetpack-cat",
        "name_en":  "Jetpack Cat",
        "name_ru":  "Реактивная Киса",
        "role":  "Support",
        "subrole":  "tactician",
        "release":  "2026 Season 1",
        "portrait_path":  "/assets/heroes/jetpack-cat.png",
        "icon_path":  "/assets/heroes/icons/jetpack-cat.png",
        "asset_source_url":  "https://d15f34w2p8l1cc.cloudfront.net/overwatch/03a184cd0de27091e0099ac22635ad9615a8f6997881a5c25cc5f2444764f729.png",
        "enabled":  true,
        "competitive_eligible":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/heroes/jetpack-cat/"
    },
    {
        "id":  "junker-queen",
        "name_en":  "Junker Queen",
        "name_ru":  "Королева Стервятников",
        "role":  "Tank",
        "subrole":  "stalwart",
        "release":  "2022",
        "portrait_path":  "/assets/heroes/junker-queen.png",
        "icon_path":  "/assets/heroes/icons/junker-queen.png",
        "asset_source_url":  "https://d15f34w2p8l1cc.cloudfront.net/overwatch/06eeecb359f311f43a8f5121d4f9f3a93c565d70b30e94ef543c05596c9a39dc.png",
        "enabled":  true,
        "competitive_eligible":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/heroes/junker-queen/"
    },
    {
        "id":  "junkrat",
        "name_en":  "Junkrat",
        "name_ru":  "Крысавчик",
        "role":  "Damage",
        "subrole":  "specialist",
        "release":  "2016",
        "portrait_path":  "/assets/heroes/junkrat.png",
        "icon_path":  "/assets/heroes/icons/junkrat.png",
        "asset_source_url":  "https://d15f34w2p8l1cc.cloudfront.net/overwatch/7660b9fc6f25f30858fdd8797fe0d52b2306f1e78fef99843f58a274e69af046.png",
        "enabled":  true,
        "competitive_eligible":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/heroes/junkrat/"
    },
    {
        "id":  "juno",
        "name_en":  "Juno",
        "name_ru":  "Юнона",
        "role":  "Support",
        "subrole":  "survivor",
        "release":  "2024",
        "portrait_path":  "/assets/heroes/juno.png",
        "icon_path":  "/assets/heroes/icons/juno.png",
        "asset_source_url":  "https://d15f34w2p8l1cc.cloudfront.net/overwatch/c0167d251e57b0aa2b1e16c37d87f0e7c77263db9dd0503d77b5f2589bf3e4a0.png",
        "enabled":  true,
        "competitive_eligible":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/heroes/juno/"
    },
    {
        "id":  "kiriko",
        "name_en":  "Kiriko",
        "name_ru":  "Кирико",
        "role":  "Support",
        "subrole":  "medic",
        "release":  "2022",
        "portrait_path":  "/assets/heroes/kiriko.png",
        "icon_path":  "/assets/heroes/icons/kiriko.png",
        "asset_source_url":  "https://d15f34w2p8l1cc.cloudfront.net/overwatch/408603fe037e8576078eaac5eab2fb251489ced4003b11f5f522776d43d0b83d.png",
        "enabled":  true,
        "competitive_eligible":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/heroes/kiriko/"
    },
    {
        "id":  "lifeweaver",
        "name_en":  "Lifeweaver",
        "name_ru":  "Ткач Жизни",
        "role":  "Support",
        "subrole":  "medic",
        "release":  "2023",
        "portrait_path":  "/assets/heroes/lifeweaver.png",
        "icon_path":  "/assets/heroes/icons/lifeweaver.png",
        "asset_source_url":  "https://d15f34w2p8l1cc.cloudfront.net/overwatch/3376515cebed0904012e67e956f6d1b9c12e03da642845eeaf787b7e4c7b339d.png",
        "enabled":  true,
        "competitive_eligible":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/heroes/lifeweaver/"
    },
    {
        "id":  "lucio",
        "name_en":  "Lúcio",
        "name_ru":  "Лусио",
        "role":  "Support",
        "subrole":  "tactician",
        "release":  "2016",
        "portrait_path":  "/assets/heroes/lucio.png",
        "icon_path":  "/assets/heroes/icons/lucio.png",
        "asset_source_url":  "https://d15f34w2p8l1cc.cloudfront.net/overwatch/040bb13f5123ab93faad2f95627ba184608aef4b2469a4d3003859c7087df044.png",
        "enabled":  true,
        "competitive_eligible":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/heroes/lucio/"
    },
    {
        "id":  "mauga",
        "name_en":  "Mauga",
        "name_ru":  "Мауга",
        "role":  "Tank",
        "subrole":  "bruiser",
        "release":  "2023",
        "portrait_path":  "/assets/heroes/mauga.png",
        "icon_path":  "/assets/heroes/icons/mauga.png",
        "asset_source_url":  "https://d15f34w2p8l1cc.cloudfront.net/overwatch/33d39bb439c08975197fc52eff4874716839711b5356c4fdc174f9c24bac1d0e.png",
        "enabled":  true,
        "competitive_eligible":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/heroes/mauga/"
    },
    {
        "id":  "mei",
        "name_en":  "Mei",
        "name_ru":  "Мэй",
        "role":  "Damage",
        "subrole":  "specialist",
        "release":  "2016",
        "portrait_path":  "/assets/heroes/mei.png",
        "icon_path":  "/assets/heroes/icons/mei.png",
        "asset_source_url":  "https://d15f34w2p8l1cc.cloudfront.net/overwatch/4a55ced3bd597fb08e0fde9dc007f8543ac616ba98ca3db9b0e4d871a8ae17f8.png",
        "enabled":  true,
        "competitive_eligible":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/heroes/mei/"
    },
    {
        "id":  "mercy",
        "name_en":  "Mercy",
        "name_ru":  "Ангел",
        "role":  "Support",
        "subrole":  "medic",
        "release":  "2016",
        "portrait_path":  "/assets/heroes/mercy.png",
        "icon_path":  "/assets/heroes/icons/mercy.png",
        "asset_source_url":  "https://d15f34w2p8l1cc.cloudfront.net/overwatch/3bfb8bd8ec827e53d870f1238ab73d8aa1f5dbfbcfaaf7f96ffcd35b5c6102ab.png",
        "enabled":  true,
        "competitive_eligible":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/heroes/mercy/"
    },
    {
        "id":  "mizuki",
        "name_en":  "Mizuki",
        "name_ru":  "Мидзуки",
        "role":  "Support",
        "subrole":  "survivor",
        "release":  "2026 Season 1",
        "portrait_path":  "/assets/heroes/mizuki.png",
        "icon_path":  "/assets/heroes/icons/mizuki.png",
        "asset_source_url":  "https://d15f34w2p8l1cc.cloudfront.net/overwatch/a9733c2367e0cbd70b9316fd2e1e17028653ec56d0051ea6ff098531dc4f99fc.png",
        "enabled":  true,
        "competitive_eligible":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/heroes/mizuki/"
    },
    {
        "id":  "moira",
        "name_en":  "Moira",
        "name_ru":  "Мойра",
        "role":  "Support",
        "subrole":  "medic",
        "release":  "2017",
        "portrait_path":  "/assets/heroes/moira.png",
        "icon_path":  "/assets/heroes/icons/moira.png",
        "asset_source_url":  "https://d15f34w2p8l1cc.cloudfront.net/overwatch/f48f8485056d5d00dad195859188d23e50f7126b8b08b5646f46ef1b42f5e1de.png",
        "enabled":  true,
        "competitive_eligible":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/heroes/moira/"
    },
    {
        "id":  "orisa",
        "name_en":  "Orisa",
        "name_ru":  "Ориса",
        "role":  "Tank",
        "subrole":  "bruiser",
        "release":  "2017",
        "portrait_path":  "/assets/heroes/orisa.png",
        "icon_path":  "/assets/heroes/icons/orisa.png",
        "asset_source_url":  "https://d15f34w2p8l1cc.cloudfront.net/overwatch/a73958a28551f5254f3ab3f97c5f5f8d698a95c0b6a515d1a2b1caac169205a6.png",
        "enabled":  true,
        "competitive_eligible":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/heroes/orisa/"
    },
    {
        "id":  "pharah",
        "name_en":  "Pharah",
        "name_ru":  "Фарра",
        "role":  "Damage",
        "subrole":  "recon",
        "release":  "2016",
        "portrait_path":  "/assets/heroes/pharah.png",
        "icon_path":  "/assets/heroes/icons/pharah.png",
        "asset_source_url":  "https://d15f34w2p8l1cc.cloudfront.net/overwatch/60ac2d5de4a6d34644d8872233da402f1436c87f804bb11a21661bb30bf4a51f.png",
        "enabled":  true,
        "competitive_eligible":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/heroes/pharah/"
    },
    {
        "id":  "ramattra",
        "name_en":  "Ramattra",
        "name_ru":  "Раматтра",
        "role":  "Tank",
        "subrole":  "stalwart",
        "release":  "2022",
        "portrait_path":  "/assets/heroes/ramattra.png",
        "icon_path":  "/assets/heroes/icons/ramattra.png",
        "asset_source_url":  "https://d15f34w2p8l1cc.cloudfront.net/overwatch/ddef7c9fb8ce4256e8508196b486f81950efe7aaa6cf27fec4668beb4cd15774.png",
        "enabled":  true,
        "competitive_eligible":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/heroes/ramattra/"
    },
    {
        "id":  "reaper",
        "name_en":  "Reaper",
        "name_ru":  "Жнец",
        "role":  "Damage",
        "subrole":  "flanker",
        "release":  "2016",
        "portrait_path":  "/assets/heroes/reaper.png",
        "icon_path":  "/assets/heroes/icons/reaper.png",
        "asset_source_url":  "https://d15f34w2p8l1cc.cloudfront.net/overwatch/dc6ff07ac790c00dc95a40882449617bb6e0e38906b353a630cffe0c815270a9.png",
        "enabled":  true,
        "competitive_eligible":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/heroes/reaper/"
    },
    {
        "id":  "reinhardt",
        "name_en":  "Reinhardt",
        "name_ru":  "Райнхардт",
        "role":  "Tank",
        "subrole":  "stalwart",
        "release":  "2016",
        "portrait_path":  "/assets/heroes/reinhardt.png",
        "icon_path":  "/assets/heroes/icons/reinhardt.png",
        "asset_source_url":  "https://d15f34w2p8l1cc.cloudfront.net/overwatch/551fbe070c16fdfcc17f7f1de63af22c53e7d2f1340fc2f3172441504527bc4e.png",
        "enabled":  true,
        "competitive_eligible":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/heroes/reinhardt/"
    },
    {
        "id":  "roadhog",
        "name_en":  "Roadhog",
        "name_ru":  "Турбосвин",
        "role":  "Tank",
        "subrole":  "bruiser",
        "release":  "2016",
        "portrait_path":  "/assets/heroes/roadhog.png",
        "icon_path":  "/assets/heroes/icons/roadhog.png",
        "asset_source_url":  "https://d15f34w2p8l1cc.cloudfront.net/overwatch/89ddf07e4b619ed96169042e296a1b8856d102746f35add88284b44a9a5a6a03.png",
        "enabled":  true,
        "competitive_eligible":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/heroes/roadhog/"
    },
    {
        "id":  "shion",
        "name_en":  "Shion",
        "name_ru":  "Сион",
        "role":  "Damage",
        "subrole":  "flanker",
        "release":  "2026 Season 3",
        "portrait_path":  "/assets/heroes/shion.png",
        "icon_path":  "/assets/heroes/icons/shion.png",
        "asset_source_url":  "https://d15f34w2p8l1cc.cloudfront.net/overwatch/070481cf871590a2b45a51d1335f9fe3d65eb4e4d361ecdd998b34fae2ed65d5.png",
        "enabled":  true,
        "competitive_eligible":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/heroes/shion/"
    },
    {
        "id":  "sierra",
        "name_en":  "Sierra",
        "name_ru":  "Сьерра",
        "role":  "Damage",
        "subrole":  "recon",
        "release":  "2026 Season 2",
        "portrait_path":  "/assets/heroes/sierra.png",
        "icon_path":  "/assets/heroes/icons/sierra.png",
        "asset_source_url":  "https://d15f34w2p8l1cc.cloudfront.net/overwatch/4bfd3d8b95844231115cb5bf4db03344c71bc3e865189c52403b2dc51438e63a.png",
        "enabled":  true,
        "competitive_eligible":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/heroes/sierra/"
    },
    {
        "id":  "sigma",
        "name_en":  "Sigma",
        "name_ru":  "Сигма",
        "role":  "Tank",
        "subrole":  "stalwart",
        "release":  "2019",
        "portrait_path":  "/assets/heroes/sigma.png",
        "icon_path":  "/assets/heroes/icons/sigma.png",
        "asset_source_url":  "https://d15f34w2p8l1cc.cloudfront.net/overwatch/a4c032fa466c9a6d9c6974747635d7ef910027f91cd58892af0c899db565f92d.png",
        "enabled":  true,
        "competitive_eligible":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/heroes/sigma/"
    },
    {
        "id":  "sojourn",
        "name_en":  "Sojourn",
        "name_ru":  "Соджорн",
        "role":  "Damage",
        "subrole":  "sharpshooter",
        "release":  "2022",
        "portrait_path":  "/assets/heroes/sojourn.png",
        "icon_path":  "/assets/heroes/icons/sojourn.png",
        "asset_source_url":  "https://d15f34w2p8l1cc.cloudfront.net/overwatch/82b8c1b8765dcb9a0ba16e343c3516bf324c771ac81e9878473280216e70a889.png",
        "enabled":  true,
        "competitive_eligible":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/heroes/sojourn/"
    },
    {
        "id":  "soldier-76",
        "name_en":  "Soldier: 76",
        "name_ru":  "Солдат-76",
        "role":  "Damage",
        "subrole":  "specialist",
        "release":  "2016",
        "portrait_path":  "/assets/heroes/soldier-76.png",
        "icon_path":  "/assets/heroes/icons/soldier-76.png",
        "asset_source_url":  "https://d15f34w2p8l1cc.cloudfront.net/overwatch/c93b5f0a528c40473188f77cc2a267aee7d5b6cf5c9e104105d634b4388674e2.png",
        "enabled":  true,
        "competitive_eligible":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/heroes/soldier-76/"
    },
    {
        "id":  "sombra",
        "name_en":  "Sombra",
        "name_ru":  "Сомбра",
        "role":  "Support",
        "subrole":  "tactician",
        "release":  "2016",
        "portrait_path":  "/assets/heroes/sombra.png",
        "icon_path":  "/assets/heroes/icons/sombra.png",
        "asset_source_url":  "https://d15f34w2p8l1cc.cloudfront.net/overwatch/47727b02a16e3bd7b2447d86ae1edf11587bc320b2aecb4f2f16a7ca4ad4e8a0.png",
        "enabled":  true,
        "competitive_eligible":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/heroes/sombra/"
    },
    {
        "id":  "symmetra",
        "name_en":  "Symmetra",
        "name_ru":  "Симметра",
        "role":  "Damage",
        "subrole":  "specialist",
        "release":  "2016",
        "portrait_path":  "/assets/heroes/symmetra.png",
        "icon_path":  "/assets/heroes/icons/symmetra.png",
        "asset_source_url":  "https://d15f34w2p8l1cc.cloudfront.net/overwatch/ebec57e8bd68b3d4383edfeb34f8f52dd0b94a6467d594c2fee722e8a97c32aa.png",
        "enabled":  true,
        "competitive_eligible":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/heroes/symmetra/"
    },
    {
        "id":  "torbjorn",
        "name_en":  "Torbjörn",
        "name_ru":  "Торбьорн",
        "role":  "Damage",
        "subrole":  "specialist",
        "release":  "2016",
        "portrait_path":  "/assets/heroes/torbjorn.png",
        "icon_path":  "/assets/heroes/icons/torbjorn.png",
        "asset_source_url":  "https://d15f34w2p8l1cc.cloudfront.net/overwatch/ce17118cedc29b0d2ac1e059666bed36b9531c85079b0b894bb402d12c917ba9.png",
        "enabled":  true,
        "competitive_eligible":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/heroes/torbjorn/"
    },
    {
        "id":  "tracer",
        "name_en":  "Tracer",
        "name_ru":  "Трейсер",
        "role":  "Damage",
        "subrole":  "flanker",
        "release":  "2016",
        "portrait_path":  "/assets/heroes/tracer.png",
        "icon_path":  "/assets/heroes/icons/tracer.png",
        "asset_source_url":  "https://d15f34w2p8l1cc.cloudfront.net/overwatch/4504f6f15cb3feaa92ecd38e01dcf751cb5abdac2e0bb52d0555727e53277502.png",
        "enabled":  true,
        "competitive_eligible":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/heroes/tracer/"
    },
    {
        "id":  "vendetta",
        "name_en":  "Vendetta",
        "name_ru":  "Вендетта",
        "role":  "Damage",
        "subrole":  "flanker",
        "release":  "2025",
        "portrait_path":  "/assets/heroes/vendetta.png",
        "icon_path":  "/assets/heroes/icons/vendetta.png",
        "asset_source_url":  "https://d15f34w2p8l1cc.cloudfront.net/overwatch/cf8ffb52b6f315546d5e94e9d6defad5a2c570798776956de23f47536f9529da.png",
        "enabled":  true,
        "competitive_eligible":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/heroes/vendetta/"
    },
    {
        "id":  "venture",
        "name_en":  "Venture",
        "name_ru":  "Авентюра",
        "role":  "Damage",
        "subrole":  "flanker",
        "release":  "2024",
        "portrait_path":  "/assets/heroes/venture.png",
        "icon_path":  "/assets/heroes/icons/venture.png",
        "asset_source_url":  "https://d15f34w2p8l1cc.cloudfront.net/overwatch/dcab9123f5f55df22e54d4e797de43c71b917e0149dd059a7fd6136f48464cd0.png",
        "enabled":  true,
        "competitive_eligible":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/heroes/venture/"
    },
    {
        "id":  "widowmaker",
        "name_en":  "Widowmaker",
        "name_ru":  "Роковая Вдова",
        "role":  "Damage",
        "subrole":  "sharpshooter",
        "release":  "2016",
        "portrait_path":  "/assets/heroes/widowmaker.png",
        "icon_path":  "/assets/heroes/icons/widowmaker.png",
        "asset_source_url":  "https://d15f34w2p8l1cc.cloudfront.net/overwatch/6e4702b45f196aaf51555cf57327322721f45458b17f5f0643ed008a88378259.png",
        "enabled":  true,
        "competitive_eligible":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/heroes/widowmaker/"
    },
    {
        "id":  "winston",
        "name_en":  "Winston",
        "name_ru":  "Уинстон",
        "role":  "Tank",
        "subrole":  "initiator",
        "release":  "2016",
        "portrait_path":  "/assets/heroes/winston.png",
        "icon_path":  "/assets/heroes/icons/winston.png",
        "asset_source_url":  "https://d15f34w2p8l1cc.cloudfront.net/overwatch/46a10db3aa908c590ddc4e7606376a88143d1f1306ecfbea043263040f9529a5.png",
        "enabled":  true,
        "competitive_eligible":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/heroes/winston/"
    },
    {
        "id":  "wrecking-ball",
        "name_en":  "Wrecking Ball",
        "name_ru":  "Таран",
        "role":  "Tank",
        "subrole":  "initiator",
        "release":  "2018",
        "portrait_path":  "/assets/heroes/wrecking-ball.png",
        "icon_path":  "/assets/heroes/icons/wrecking-ball.png",
        "asset_source_url":  "https://d15f34w2p8l1cc.cloudfront.net/overwatch/9ef1d58867136e0b26f928d896000b9dab216118f6e2f59e53f2e975e1e27afa.png",
        "enabled":  true,
        "competitive_eligible":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/heroes/wrecking-ball/"
    },
    {
        "id":  "wuyang",
        "name_en":  "Wuyang",
        "name_ru":  "У Ян",
        "role":  "Support",
        "subrole":  "survivor",
        "release":  "2025",
        "portrait_path":  "/assets/heroes/wuyang.png",
        "icon_path":  "/assets/heroes/icons/wuyang.png",
        "asset_source_url":  "https://d15f34w2p8l1cc.cloudfront.net/overwatch/4959500b495b35c0908be2abda56b53f2601b2c5cc39a1cfde8df1bffd38d66d.png",
        "enabled":  true,
        "competitive_eligible":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/heroes/wuyang/"
    },
    {
        "id":  "zarya",
        "name_en":  "Zarya",
        "name_ru":  "Заря",
        "role":  "Tank",
        "subrole":  "bruiser",
        "release":  "2016",
        "portrait_path":  "/assets/heroes/zarya.png",
        "icon_path":  "/assets/heroes/icons/zarya.png",
        "asset_source_url":  "https://d15f34w2p8l1cc.cloudfront.net/overwatch/9b6f63cc66ddf9d5e0862173c733cc0d2e574c5c89357798d91b93b2f95a7080.png",
        "enabled":  true,
        "competitive_eligible":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/heroes/zarya/"
    },
    {
        "id":  "zenyatta",
        "name_en":  "Zenyatta",
        "name_ru":  "Дзенъятта",
        "role":  "Support",
        "subrole":  "tactician",
        "release":  "2016",
        "portrait_path":  "/assets/heroes/zenyatta.png",
        "icon_path":  "/assets/heroes/icons/zenyatta.png",
        "asset_source_url":  "https://d15f34w2p8l1cc.cloudfront.net/overwatch/7d1546b1541a8afc39353f9337a408d6275a141b0432b7e560ef61579996b0fc.png",
        "enabled":  true,
        "competitive_eligible":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/heroes/zenyatta/"
    }
]'::jsonb) as x(id text,name_en text,name_ru text,role text,subrole text,release text,portrait_path text,icon_path text,asset_source_url text,enabled boolean,competitive_eligible boolean)) insert into public.hero_catalog(id,name_en,name_ru,role,image_url,subrole,release_label,icon_url,asset_source_url,competitive_eligible) select id,name_en,name_ru,role,portrait_path,subrole,release,icon_path,asset_source_url,competitive_eligible from source on conflict(id) do update set name_en=excluded.name_en,name_ru=excluded.name_ru,role=excluded.role,image_url=excluded.image_url,subrole=excluded.subrole,release_label=excluded.release_label,icon_url=excluded.icon_url,asset_source_url=excluded.asset_source_url,competitive_eligible=excluded.competitive_eligible;
with source as (select * from jsonb_to_recordset('[
    {
        "id":  "aatlis",
        "name_en":  "Aatlis",
        "name_ru":  "Аатлис",
        "mode":  "flashpoint",
        "category":  "standard",
        "canonical_id":  null,
        "voting_mode_group":  "flashpoint",
        "game_modes":  [
                           "flashpoint"
                       ],
        "preview_path":  "/assets/maps/aatlis.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/aatlis.jpg",
        "competitive_eligible":  true,
        "six_vs_six_eligible":  true,
        "enabled":  true,
        "legacy":  false,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "antarctic-peninsula",
        "name_en":  "Antarctic Peninsula",
        "name_ru":  "Антарктический полуостров",
        "mode":  "control",
        "category":  "standard",
        "canonical_id":  null,
        "voting_mode_group":  "control",
        "game_modes":  [
                           "control"
                       ],
        "preview_path":  "/assets/maps/antarctic-peninsula.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/antarctic-peninsula.jpg",
        "competitive_eligible":  true,
        "six_vs_six_eligible":  true,
        "enabled":  true,
        "legacy":  false,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "anubis",
        "name_en":  "Temple of Anubis",
        "name_ru":  "Храм Анубиса",
        "mode":  "assault",
        "category":  "legacy",
        "canonical_id":  null,
        "voting_mode_group":  "assault",
        "game_modes":  [
                           "assault"
                       ],
        "preview_path":  "/assets/maps/anubis.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/anubis.jpg",
        "competitive_eligible":  false,
        "six_vs_six_eligible":  false,
        "enabled":  false,
        "legacy":  true,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "arena-victoriae",
        "name_en":  "Arena Victoriae",
        "name_ru":  "Arena Victoriae",
        "mode":  "control",
        "category":  "stadium",
        "canonical_id":  null,
        "voting_mode_group":  "control",
        "game_modes":  [
                           "control"
                       ],
        "preview_path":  "/assets/maps/arena-victoriae.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/arena-victoriae.jpg",
        "competitive_eligible":  false,
        "six_vs_six_eligible":  false,
        "enabled":  false,
        "legacy":  false,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "ayutthaya",
        "name_en":  "Ayutthaya",
        "name_ru":  "Аюттайя",
        "mode":  "capture-the-flag",
        "category":  "arena",
        "canonical_id":  null,
        "voting_mode_group":  "capture-the-flag",
        "game_modes":  [
                           "capture-the-flag"
                       ],
        "preview_path":  "/assets/maps/ayutthaya.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/ayutthaya.jpg",
        "competitive_eligible":  false,
        "six_vs_six_eligible":  false,
        "enabled":  false,
        "legacy":  false,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "black-forest",
        "name_en":  "Black Forest",
        "name_ru":  "Черный лес",
        "mode":  "elimination",
        "category":  "arena",
        "canonical_id":  null,
        "voting_mode_group":  "elimination",
        "game_modes":  [
                           "elimination"
                       ],
        "preview_path":  "/assets/maps/black-forest.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/black-forest.jpg",
        "competitive_eligible":  false,
        "six_vs_six_eligible":  false,
        "enabled":  false,
        "legacy":  false,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "blizzard-world",
        "name_en":  "Blizzard World",
        "name_ru":  "Близзард Ворлд",
        "mode":  "hybrid",
        "category":  "standard",
        "canonical_id":  null,
        "voting_mode_group":  "payload",
        "game_modes":  [
                           "hybrid"
                       ],
        "preview_path":  "/assets/maps/blizzard-world.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/blizzard-world.jpg",
        "competitive_eligible":  true,
        "six_vs_six_eligible":  true,
        "enabled":  true,
        "legacy":  false,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "busan",
        "name_en":  "Busan",
        "name_ru":  "Пусан",
        "mode":  "control",
        "category":  "standard",
        "canonical_id":  null,
        "voting_mode_group":  "control",
        "game_modes":  [
                           "control"
                       ],
        "preview_path":  "/assets/maps/busan.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/busan.jpg",
        "competitive_eligible":  true,
        "six_vs_six_eligible":  true,
        "enabled":  true,
        "legacy":  false,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "castillo",
        "name_en":  "Castillo",
        "name_ru":  "Кастильо",
        "mode":  "elimination",
        "category":  "arena",
        "canonical_id":  null,
        "voting_mode_group":  "elimination",
        "game_modes":  [
                           "elimination"
                       ],
        "preview_path":  "/assets/maps/castillo.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/castillo.jpg",
        "competitive_eligible":  false,
        "six_vs_six_eligible":  false,
        "enabled":  false,
        "legacy":  false,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "chateau-guillard",
        "name_en":  "Château Guillard",
        "name_ru":  "Шато-Гийяр",
        "mode":  "deathmatch",
        "category":  "arena",
        "canonical_id":  null,
        "voting_mode_group":  "deathmatch",
        "game_modes":  [
                           "deathmatch",
                           "team-deathmatch"
                       ],
        "preview_path":  "/assets/maps/chateau-guillard.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/chateau-guillard.jpg",
        "competitive_eligible":  false,
        "six_vs_six_eligible":  false,
        "enabled":  false,
        "legacy":  false,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "circuit-royal",
        "name_en":  "Circuit Royal",
        "name_ru":  "Сёркит-Рояль",
        "mode":  "escort",
        "category":  "standard",
        "canonical_id":  null,
        "voting_mode_group":  "payload",
        "game_modes":  [
                           "escort"
                       ],
        "preview_path":  "/assets/maps/circuit-royal.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/circuit-royal.jpg",
        "competitive_eligible":  true,
        "six_vs_six_eligible":  true,
        "enabled":  true,
        "legacy":  false,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "colosseo",
        "name_en":  "Colosseo",
        "name_ru":  "Колизей",
        "mode":  "push",
        "category":  "standard",
        "canonical_id":  null,
        "voting_mode_group":  "push",
        "game_modes":  [
                           "push"
                       ],
        "preview_path":  "/assets/maps/colosseo.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/colosseo.jpg",
        "competitive_eligible":  true,
        "six_vs_six_eligible":  true,
        "enabled":  true,
        "legacy":  false,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "dorado",
        "name_en":  "Dorado",
        "name_ru":  "Дорадо",
        "mode":  "escort",
        "category":  "standard",
        "canonical_id":  null,
        "voting_mode_group":  "payload",
        "game_modes":  [
                           "escort"
                       ],
        "preview_path":  "/assets/maps/dorado.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/dorado.jpg",
        "competitive_eligible":  true,
        "six_vs_six_eligible":  true,
        "enabled":  true,
        "legacy":  false,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "ecopoint-antarctica",
        "name_en":  "Ecopoint: Antarctica",
        "name_ru":  "Экостанция: Антарктика",
        "mode":  "elimination",
        "category":  "arena",
        "canonical_id":  null,
        "voting_mode_group":  "elimination",
        "game_modes":  [
                           "elimination"
                       ],
        "preview_path":  "/assets/maps/ecopoint-antarctica.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/ecopoint-antarctica.jpg",
        "competitive_eligible":  false,
        "six_vs_six_eligible":  false,
        "enabled":  false,
        "legacy":  false,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "eichenwalde",
        "name_en":  "Eichenwalde",
        "name_ru":  "Айхенвальд",
        "mode":  "hybrid",
        "category":  "standard",
        "canonical_id":  null,
        "voting_mode_group":  "payload",
        "game_modes":  [
                           "hybrid"
                       ],
        "preview_path":  "/assets/maps/eichenwalde.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/eichenwalde.jpg",
        "competitive_eligible":  true,
        "six_vs_six_eligible":  true,
        "enabled":  true,
        "legacy":  false,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "esperanca",
        "name_en":  "Esperança",
        "name_ru":  "Эсперанса",
        "mode":  "push",
        "category":  "standard",
        "canonical_id":  null,
        "voting_mode_group":  "push",
        "game_modes":  [
                           "push"
                       ],
        "preview_path":  "/assets/maps/esperanca.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/esperanca.jpg",
        "competitive_eligible":  true,
        "six_vs_six_eligible":  true,
        "enabled":  true,
        "legacy":  false,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "gogadoro",
        "name_en":  "Gogadoro",
        "name_ru":  "Gogadoro",
        "mode":  "control",
        "category":  "stadium",
        "canonical_id":  null,
        "voting_mode_group":  "control",
        "game_modes":  [
                           "control"
                       ],
        "preview_path":  "/assets/maps/gogadoro.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/gogadoro.jpg",
        "competitive_eligible":  false,
        "six_vs_six_eligible":  false,
        "enabled":  false,
        "legacy":  false,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "grimsvotn",
        "name_en":  "Grímsvötn",
        "name_ru":  "Гримсвётн",
        "mode":  "escort",
        "category":  "standard",
        "canonical_id":  null,
        "voting_mode_group":  "payload",
        "game_modes":  [
                           "escort"
                       ],
        "preview_path":  "/assets/maps/grimsvotn.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/grimsvotn.jpg",
        "competitive_eligible":  true,
        "six_vs_six_eligible":  true,
        "enabled":  true,
        "legacy":  false,
        "seasonal_variant":  false,
        "new_map":  true,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "hanamura",
        "name_en":  "Hanamura",
        "name_ru":  "Ханамура",
        "mode":  "assault",
        "category":  "legacy",
        "canonical_id":  null,
        "voting_mode_group":  "assault",
        "game_modes":  [
                           "assault"
                       ],
        "preview_path":  "/assets/maps/hanamura.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/hanamura.jpg",
        "competitive_eligible":  false,
        "six_vs_six_eligible":  false,
        "enabled":  false,
        "legacy":  true,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "hanaoka",
        "name_en":  "Hanaoka",
        "name_ru":  "Ханаока",
        "mode":  "clash",
        "category":  "stadium",
        "canonical_id":  null,
        "voting_mode_group":  "clash",
        "game_modes":  [
                           "clash"
                       ],
        "preview_path":  "/assets/maps/hanaoka.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/hanaoka.jpg",
        "competitive_eligible":  false,
        "six_vs_six_eligible":  false,
        "enabled":  false,
        "legacy":  false,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "havana",
        "name_en":  "Havana",
        "name_ru":  "Гавана",
        "mode":  "escort",
        "category":  "standard",
        "canonical_id":  null,
        "voting_mode_group":  "payload",
        "game_modes":  [
                           "escort"
                       ],
        "preview_path":  "/assets/maps/havana.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/havana.jpg",
        "competitive_eligible":  true,
        "six_vs_six_eligible":  true,
        "enabled":  true,
        "legacy":  false,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "hollywood",
        "name_en":  "Hollywood",
        "name_ru":  "Голливуд",
        "mode":  "hybrid",
        "category":  "standard",
        "canonical_id":  null,
        "voting_mode_group":  "payload",
        "game_modes":  [
                           "hybrid"
                       ],
        "preview_path":  "/assets/maps/hollywood.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/hollywood.jpg",
        "competitive_eligible":  true,
        "six_vs_six_eligible":  true,
        "enabled":  true,
        "legacy":  false,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "horizon",
        "name_en":  "Horizon Lunar Colony",
        "name_ru":  "Горизонт",
        "mode":  "assault",
        "category":  "legacy",
        "canonical_id":  null,
        "voting_mode_group":  "assault",
        "game_modes":  [
                           "assault"
                       ],
        "preview_path":  "/assets/maps/horizon.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/horizon.jpg",
        "competitive_eligible":  false,
        "six_vs_six_eligible":  false,
        "enabled":  false,
        "legacy":  true,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "ilios",
        "name_en":  "Ilios",
        "name_ru":  "Илиос",
        "mode":  "control",
        "category":  "standard",
        "canonical_id":  null,
        "voting_mode_group":  "control",
        "game_modes":  [
                           "control"
                       ],
        "preview_path":  "/assets/maps/ilios.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/ilios.jpg",
        "competitive_eligible":  true,
        "six_vs_six_eligible":  true,
        "enabled":  true,
        "legacy":  false,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "junkertown",
        "name_en":  "Junkertown",
        "name_ru":  "Джанкертаун",
        "mode":  "escort",
        "category":  "standard",
        "canonical_id":  null,
        "voting_mode_group":  "payload",
        "game_modes":  [
                           "escort"
                       ],
        "preview_path":  "/assets/maps/junkertown.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/junkertown.jpg",
        "competitive_eligible":  true,
        "six_vs_six_eligible":  true,
        "enabled":  true,
        "legacy":  false,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "lijiang-tower",
        "name_en":  "Lijiang Tower",
        "name_ru":  "Башня Лицзян",
        "mode":  "control",
        "category":  "standard",
        "canonical_id":  null,
        "voting_mode_group":  "control",
        "game_modes":  [
                           "control"
                       ],
        "preview_path":  "/assets/maps/lijiang-tower.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/lijiang-tower.jpg",
        "competitive_eligible":  true,
        "six_vs_six_eligible":  true,
        "enabled":  true,
        "legacy":  false,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "kanezaka",
        "name_en":  "Kanezaka",
        "name_ru":  "Канедзака",
        "mode":  "deathmatch",
        "category":  "arena",
        "canonical_id":  null,
        "voting_mode_group":  "deathmatch",
        "game_modes":  [
                           "deathmatch",
                           "team-deathmatch"
                       ],
        "preview_path":  "/assets/maps/kanezaka.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/kanezaka.jpg",
        "competitive_eligible":  false,
        "six_vs_six_eligible":  false,
        "enabled":  false,
        "legacy":  false,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "kings-row",
        "name_en":  "King’s Row",
        "name_ru":  "Кингс Роу",
        "mode":  "hybrid",
        "category":  "standard",
        "canonical_id":  null,
        "voting_mode_group":  "payload",
        "game_modes":  [
                           "hybrid"
                       ],
        "preview_path":  "/assets/maps/kings-row.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/kings-row.jpg",
        "competitive_eligible":  true,
        "six_vs_six_eligible":  true,
        "enabled":  true,
        "legacy":  false,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "malevento",
        "name_en":  "Malevento",
        "name_ru":  "Malevento",
        "mode":  "deathmatch",
        "category":  "arena",
        "canonical_id":  null,
        "voting_mode_group":  "deathmatch",
        "game_modes":  [
                           "deathmatch",
                           "team-deathmatch"
                       ],
        "preview_path":  "/assets/maps/malevento.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/malevento.jpg",
        "competitive_eligible":  false,
        "six_vs_six_eligible":  false,
        "enabled":  false,
        "legacy":  false,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "midtown",
        "name_en":  "Midtown",
        "name_ru":  "Мидтаун",
        "mode":  "hybrid",
        "category":  "standard",
        "canonical_id":  null,
        "voting_mode_group":  "payload",
        "game_modes":  [
                           "hybrid"
                       ],
        "preview_path":  "/assets/maps/midtown.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/midtown.jpg",
        "competitive_eligible":  true,
        "six_vs_six_eligible":  true,
        "enabled":  true,
        "legacy":  false,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "necropolis",
        "name_en":  "Necropolis",
        "name_ru":  "Necropolis",
        "mode":  "elimination",
        "category":  "arena",
        "canonical_id":  null,
        "voting_mode_group":  "elimination",
        "game_modes":  [
                           "elimination"
                       ],
        "preview_path":  "/assets/maps/necropolis.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/necropolis.jpg",
        "competitive_eligible":  false,
        "six_vs_six_eligible":  false,
        "enabled":  false,
        "legacy":  false,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "nepal",
        "name_en":  "Nepal",
        "name_ru":  "Непал",
        "mode":  "control",
        "category":  "standard",
        "canonical_id":  null,
        "voting_mode_group":  "control",
        "game_modes":  [
                           "control"
                       ],
        "preview_path":  "/assets/maps/nepal.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/nepal.jpg",
        "competitive_eligible":  true,
        "six_vs_six_eligible":  true,
        "enabled":  true,
        "legacy":  false,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "neon-junction",
        "name_en":  "Neon Junction",
        "name_ru":  "Неон-Джанкшен",
        "mode":  "hybrid",
        "category":  "standard",
        "canonical_id":  null,
        "voting_mode_group":  "payload",
        "game_modes":  [
                           "hybrid"
                       ],
        "preview_path":  "/assets/maps/neon-junction.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/neon-junction.jpg",
        "competitive_eligible":  true,
        "six_vs_six_eligible":  true,
        "enabled":  true,
        "legacy":  false,
        "seasonal_variant":  false,
        "new_map":  true,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "new-junk-city",
        "name_en":  "New Junk City",
        "name_ru":  "Новая Джанкертаун",
        "mode":  "flashpoint",
        "category":  "standard",
        "canonical_id":  null,
        "voting_mode_group":  "flashpoint",
        "game_modes":  [
                           "flashpoint"
                       ],
        "preview_path":  "/assets/maps/new-junk-city.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/new-junk-city.jpg",
        "competitive_eligible":  true,
        "six_vs_six_eligible":  true,
        "enabled":  true,
        "legacy":  false,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "new-queen-street",
        "name_en":  "New Queen Street",
        "name_ru":  "Нью-Квин-стрит",
        "mode":  "push",
        "category":  "standard",
        "canonical_id":  null,
        "voting_mode_group":  "push",
        "game_modes":  [
                           "push"
                       ],
        "preview_path":  "/assets/maps/new-queen-street.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/new-queen-street.jpg",
        "competitive_eligible":  true,
        "six_vs_six_eligible":  true,
        "enabled":  true,
        "legacy":  false,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "numbani",
        "name_en":  "Numbani",
        "name_ru":  "Нумбани",
        "mode":  "hybrid",
        "category":  "standard",
        "canonical_id":  null,
        "voting_mode_group":  "payload",
        "game_modes":  [
                           "hybrid"
                       ],
        "preview_path":  "/assets/maps/numbani.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/numbani.jpg",
        "competitive_eligible":  true,
        "six_vs_six_eligible":  true,
        "enabled":  true,
        "legacy":  false,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "oasis",
        "name_en":  "Oasis",
        "name_ru":  "Оазис",
        "mode":  "control",
        "category":  "standard",
        "canonical_id":  null,
        "voting_mode_group":  "control",
        "game_modes":  [
                           "control"
                       ],
        "preview_path":  "/assets/maps/oasis.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/oasis.jpg",
        "competitive_eligible":  true,
        "six_vs_six_eligible":  true,
        "enabled":  true,
        "legacy":  false,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "paraiso",
        "name_en":  "Paraíso",
        "name_ru":  "Параисо",
        "mode":  "hybrid",
        "category":  "standard",
        "canonical_id":  null,
        "voting_mode_group":  "payload",
        "game_modes":  [
                           "hybrid"
                       ],
        "preview_path":  "/assets/maps/paraiso.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/paraiso.jpg",
        "competitive_eligible":  true,
        "six_vs_six_eligible":  true,
        "enabled":  true,
        "legacy":  false,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  true,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "paris",
        "name_en":  "Paris",
        "name_ru":  "Париж",
        "mode":  "assault",
        "category":  "legacy",
        "canonical_id":  null,
        "voting_mode_group":  "assault",
        "game_modes":  [
                           "assault"
                       ],
        "preview_path":  "/assets/maps/paris.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/paris.jpg",
        "competitive_eligible":  false,
        "six_vs_six_eligible":  false,
        "enabled":  false,
        "legacy":  true,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "petra",
        "name_en":  "Petra",
        "name_ru":  "Петра",
        "mode":  "deathmatch",
        "category":  "arena",
        "canonical_id":  null,
        "voting_mode_group":  "deathmatch",
        "game_modes":  [
                           "deathmatch",
                           "team-deathmatch"
                       ],
        "preview_path":  "/assets/maps/petra.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/petra.jpg",
        "competitive_eligible":  false,
        "six_vs_six_eligible":  false,
        "enabled":  false,
        "legacy":  false,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "place-lacroix",
        "name_en":  "Place Lacroix",
        "name_ru":  "Place Lacroix",
        "mode":  "push",
        "category":  "stadium",
        "canonical_id":  null,
        "voting_mode_group":  "push",
        "game_modes":  [
                           "push"
                       ],
        "preview_path":  "/assets/maps/place-lacroix.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/place-lacroix.jpg",
        "competitive_eligible":  false,
        "six_vs_six_eligible":  false,
        "enabled":  false,
        "legacy":  false,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "powder-keg-mine",
        "name_en":  "Powder Keg Mine",
        "name_ru":  "Powder Keg Mine",
        "mode":  "payload-race",
        "category":  "stadium",
        "canonical_id":  null,
        "voting_mode_group":  "payload-race",
        "game_modes":  [
                           "payload-race"
                       ],
        "preview_path":  "/assets/maps/powder-keg-mine.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/powder-keg-mine.jpg",
        "competitive_eligible":  false,
        "six_vs_six_eligible":  false,
        "enabled":  false,
        "legacy":  false,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "practice-range",
        "name_en":  "Practice Range",
        "name_ru":  "Practice Range",
        "mode":  "practice-range",
        "category":  "standard",
        "canonical_id":  null,
        "voting_mode_group":  "practice-range",
        "game_modes":  [
                           "practice-range"
                       ],
        "preview_path":  "/assets/maps/practice-range.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/practice-range.jpg",
        "competitive_eligible":  false,
        "six_vs_six_eligible":  false,
        "enabled":  false,
        "legacy":  false,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "redwood-dam",
        "name_en":  "Redwood Dam",
        "name_ru":  "Redwood Dam",
        "mode":  "push",
        "category":  "stadium",
        "canonical_id":  null,
        "voting_mode_group":  "push",
        "game_modes":  [
                           "push"
                       ],
        "preview_path":  "/assets/maps/redwood-dam.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/redwood-dam.jpg",
        "competitive_eligible":  false,
        "six_vs_six_eligible":  false,
        "enabled":  false,
        "legacy":  false,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "rialto",
        "name_en":  "Rialto",
        "name_ru":  "Риальто",
        "mode":  "escort",
        "category":  "standard",
        "canonical_id":  null,
        "voting_mode_group":  "payload",
        "game_modes":  [
                           "escort"
                       ],
        "preview_path":  "/assets/maps/rialto.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/rialto.jpg",
        "competitive_eligible":  true,
        "six_vs_six_eligible":  true,
        "enabled":  true,
        "legacy":  false,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "route-66",
        "name_en":  "Route 66",
        "name_ru":  "Рут 66",
        "mode":  "escort",
        "category":  "standard",
        "canonical_id":  null,
        "voting_mode_group":  "payload",
        "game_modes":  [
                           "escort"
                       ],
        "preview_path":  "/assets/maps/route-66.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/route-66.jpg",
        "competitive_eligible":  true,
        "six_vs_six_eligible":  true,
        "enabled":  true,
        "legacy":  false,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "runasapi",
        "name_en":  "Runasapi",
        "name_ru":  "Рунасапи",
        "mode":  "push",
        "category":  "standard",
        "canonical_id":  null,
        "voting_mode_group":  "push",
        "game_modes":  [
                           "push"
                       ],
        "preview_path":  "/assets/maps/runasapi.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/runasapi.jpg",
        "competitive_eligible":  true,
        "six_vs_six_eligible":  true,
        "enabled":  true,
        "legacy":  false,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "samoa",
        "name_en":  "Samoa",
        "name_ru":  "Самоа",
        "mode":  "control",
        "category":  "standard",
        "canonical_id":  null,
        "voting_mode_group":  "control",
        "game_modes":  [
                           "control"
                       ],
        "preview_path":  "/assets/maps/samoa.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/samoa.jpg",
        "competitive_eligible":  true,
        "six_vs_six_eligible":  true,
        "enabled":  true,
        "legacy":  false,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "shambali-monastery",
        "name_en":  "Shambali Monastery",
        "name_ru":  "Шамбали",
        "mode":  "escort",
        "category":  "standard",
        "canonical_id":  null,
        "voting_mode_group":  "payload",
        "game_modes":  [
                           "escort"
                       ],
        "preview_path":  "/assets/maps/shambali-monastery.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/shambali-monastery.jpg",
        "competitive_eligible":  true,
        "six_vs_six_eligible":  true,
        "enabled":  true,
        "legacy":  false,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "suravasa",
        "name_en":  "Suravasa",
        "name_ru":  "Суравеса",
        "mode":  "flashpoint",
        "category":  "standard",
        "canonical_id":  null,
        "voting_mode_group":  "flashpoint",
        "game_modes":  [
                           "flashpoint"
                       ],
        "preview_path":  "/assets/maps/suravasa.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/suravasa.jpg",
        "competitive_eligible":  true,
        "six_vs_six_eligible":  true,
        "enabled":  true,
        "legacy":  false,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "thames-district",
        "name_en":  "Thames District",
        "name_ru":  "Thames District",
        "mode":  "payload-race",
        "category":  "stadium",
        "canonical_id":  null,
        "voting_mode_group":  "payload-race",
        "game_modes":  [
                           "payload-race"
                       ],
        "preview_path":  "/assets/maps/thames-district.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/thames-district.jpg",
        "competitive_eligible":  false,
        "six_vs_six_eligible":  false,
        "enabled":  false,
        "legacy":  false,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "throne-of-anubis",
        "name_en":  "Throne of Anubis",
        "name_ru":  "Throne of Anubis",
        "mode":  "clash",
        "category":  "stadium",
        "canonical_id":  null,
        "voting_mode_group":  "clash",
        "game_modes":  [
                           "clash"
                       ],
        "preview_path":  "/assets/maps/throne-of-anubis.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/throne-of-anubis.jpg",
        "competitive_eligible":  false,
        "six_vs_six_eligible":  false,
        "enabled":  false,
        "legacy":  false,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "volskaya",
        "name_en":  "Volskaya Industries",
        "name_ru":  "КБ Вольской",
        "mode":  "assault",
        "category":  "legacy",
        "canonical_id":  null,
        "voting_mode_group":  "assault",
        "game_modes":  [
                           "assault"
                       ],
        "preview_path":  "/assets/maps/volskaya.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/volskaya.jpg",
        "competitive_eligible":  false,
        "six_vs_six_eligible":  false,
        "enabled":  false,
        "legacy":  true,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "watchpoint-gibraltar",
        "name_en":  "Watchpoint: Gibraltar",
        "name_ru":  "Наблюдательный пункт: Гибралтар",
        "mode":  "escort",
        "category":  "standard",
        "canonical_id":  null,
        "voting_mode_group":  "payload",
        "game_modes":  [
                           "escort"
                       ],
        "preview_path":  "/assets/maps/watchpoint-gibraltar.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/watchpoint-gibraltar.jpg",
        "competitive_eligible":  true,
        "six_vs_six_eligible":  true,
        "enabled":  true,
        "legacy":  false,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "workshop-chamber",
        "name_en":  "Workshop Chamber",
        "name_ru":  "Workshop Chamber",
        "mode":  "workshop",
        "category":  "standard",
        "canonical_id":  null,
        "voting_mode_group":  "workshop",
        "game_modes":  [
                           "workshop"
                       ],
        "preview_path":  "/assets/maps/workshop-chamber.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/workshop-chamber.jpg",
        "competitive_eligible":  false,
        "six_vs_six_eligible":  false,
        "enabled":  false,
        "legacy":  false,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "workshop-expanse",
        "name_en":  "Workshop Expanse",
        "name_ru":  "Workshop Expanse",
        "mode":  "workshop",
        "category":  "standard",
        "canonical_id":  null,
        "voting_mode_group":  "workshop",
        "game_modes":  [
                           "workshop"
                       ],
        "preview_path":  "/assets/maps/workshop-expanse.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/workshop-expanse.jpg",
        "competitive_eligible":  false,
        "six_vs_six_eligible":  false,
        "enabled":  false,
        "legacy":  false,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "workshop-green-screen",
        "name_en":  "Workshop Green Screen",
        "name_ru":  "Workshop Green Screen",
        "mode":  "workshop",
        "category":  "standard",
        "canonical_id":  null,
        "voting_mode_group":  "workshop",
        "game_modes":  [
                           "workshop"
                       ],
        "preview_path":  "/assets/maps/workshop-green-screen.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/workshop-green-screen.jpg",
        "competitive_eligible":  false,
        "six_vs_six_eligible":  false,
        "enabled":  false,
        "legacy":  false,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "workshop-island",
        "name_en":  "Workshop Island",
        "name_ru":  "Workshop Island",
        "mode":  "workshop",
        "category":  "standard",
        "canonical_id":  null,
        "voting_mode_group":  "workshop",
        "game_modes":  [
                           "workshop"
                       ],
        "preview_path":  "/assets/maps/workshop-island.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/workshop-island.jpg",
        "competitive_eligible":  false,
        "six_vs_six_eligible":  false,
        "enabled":  false,
        "legacy":  false,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "wuxing-university",
        "name_en":  "Wuxing University",
        "name_ru":  "Wuxing University",
        "mode":  "control",
        "category":  "stadium",
        "canonical_id":  null,
        "voting_mode_group":  "control",
        "game_modes":  [
                           "control"
                       ],
        "preview_path":  "/assets/maps/wuxing-university.jpg",
        "asset_source_url":  "https://overfast-api.tekrop.fr/static/maps/wuxing-university.jpg",
        "competitive_eligible":  false,
        "six_vs_six_eligible":  false,
        "enabled":  false,
        "legacy":  false,
        "seasonal_variant":  false,
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "serenza",
        "name_en":  "Serenza",
        "name_ru":  "Серенца",
        "mode":  "push",
        "category":  "stadium",
        "canonical_id":  null,
        "voting_mode_group":  "push",
        "game_modes":  [
                           "push",
                           "stadium"
                       ],
        "preview_path":  null,
        "asset_source_url":  null,
        "competitive_eligible":  false,
        "six_vs_six_eligible":  false,
        "enabled":  false,
        "legacy":  false,
        "seasonal_variant":  false,
        "new_map":  true,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/live/2026/2/"
    },
    {
        "id":  "winter-kings-row",
        "name_en":  "King\u0027s Row (Winter)",
        "name_ru":  "Кингс Роу (зима)",
        "mode":  "hybrid",
        "category":  "seasonal",
        "voting_mode_group":  "payload",
        "game_modes":  [
                           "hybrid"
                       ],
        "preview_path":  null,
        "asset_source_url":  null,
        "competitive_eligible":  false,
        "six_vs_six_eligible":  false,
        "enabled":  false,
        "legacy":  false,
        "seasonal_variant":  true,
        "canonical_id":  "kings-row",
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "winter-blizzard-world",
        "name_en":  "Blizzard World (Winter)",
        "name_ru":  "Близзард Ворлд (зима)",
        "mode":  "hybrid",
        "category":  "seasonal",
        "voting_mode_group":  "payload",
        "game_modes":  [
                           "hybrid"
                       ],
        "preview_path":  null,
        "asset_source_url":  null,
        "competitive_eligible":  false,
        "six_vs_six_eligible":  false,
        "enabled":  false,
        "legacy":  false,
        "seasonal_variant":  true,
        "canonical_id":  "blizzard-world",
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "winter-lijiang-tower",
        "name_en":  "Lijiang Tower (Winter)",
        "name_ru":  "Башня Лицзян (зима)",
        "mode":  "control",
        "category":  "seasonal",
        "voting_mode_group":  "control",
        "game_modes":  [
                           "control"
                       ],
        "preview_path":  null,
        "asset_source_url":  null,
        "competitive_eligible":  false,
        "six_vs_six_eligible":  false,
        "enabled":  false,
        "legacy":  false,
        "seasonal_variant":  true,
        "canonical_id":  "lijiang-tower",
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "halloween-hollywood",
        "name_en":  "Hollywood (Halloween)",
        "name_ru":  "Голливуд (Хэллоуин)",
        "mode":  "hybrid",
        "category":  "seasonal",
        "voting_mode_group":  "payload",
        "game_modes":  [
                           "hybrid"
                       ],
        "preview_path":  null,
        "asset_source_url":  null,
        "competitive_eligible":  false,
        "six_vs_six_eligible":  false,
        "enabled":  false,
        "legacy":  false,
        "seasonal_variant":  true,
        "canonical_id":  "hollywood",
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    },
    {
        "id":  "halloween-chateau-guillard",
        "name_en":  "Château Guillard (Halloween)",
        "name_ru":  "Шато-Гийяр (Хэллоуин)",
        "mode":  "deathmatch",
        "category":  "seasonal",
        "voting_mode_group":  "deathmatch",
        "game_modes":  [
                           "deathmatch"
                       ],
        "preview_path":  null,
        "asset_source_url":  null,
        "competitive_eligible":  false,
        "six_vs_six_eligible":  false,
        "enabled":  false,
        "legacy":  false,
        "seasonal_variant":  true,
        "canonical_id":  "chateau-guillard",
        "new_map":  false,
        "reworked_map":  false,
        "source_url":  "https://overwatch.blizzard.com/en-us/news/patch-notes/"
    }
]
'::jsonb) as x(id text,name_en text,name_ru text,mode text,category text,canonical_id text,voting_mode_group text,preview_path text,asset_source_url text,competitive_eligible boolean,six_vs_six_eligible boolean,enabled boolean,legacy boolean,seasonal_variant boolean,new_map boolean,reworked_map boolean)) insert into public.map_catalog(id,name_en,name_ru,mode,category,canonical_id,image_url,voting_mode_group,asset_source_url,competitive_eligible,six_vs_six_eligible,legacy,seasonal_variant,new_map,reworked_map) select id,name_en,name_ru,mode,category,canonical_id,preview_path,voting_mode_group,asset_source_url,competitive_eligible,six_vs_six_eligible,legacy,seasonal_variant,new_map,reworked_map from source on conflict(id) do update set name_en=excluded.name_en,name_ru=excluded.name_ru,mode=excluded.mode,category=excluded.category,canonical_id=excluded.canonical_id,image_url=excluded.image_url,voting_mode_group=excluded.voting_mode_group,asset_source_url=excluded.asset_source_url,competitive_eligible=excluded.competitive_eligible,six_vs_six_eligible=excluded.six_vs_six_eligible,legacy=excluded.legacy,seasonal_variant=excluded.seasonal_variant,new_map=excluded.new_map,reworked_map=excluded.reworked_map;

-- Database/migrations/009_competitive_draft.sql
-- Apply after 008_catalog.sql. All existing sessions, players, votes and matches survive.
create table if not exists public.competitive_drafts (
 session_id uuid primary key references public.sessions(id) on delete cascade,
 match_number int not null, phase text not null default 'Waiting' check (phase in
 ('Waiting','MapVoting','MapResolving','MapResult','PreferredHeroSelection','HeroBanVoting','HeroBanResolving','HeroBanResult','DraftCompleted','Cancelled')),
 workflow boolean not null default true, phase_version int not null default 0,
 deadline timestamptz, paused_remaining int, state jsonb not null default '{}'::jsonb,
 settings jsonb not null default '{"mapSeconds":20,"preferredSeconds":5,"heroSeconds":15,"resultSeconds":5,"landslideThreshold":7,"preferredPenalty":5,"lobbyBan":true,"recentMapExclusion":true,"recentFallback":"error","mapPreferenceWeighting":true}'::jsonb,
 created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create table if not exists public.competitive_ballots (
 session_id uuid not null references public.sessions(id) on delete cascade,
 match_number int not null, phase text not null check(phase in ('MapVoting','HeroBanVoting')),
 player_id uuid not null references public.players(id) on delete cascade,
 picks text[] not null default '{}', ready boolean not null default false,
 updated_at timestamptz not null default now(),
 primary key(session_id,match_number,phase,player_id)
);
create table if not exists public.competitive_preferences (
 session_id uuid not null references public.sessions(id) on delete cascade,
 match_number int not null, player_id uuid not null references public.players(id) on delete cascade,
 hero_id text references public.hero_catalog(id), ready boolean not null default false,
 primary key(session_id,match_number,player_id)
);
create table if not exists public.player_hero_roster (
 player_id uuid not null references public.players(id) on delete cascade,
 role text not null check(role in ('Tank','Damage','Support')),
 heroes text[] not null default '{}',
 primary key(player_id,role)
);
alter table public.players add column if not exists assigned_role text check(assigned_role in ('Tank','Damage','Support'));
create table if not exists public.match_participants (
 match_id uuid not null references public.matches(id) on delete cascade,
 player_id uuid not null references public.players(id) on delete cascade,
 primary key(match_id,player_id)
);
create table if not exists public.player_map_priority (
 player_id uuid not null references public.players(id) on delete cascade,
 map_id text not null references public.map_catalog(id),
 priority int not null default 0,
 primary key(player_id,map_id)
);
create index if not exists matches_recent_map_idx on public.matches(session_id,created_at desc);
create index if not exists competitive_ballots_phase_idx on public.competitive_ballots(session_id,match_number,phase);
alter table public.competitive_drafts enable row level security;
alter table public.competitive_ballots enable row level security;
alter table public.competitive_preferences enable row level security;
alter table public.player_hero_roster enable row level security;
alter table public.match_participants enable row level security;
alter table public.player_map_priority enable row level security;
create policy competitive_drafts_read on public.competitive_drafts for select using (public.is_session_admin(session_id) or public.is_session_member(session_id));
create policy competitive_ballots_admin on public.competitive_ballots for select using (public.is_session_admin(session_id));
create policy competitive_preferences_team on public.competitive_preferences for select using (
 public.is_session_admin(session_id) or exists(select 1 from public.players self join public.players other on other.session_id=self.session_id and other.side=self.side
 where self.auth_id=auth.uid() and self.session_id=competitive_preferences.session_id and self.approved and self.removed_at is null and other.id=competitive_preferences.player_id));
create policy player_hero_roster_own on public.player_hero_roster for select using (exists(select 1 from public.players where id=player_id and auth_id=auth.uid()));
create policy match_participants_admin on public.match_participants for select using (exists(select 1 from public.matches m where m.id=match_id and public.is_session_admin(m.session_id)));
create policy player_map_priority_own on public.player_map_priority for select using (exists(select 1 from public.players where id=player_id and auth_id=auth.uid()));
do $$ begin alter publication supabase_realtime add table public.competitive_drafts; exception when duplicate_object then null; end $$;

create or replace function public.competitive_duration(p_settings jsonb,p_key text,p_default int) returns int
language sql immutable as $$ select greatest(5,least(300,coalesce((p_settings->>p_key)::int,p_default))) $$;

create or replace function public.competitive_id_enabled(p_settings jsonb,p_kind text,p_id text) returns boolean
language sql immutable as $$ select not coalesce(p_settings->(case when p_kind='map' then 'disabledMaps' else 'disabledHeroes' end) @> jsonb_build_array(p_id),false) $$;

-- Uses an exponential race (weight = 1 + priority/5) to approximate Blizzard's undisclosed preference weighting.
create or replace function public.competitive_map_candidates(p_session uuid,p_settings jsonb)
returns jsonb language plpgsql security definer set search_path=public as $$
declare v_recent text[]; v_pool text[]; v_candidates text[]:='{}'; v_groups text[]:='{}'; v_pick record; v_fallback boolean:=false;
begin
 if coalesce((p_settings->>'recentMapExclusion')::boolean,true) then
  select array_agg(distinct map_id) into v_recent from (
   select m.map_id from public.match_participants mp join public.matches m on m.id=mp.match_id
   join public.players p on p.id=mp.player_id where p.session_id=p_session and p.approved and p.removed_at is null
   and m.created_at>=clock_timestamp()-interval '2 hours' and m.map_id is not null
   and m.id in (select m2.id from public.match_participants mp2 join public.matches m2 on m2.id=mp2.match_id
    where mp2.player_id=p.id and m2.created_at>=clock_timestamp()-interval '2 hours'
    order by m2.created_at desc limit 2)
  ) q;
 end if;
 select array_agg(id) into v_pool from public.map_catalog
 where enabled and competitive_eligible and six_vs_six_eligible and not seasonal_variant and not legacy
 and public.competitive_id_enabled(p_settings,'map',id)
 and (v_recent is null or id<>all(v_recent));
 if coalesce(cardinality(v_pool),0)<3 or (select count(distinct coalesce(voting_mode_group,mode)) from public.map_catalog where id=any(v_pool))<2 then
  if coalesce(p_settings->>'recentFallback','error')<>'relax_recent' then
   raise exception 'Недостаточно карт после исключения недавних. Выберите fallback relax_recent или включите карты.';
  end if;
  v_fallback:=true;
  select array_agg(id) into v_pool from public.map_catalog
   where enabled and competitive_eligible and six_vs_six_eligible and not seasonal_variant and not legacy
   and public.competitive_id_enabled(p_settings,'map',id);
 end if;
 if coalesce(cardinality(v_pool),0)<3 or (select count(distinct coalesce(voting_mode_group,mode)) from public.map_catalog where id=any(v_pool))<2 then
  raise exception 'Для голосования нужны три карты хотя бы из двух групп режимов';
 end if;
 for v_pick in
  select m.id,coalesce(m.voting_mode_group,m.mode) grp from public.map_catalog m
  where m.id=any(v_pool)
  order by -ln(greatest(random(),0.000000001))/(1.0+case when coalesce((p_settings->>'mapPreferenceWeighting')::boolean,true)
   then coalesce((select sum(mp.priority) from public.player_map_priority mp join public.players p on p.id=mp.player_id
    where p.session_id=p_session and p.approved and p.removed_at is null and mp.map_id=m.id),0)/5.0 else 0 end)
 loop
  if cardinality(v_candidates)<2 and v_pick.grp=any(v_groups) then continue; end if;
  v_candidates:=array_append(v_candidates,v_pick.id); v_groups:=array_append(v_groups,v_pick.grp);
  exit when cardinality(v_candidates)=3;
 end loop;
 if cardinality(v_candidates)<3 then
  select array_agg(id) into v_candidates from (
   select id from public.map_catalog where id=any(v_pool)
   order by case when id=any(v_candidates) then 0 else 1 end,random() limit 3
  ) x;
 end if;
 return jsonb_build_object('candidates',to_jsonb(v_candidates),'recentFallbackApplied',v_fallback,
  'randomEnabled',exists(select 1 from public.map_catalog where enabled and competitive_eligible and six_vs_six_eligible
   and not seasonal_variant and not legacy and id<>all(v_candidates) and public.competitive_id_enabled(p_settings,'map',id)));
end $$;

create or replace function public.start_competitive_draft(p_session uuid,p_workflow boolean default true,p_start text default 'MapVoting')
returns public.competitive_drafts language plpgsql security definer set search_path=public as $$
declare s public.sessions; d public.competitive_drafts; v_state jsonb; v_phase text;
begin
 select * into s from public.sessions where id=p_session and admin_id=auth.uid() and active for update;
 if not found then raise exception 'Сессия недоступна'; end if;
 if p_start not in ('MapVoting','PreferredHeroSelection','HeroBanVoting') then raise exception 'Недопустимая фаза'; end if;
 select * into d from public.competitive_drafts where session_id=p_session for update;
 if found and d.match_number=s.match_number and d.phase not in ('Waiting','Cancelled','DraftCompleted') then raise exception 'Драфт уже запущен'; end if;
 if found and d.match_number=s.match_number and d.phase='DraftCompleted' and p_workflow then
  raise exception 'Сначала перейдите к следующему матчу';
 end if;
 v_phase:=p_start;
 v_state:=case when found and d.match_number=s.match_number and p_start='HeroBanVoting' then d.state else '{}'::jsonb end;
 if v_phase='MapVoting' then v_state:=public.competitive_map_candidates(p_session,coalesce(d.settings,'{}'::jsonb)); end if;
 insert into public.competitive_drafts(session_id,match_number,phase,workflow,phase_version,deadline,paused_remaining,state)
 values(p_session,s.match_number,v_phase,p_workflow,coalesce(d.phase_version,0)+1,
 clock_timestamp()+make_interval(secs=>case v_phase when 'MapVoting' then public.competitive_duration(coalesce(d.settings,'{}'::jsonb),'mapSeconds',20)
 when 'PreferredHeroSelection' then public.competitive_duration(coalesce(d.settings,'{}'::jsonb),'preferredSeconds',5)
 else public.competitive_duration(coalesce(d.settings,'{}'::jsonb),'heroSeconds',15) end),null,v_state)
 on conflict(session_id) do update set match_number=excluded.match_number,phase=excluded.phase,workflow=excluded.workflow,
 phase_version=excluded.phase_version,deadline=excluded.deadline,paused_remaining=null,state=excluded.state,updated_at=clock_timestamp()
 returning * into d;
 insert into public.action_history(session_id,actor_id,action,payload) values(p_session,auth.uid(),'start_competitive_draft',jsonb_build_object('phase',v_phase,'workflow',p_workflow));
 return d;
end $$;

create or replace function public.submit_competitive_ballot(p_session uuid,p_picks text[],p_ready boolean default false)
returns void language plpgsql security definer set search_path=public as $$
declare d public.competitive_drafts; p public.players; v_pick text;
begin
 select * into d from public.competitive_drafts where session_id=p_session for update;
 if not found or d.phase not in ('MapVoting','HeroBanVoting') or d.deadline is null or d.deadline<=clock_timestamp() then raise exception 'Голосование закрыто'; end if;
 select * into p from public.players where session_id=p_session and auth_id=auth.uid() and approved and removed_at is null;
 if not found then raise exception 'Участник недоступен'; end if;
 if exists(select 1 from public.competitive_ballots where session_id=p_session and match_number=d.match_number and phase=d.phase and player_id=p.id and ready) then
  raise exception 'Голос уже подтверждён'; end if;
 if cardinality(p_picks)<> (select count(distinct x) from unnest(p_picks) x) then raise exception 'Повтор в бюллетене'; end if;
 if d.phase='MapVoting' then
  if cardinality(p_picks)>1 then raise exception 'Выберите один вариант'; end if;
  foreach v_pick in array p_picks loop
   if v_pick<>'random' and v_pick<>all(array(select jsonb_array_elements_text(d.state->'candidates'))) then raise exception 'Карта недоступна'; end if;
   if v_pick='random' and not coalesce((d.state->>'randomEnabled')::boolean,false) then raise exception 'Случайная карта недоступна'; end if;
  end loop;
 else
  if cardinality(p_picks)>3 then raise exception 'Не более трёх героев'; end if;
  foreach v_pick in array p_picks loop
   if not exists(select 1 from public.hero_catalog where id=v_pick and enabled and competitive_eligible)
    or not public.competitive_id_enabled(d.settings,'hero',v_pick) then raise exception 'Герой недоступен'; end if;
  end loop;
 end if;
 insert into public.competitive_ballots(session_id,match_number,phase,player_id,picks,ready)
 values(p_session,d.match_number,d.phase,p.id,p_picks,p_ready)
 on conflict(session_id,match_number,phase,player_id) do update set picks=excluded.picks,ready=excluded.ready,updated_at=clock_timestamp();
end $$;

create or replace function public.set_competitive_preferred(p_session uuid,p_hero text,p_ready boolean default false)
returns void language plpgsql security definer set search_path=public as $$
declare d public.competitive_drafts; p public.players;
begin
 select * into d from public.competitive_drafts where session_id=p_session for update;
 if not found or d.phase<>'PreferredHeroSelection' or d.deadline is null or d.deadline<=clock_timestamp() then raise exception 'Выбор героя закрыт'; end if;
 select * into p from public.players where session_id=p_session and auth_id=auth.uid() and approved and removed_at is null;
 if not found then raise exception 'Участник недоступен'; end if;
 if p_hero is not null and (not exists(select 1 from public.hero_catalog where id=p_hero and enabled and competitive_eligible
  and (p.assigned_role is null or role=p.assigned_role)) or not public.competitive_id_enabled(d.settings,'hero',p_hero)) then raise exception 'Герой недоступен'; end if;
 insert into public.competitive_preferences(session_id,match_number,player_id,hero_id,ready)
 values(p_session,d.match_number,p.id,p_hero,p_ready)
 on conflict(session_id,match_number,player_id) do update set hero_id=excluded.hero_id,ready=excluded.ready;
end $$;

create or replace function public.set_player_hero_roster(p_player uuid,p_role text,p_heroes text[]) returns void
language plpgsql security definer set search_path=public as $$
begin
 if not exists(select 1 from public.players where id=p_player and auth_id=auth.uid() and removed_at is null) then raise exception 'Профиль недоступен'; end if;
 if p_role not in ('Tank','Damage','Support') or cardinality(p_heroes)>3 or cardinality(p_heroes)<>(select count(distinct x) from unnest(p_heroes) x) then raise exception 'Неверный список героев'; end if;
 if exists(select 1 from unnest(p_heroes) x where not exists(select 1 from public.hero_catalog h where h.id=x and h.role=p_role)) then raise exception 'Неверная роль героя'; end if;
 insert into public.player_hero_roster(player_id,role,heroes) values(p_player,p_role,p_heroes)
 on conflict(player_id,role) do update set heroes=excluded.heroes;
end $$;

create or replace function public.touch_competitive_player(p_session uuid) returns void
language plpgsql security definer set search_path=public as $$
begin
 update public.players set last_seen=clock_timestamp() where session_id=p_session and auth_id=auth.uid()
  and approved and removed_at is null;
 if not found then raise exception 'Участник недоступен'; end if;
end $$;

-- Return only aggregate map totals and allied hero ballots. Enemy ballots never enter player payloads.
create or replace function public.competitive_snapshot(p_session uuid) returns jsonb
language plpgsql stable security definer set search_path=public as $$
declare d public.competitive_drafts; p public.players; v_map jsonb; v_allied jsonb; v_preferred jsonb; v_ready int; v_own jsonb;
begin
 select * into d from public.competitive_drafts where session_id=p_session;
 if not found then return null; end if;
 select * into p from public.players where session_id=p_session and auth_id=auth.uid() and approved and removed_at is null;
 if not found and not public.is_session_admin(p_session) then raise exception 'Нет доступа'; end if;
 select coalesce(jsonb_object_agg(option_id,votes),'{}'::jsonb) into v_map from (
  select x.option_id,count(b.player_id) votes from
  (select jsonb_array_elements_text(d.state->'candidates') option_id union all select 'random' where coalesce((d.state->>'randomEnabled')::boolean,false)) x
  left join public.competitive_ballots b on b.session_id=p_session and b.match_number=d.match_number and b.phase='MapVoting' and b.picks[1]=x.option_id
  group by x.option_id) q;
 select coalesce(jsonb_agg(jsonb_build_object('playerId',b.player_id,'nickname',pl.nickname,'picks',b.picks,'ready',b.ready)),'[]'::jsonb) into v_allied
 from public.competitive_ballots b join public.players pl on pl.id=b.player_id
 where b.session_id=p_session and b.match_number=d.match_number and b.phase='HeroBanVoting'
 and (public.is_session_admin(p_session) or pl.side=p.side or d.phase in ('HeroBanResult','DraftCompleted'));
 select coalesce(jsonb_agg(jsonb_build_object('playerId',cp.player_id,'nickname',pl.nickname,'heroId',cp.hero_id,'ready',cp.ready)),'[]'::jsonb) into v_preferred
 from public.competitive_preferences cp join public.players pl on pl.id=cp.player_id
 where cp.session_id=p_session and cp.match_number=d.match_number and (public.is_session_admin(p_session) or pl.side=p.side);
 select count(*) into v_ready from public.competitive_ballots b where b.session_id=p_session and b.match_number=d.match_number and b.phase=d.phase and b.ready;
 select to_jsonb(b) into v_own from public.competitive_ballots b where b.session_id=p_session and b.match_number=d.match_number and b.phase=d.phase and b.player_id=p.id;
 return jsonb_build_object('draft',to_jsonb(d),'mapVotes',v_map,'alliedBallots',v_allied,'alliedPreferred',v_preferred,'readyCount',v_ready,'ownBallot',v_own);
end $$;

revoke all on function public.competitive_map_candidates(uuid,jsonb) from public,anon,authenticated;
revoke all on function public.competitive_duration(jsonb,text,int) from public,anon,authenticated;
revoke all on function public.competitive_id_enabled(jsonb,text,text) from public,anon,authenticated;
revoke all on function public.start_competitive_draft(uuid,boolean,text) from public,anon,authenticated;
revoke all on function public.submit_competitive_ballot(uuid,text[],boolean) from public,anon,authenticated;
revoke all on function public.set_competitive_preferred(uuid,text,boolean) from public,anon,authenticated;
revoke all on function public.set_player_hero_roster(uuid,text,text[]) from public,anon,authenticated;
revoke all on function public.touch_competitive_player(uuid) from public,anon,authenticated;
revoke all on function public.competitive_snapshot(uuid) from public,anon,authenticated;
grant execute on function public.start_competitive_draft(uuid,boolean,text),public.submit_competitive_ballot(uuid,text[],boolean),
 public.set_competitive_preferred(uuid,text,boolean),public.set_player_hero_roster(uuid,text,text[]),
 public.touch_competitive_player(uuid),public.competitive_snapshot(uuid) to authenticated;

-- Database/migrations/010_competitive_resolution.sql
-- Server resolution and scheduler. Requires 009_competitive_draft.sql.
create or replace function public.competitive_weighted_pick(p_counts jsonb,p_roll double precision,p_threshold int default 7)
returns jsonb language plpgsql immutable as $$
declare v_item jsonb; v_total int:=0; v_top int:=0; v_second int:=0; v_cursor int:=0; v_index int:=0;
 v_option text; v_method text;
begin
 if p_roll<0 or p_roll>=1 or jsonb_array_length(p_counts)=0 then raise exception 'Invalid roulette input'; end if;
 for v_item in select value from jsonb_array_elements(p_counts) loop
  if (v_item->>'votes')::int<0 then raise exception 'Negative vote count'; end if;
  v_total:=v_total+(v_item->>'votes')::int;
  if (v_item->>'votes')::int>v_top then v_second:=v_top;v_top:=(v_item->>'votes')::int;
  elsif (v_item->>'votes')::int>v_second then v_second:=(v_item->>'votes')::int; end if;
 end loop;
 if v_total>0 and v_top-v_second>=p_threshold then
  select x->>'id' into v_option from jsonb_array_elements(p_counts) x order by (x->>'votes')::int desc limit 1;
  v_method:='landslide';
 elsif v_total=0 then
  v_index:=floor(p_roll*jsonb_array_length(p_counts))::int;
  v_option:=p_counts->v_index->>'id';v_method:='uniform_abstain';
 else
  for v_item in select value from jsonb_array_elements(p_counts) loop
   v_cursor:=v_cursor+(v_item->>'votes')::int;
   if p_roll*v_total<v_cursor then v_option:=v_item->>'id';exit;end if;
  end loop;
  v_method:='weighted';
 end if;
 return jsonb_build_object('option',v_option,'method',v_method,'total',v_total);
end $$;

create or replace function public.resolve_competitive_map(p_session uuid) returns public.competitive_drafts
language plpgsql security definer set search_path=public as $$
declare d public.competitive_drafts; v_counts jsonb; v_total int;
 v_option text; v_winner text; v_roll double precision; v_hidden_roll double precision; v_decision jsonb; v_method text;
 v_match uuid; v_hidden text[];
begin
 select * into d from public.competitive_drafts where session_id=p_session for update;
 if not found or d.phase<>'MapVoting' then raise exception 'Голосование по картам не активно'; end if;
 if not public.is_session_admin(p_session) and (d.deadline is null or d.deadline>clock_timestamp()) then raise exception 'Время голосования не истекло'; end if;
 select coalesce(jsonb_agg(jsonb_build_object('id',q.id,'votes',q.votes) order by q.ord),'[]'::jsonb) into v_counts
 from (select opt.id,opt.ord,count(b.player_id)::int votes from
  (select value #>> '{}' id,ord from jsonb_array_elements(d.state->'candidates') with ordinality x(value,ord)
   union all select 'random',4 where coalesce((d.state->>'randomEnabled')::boolean,false)) opt
  left join public.competitive_ballots b on b.session_id=p_session and b.match_number=d.match_number
   and b.phase='MapVoting' and b.picks[1]=opt.id
  group by opt.id,opt.ord) q;
 v_roll:=random();
 v_decision:=public.competitive_weighted_pick(v_counts,v_roll,coalesce((d.settings->>'landslideThreshold')::int,7));
 v_option:=v_decision->>'option';v_method:=v_decision->>'method';v_total:=(v_decision->>'total')::int;
 if v_option='random' then
  select array_agg(id) into v_hidden from public.map_catalog
  where enabled and competitive_eligible and six_vs_six_eligible and not seasonal_variant and not legacy
   and id<>all(array(select jsonb_array_elements_text(d.state->'candidates')))
   and public.competitive_id_enabled(d.settings,'map',id);
  if coalesce(cardinality(v_hidden),0)=0 then raise exception 'Нет скрытых карт для Random Map'; end if;
  v_hidden_roll:=random();v_winner:=v_hidden[1+floor(v_hidden_roll*cardinality(v_hidden))::int];
 else v_winner:=v_option; end if;
 if v_winner is null then raise exception 'Не удалось определить карту'; end if;
 insert into public.matches(session_id,number,map_id,map_mode)
 values(p_session,d.match_number,v_winner,(select mode from public.map_catalog where id=v_winner))
 on conflict(session_id,number) do update set map_id=excluded.map_id,map_mode=excluded.map_mode returning id into v_match;
 insert into public.match_participants(match_id,player_id)
 select v_match,id from public.players where session_id=p_session and approved and removed_at is null on conflict do nothing;
 update public.map_catalog set played_count=played_count+1 where id=v_winner;
 insert into public.player_map_priority(player_id,map_id,priority)
 select b.player_id,b.picks[1],1 from public.competitive_ballots b
 where b.session_id=p_session and b.match_number=d.match_number and b.phase='MapVoting'
  and cardinality(b.picks)=1 and b.picks[1] not in ('random',v_winner)
 on conflict(player_id,map_id) do update set priority=least(100,public.player_map_priority.priority+1);
 update public.competitive_drafts set phase='MapResult',phase_version=phase_version+1,
  deadline=clock_timestamp()+make_interval(secs=>public.competitive_duration(d.settings,'resultSeconds',5)),paused_remaining=null,
  state=d.state||jsonb_build_object('mapCounts',v_counts,'mapTotal',v_total,'mapOption',v_option,'mapWinner',v_winner,
    'mapMethod',v_method,'mapRoll',v_roll,'hiddenRoll',v_hidden_roll,'mapResolvedAt',clock_timestamp()),updated_at=clock_timestamp()
 where session_id=p_session returning * into d;
 insert into public.action_history(session_id,action,payload) values(p_session,'competitive_map_result',jsonb_build_object('map',v_winner,'method',v_method,'roll',v_roll));
 return d;
end $$;

create or replace function public.resolve_competitive_hero(p_session uuid) returns public.competitive_drafts
language plpgsql security definer set search_path=public as $$
declare d public.competitive_drafts; v_first public.team_side; v_other public.team_side; v_order public.team_side[];
 v_side public.team_side; v_candidate record; v_slot int; v_bans text[]:='{}'; v_blue text[]:='{}'; v_red text[]:='{}';
 v_role_count int; v_standard jsonb:='[]'::jsonb; v_lobby jsonb:='null'::jsonb; v_penalty int;
 v_match uuid;
begin
 select * into d from public.competitive_drafts where session_id=p_session for update;
 if not found or d.phase<>'HeroBanVoting' then raise exception 'Голосование по героям не активно'; end if;
 if not public.is_session_admin(p_session) and (d.deadline is null or d.deadline>clock_timestamp()) then raise exception 'Время голосования не истекло'; end if;
 v_penalty:=coalesce((d.settings->>'preferredPenalty')::int,5);
 create temp table if not exists ow_competitive_scores (
  side public.team_side,hero_id text,role text,positive int,positive_voters int,unique_voters int,
  effective int, tie_roll double precision) on commit drop;
 truncate ow_competitive_scores;
 insert into ow_competitive_scores(side,hero_id,role,positive,positive_voters,unique_voters,effective,tie_roll)
 with positive as (
  select p.side,x.hero_id,sum(case x.ord when 1 then 7 when 2 then 5 else 3 end)::int score,
   count(distinct b.player_id)::int positive_voters
  from public.competitive_ballots b join public.players p on p.id=b.player_id
  cross join lateral unnest(b.picks) with ordinality x(hero_id,ord)
  where b.session_id=p_session and b.match_number=d.match_number and b.phase='HeroBanVoting'
  group by p.side,x.hero_id
 ), unique_lobby as (
  select hero_id,sum(positive_voters)::int voters from positive group by hero_id
 ), preferred as (
  select p.side,cp.hero_id,count(*)::int choices from public.competitive_preferences cp
  join public.players p on p.id=cp.player_id where cp.session_id=p_session and cp.match_number=d.match_number
  and cp.hero_id is not null group by p.side,cp.hero_id
 )
 select pos.side,pos.hero_id,h.role,pos.score,pos.positive_voters,u.voters,
  pos.score-coalesce(pref.choices,0)*v_penalty,random()
 from positive pos join public.hero_catalog h on h.id=pos.hero_id and h.enabled and h.competitive_eligible
  and public.competitive_id_enabled(d.settings,'hero',h.id)
 join unique_lobby u on u.hero_id=pos.hero_id
 left join preferred pref on pref.side=pos.side and pref.hero_id=pos.hero_id;
 select side into v_first from (
  select side,max(effective) score from ow_competitive_scores group by side
  order by score desc,random() limit 1) q;
 if v_first is null then v_first:='blue'; end if;
 v_other:=case when v_first='blue' then 'red'::public.team_side else 'blue'::public.team_side end;
 v_order:=array[v_first,v_other,v_other,v_first];
 for v_slot in 1..4 loop
  v_side:=v_order[v_slot];
  select sc.* into v_candidate from ow_competitive_scores sc
  where sc.side=v_side and sc.hero_id<>all(v_bans)
   and (select count(*) from unnest(v_bans) banned join public.hero_catalog h on h.id=banned where h.role=sc.role)<2
  order by sc.effective desc,sc.unique_voters desc,sc.tie_roll desc limit 1;
  if found then
   v_bans:=array_append(v_bans,v_candidate.hero_id);
   if v_side='blue' then v_blue:=array_append(v_blue,v_candidate.hero_id); else v_red:=array_append(v_red,v_candidate.hero_id); end if;
   v_standard:=v_standard||jsonb_build_array(jsonb_build_object('slot',v_slot,'side',v_side,'heroId',v_candidate.hero_id,
    'effectiveScore',v_candidate.effective,'positiveScore',v_candidate.positive));
  else
   v_standard:=v_standard||jsonb_build_array(jsonb_build_object('slot',v_slot,'side',v_side,'heroId',null));
  end if;
 end loop;
 if coalesce((d.settings->>'lobbyBan')::boolean,true) then
  select sc.hero_id,sum(sc.effective)::int combined_effective,sum(sc.positive)::int combined_positive,
   max(sc.unique_voters)::int unique_voters into v_candidate
  from ow_competitive_scores sc where sc.hero_id<>all(v_bans)
  group by sc.hero_id having count(distinct sc.side)=2 and sum(sc.effective)>=10
  order by combined_effective desc,unique_voters desc,random() limit 1;
  if found then
   v_bans:=array_append(v_bans,v_candidate.hero_id);
   v_lobby:=jsonb_build_object('heroId',v_candidate.hero_id,'effectiveScore',v_candidate.combined_effective,
    'positiveScore',v_candidate.combined_positive);
  end if;
 end if;
 insert into public.matches(session_id,number,blue_bans,red_bans,global_bans)
 values(p_session,d.match_number,v_blue,v_red,v_bans)
 on conflict(session_id,number) do update set blue_bans=excluded.blue_bans,red_bans=excluded.red_bans,global_bans=excluded.global_bans
 returning id into v_match;
 insert into public.match_participants(match_id,player_id) select v_match,id from public.players
 where session_id=p_session and approved and removed_at is null on conflict do nothing;
 update public.hero_catalog set ban_count=ban_count+1 where id=any(v_bans);
 update public.competitive_drafts set phase='HeroBanResult',phase_version=phase_version+1,
  deadline=clock_timestamp()+make_interval(secs=>public.competitive_duration(d.settings,'resultSeconds',5)),paused_remaining=null,
  state=d.state||jsonb_build_object('heroBans',v_standard,'lobbyBan',v_lobby,'firstTeam',v_first,
   'globalBans',to_jsonb(v_bans),'heroResolvedAt',clock_timestamp()),updated_at=clock_timestamp()
 where session_id=p_session returning * into d;
 insert into public.action_history(session_id,action,payload) values(p_session,'competitive_hero_result',jsonb_build_object('bans',v_bans));
 return d;
end $$;

create or replace function public.advance_competitive_draft(p_session uuid,p_force boolean default false)
returns public.competitive_drafts language plpgsql security definer set search_path=public as $$
declare d public.competitive_drafts; v_ready int; v_players int; v_map jsonb;
begin
 select * into d from public.competitive_drafts where session_id=p_session for update;
 if not found then raise exception 'Драфт не найден'; end if;
 if p_force and not public.is_session_admin(p_session) then raise exception 'Только администратор может пропустить фазу'; end if;
 if d.deadline is null then return d; end if;
 if not p_force and d.deadline>clock_timestamp() then
  if d.phase in ('MapVoting','HeroBanVoting') then
   select count(*) into v_players from public.players where session_id=p_session and approved and removed_at is null;
   select count(*) into v_ready from public.competitive_ballots where session_id=p_session and match_number=d.match_number and phase=d.phase and ready;
  elsif d.phase='PreferredHeroSelection' then
   select count(*) into v_players from public.players where session_id=p_session and approved and removed_at is null;
   select count(*) into v_ready from public.competitive_preferences where session_id=p_session and match_number=d.match_number and ready;
  end if;
  if v_players=0 or v_ready<v_players then return d; end if;
 end if;
 case d.phase
 when 'MapVoting' then return public.resolve_competitive_map(p_session);
 when 'MapResult' then
  if d.workflow then
   update public.competitive_drafts set phase='PreferredHeroSelection',phase_version=phase_version+1,
    deadline=clock_timestamp()+make_interval(secs=>public.competitive_duration(d.settings,'preferredSeconds',5)),updated_at=clock_timestamp()
    where session_id=p_session returning * into d;
   insert into public.competitive_preferences(session_id,match_number,player_id,hero_id)
   select p_session,d.match_number,p.id,r.heroes[1] from public.players p
   join public.player_hero_roster r on r.player_id=p.id and r.role=p.assigned_role
   where p.session_id=p_session and p.approved and p.removed_at is null and cardinality(r.heroes)>0
   on conflict(session_id,match_number,player_id) do nothing;
  else
   update public.competitive_drafts set phase='DraftCompleted',phase_version=phase_version+1,deadline=null,updated_at=clock_timestamp()
    where session_id=p_session returning * into d;
  end if;
 when 'PreferredHeroSelection' then
  update public.competitive_drafts set phase='HeroBanVoting',phase_version=phase_version+1,
   deadline=clock_timestamp()+make_interval(secs=>public.competitive_duration(d.settings,'heroSeconds',15)),updated_at=clock_timestamp()
   where session_id=p_session returning * into d;
 when 'HeroBanVoting' then return public.resolve_competitive_hero(p_session);
 when 'HeroBanResult' then
  update public.competitive_drafts set phase='DraftCompleted',phase_version=phase_version+1,deadline=null,updated_at=clock_timestamp()
   where session_id=p_session returning * into d;
 else return d;
 end case;
 return d;
end $$;

create or replace function public.control_competitive_draft(p_session uuid,p_action text,p_amount int default 0,p_value text default null)
returns public.competitive_drafts language plpgsql security definer set search_path=public as $$
declare d public.competitive_drafts; v_state jsonb; v_old text; v_bans jsonb; v_standard jsonb;
 v_side text; v_blue text[]; v_red text[]; v_global text[]; v_role text; v_role_count int;
begin
 select * into d from public.competitive_drafts where session_id=p_session for update;
 if not found or not public.is_session_admin(p_session) then raise exception 'Нет доступа'; end if;
 case p_action
 when 'pause' then
  if d.deadline is not null then update public.competitive_drafts set paused_remaining=greatest(0,ceil(extract(epoch from d.deadline-clock_timestamp()))::int),deadline=null where session_id=p_session returning * into d; end if;
 when 'resume' then
  if d.paused_remaining is not null then update public.competitive_drafts set deadline=clock_timestamp()+make_interval(secs=>d.paused_remaining),paused_remaining=null where session_id=p_session returning * into d; end if;
 when 'extend' then
  if p_amount between -300 and 300 and p_amount<>0 then
   update public.competitive_drafts set deadline=case when deadline is null then null else greatest(clock_timestamp(),deadline+make_interval(secs=>p_amount)) end,
    paused_remaining=case when paused_remaining is null then null else greatest(0,paused_remaining+p_amount) end where session_id=p_session returning * into d;
  end if;
 when 'skip' then
  if d.deadline is null then update public.competitive_drafts set deadline=clock_timestamp() where session_id=p_session; end if;
  return public.advance_competitive_draft(p_session,true);
 when 'restart' then
  if d.phase not in ('MapVoting','PreferredHeroSelection','HeroBanVoting') then raise exception 'Эту фазу нельзя перезапустить'; end if;
  delete from public.competitive_ballots where session_id=p_session and match_number=d.match_number and phase=d.phase;
  if d.phase='PreferredHeroSelection' then delete from public.competitive_preferences where session_id=p_session and match_number=d.match_number; end if;
  if d.phase='MapVoting' then v_state:=public.competitive_map_candidates(p_session,d.settings);
  else v_state:=d.state; end if;
  update public.competitive_drafts set state=v_state,phase_version=phase_version+1,paused_remaining=null,
   deadline=clock_timestamp()+make_interval(secs=>case d.phase when 'MapVoting' then public.competitive_duration(d.settings,'mapSeconds',20)
    when 'PreferredHeroSelection' then public.competitive_duration(d.settings,'preferredSeconds',5)
    else public.competitive_duration(d.settings,'heroSeconds',15) end) where session_id=p_session returning * into d;
 when 'cancel' then
  update public.competitive_drafts set phase='Cancelled',phase_version=phase_version+1,deadline=null,paused_remaining=null where session_id=p_session returning * into d;
 when 'map_override' then
  if d.phase not in ('MapResult','PreferredHeroSelection','HeroBanVoting','HeroBanResult','DraftCompleted') then raise exception 'Сначала определите карту'; end if;
  if not exists(select 1 from public.map_catalog where id=p_value and enabled and competitive_eligible) then raise exception 'Карта недоступна'; end if;
  v_old:=d.state->>'mapWinner';
  update public.matches set map_id=p_value,map_mode=(select mode from public.map_catalog where id=p_value) where session_id=p_session and number=d.match_number;
  if v_old is distinct from p_value then
   update public.map_catalog set played_count=greatest(0,played_count-1) where id=v_old;
   update public.map_catalog set played_count=played_count+1 where id=p_value;
  end if;
  update public.competitive_drafts set state=state||jsonb_build_object('mapWinner',p_value,'mapMethod','admin_override') where session_id=p_session returning * into d;
 when 'hero_override' then
  if d.phase not in ('HeroBanResult','DraftCompleted') or p_amount not between 1 and 5 then raise exception 'Баны ещё не определены'; end if;
  if p_value is not null and not exists(select 1 from public.hero_catalog where id=p_value and enabled and competitive_eligible) then raise exception 'Герой недоступен'; end if;
  v_standard:=d.state->'heroBans';
  if p_amount<=4 then
   v_old:=v_standard->(p_amount-1)->>'heroId';
   v_side:=v_standard->(p_amount-1)->>'side';
  else v_old:=d.state->'lobbyBan'->>'heroId'; end if;
  if p_value is not null and p_value is distinct from v_old and
   exists(select 1 from jsonb_array_elements_text(d.state->'globalBans') x where x=p_value) then raise exception 'Герой уже забанен'; end if;
  if p_amount<=4 and p_value is not null then
   select role into v_role from public.hero_catalog where id=p_value;
   select count(*) into v_role_count from jsonb_array_elements(v_standard) x join public.hero_catalog h on h.id=x->>'heroId'
    where h.role=v_role and (x->>'slot')::int<>p_amount;
   if v_role_count>=2 then raise exception 'Лимит стандартных банов для роли достигнут'; end if;
   v_standard:=jsonb_set(v_standard,array[(p_amount-1)::text,'heroId'],to_jsonb(p_value));
  elsif p_amount<=4 then
   v_standard:=jsonb_set(v_standard,array[(p_amount-1)::text,'heroId'],'null'::jsonb);
  end if;
  if p_amount=5 then
   v_state:=d.state||jsonb_build_object('lobbyBan',case when p_value is null then 'null'::jsonb else jsonb_build_object('heroId',p_value,'manual',true) end);
  else v_state:=d.state||jsonb_build_object('heroBans',v_standard); end if;
  select array_agg(x->>'heroId') filter(where x->>'heroId' is not null and x->>'side'='blue'),
   array_agg(x->>'heroId') filter(where x->>'heroId' is not null and x->>'side'='red') into v_blue,v_red
  from jsonb_array_elements(v_state->'heroBans') x;
  select array_agg(id) into v_global from (
   select x->>'heroId' id from jsonb_array_elements(v_state->'heroBans') x where x->>'heroId' is not null
   union all select v_state->'lobbyBan'->>'heroId' where v_state->'lobbyBan'->>'heroId' is not null
  ) q;
  v_state:=v_state||jsonb_build_object('globalBans',to_jsonb(coalesce(v_global,'{}'::text[])));
  update public.matches set blue_bans=coalesce(v_blue,'{}'),red_bans=coalesce(v_red,'{}'),global_bans=coalesce(v_global,'{}')
   where session_id=p_session and number=d.match_number;
  if v_old is distinct from p_value then
   update public.hero_catalog set ban_count=greatest(0,ban_count-1) where id=v_old;
   update public.hero_catalog set ban_count=ban_count+1 where id=p_value;
  end if;
  update public.competitive_drafts set state=v_state where session_id=p_session returning * into d;
 else raise exception 'Неизвестная команда';
 end case;
 insert into public.action_history(session_id,actor_id,action,payload) values(p_session,auth.uid(),'competitive_control',jsonb_build_object('action',p_action,'amount',p_amount,'value',p_value));
 return d;
end $$;

create or replace function public.set_competitive_settings(p_session uuid,p_settings jsonb) returns public.competitive_drafts
language plpgsql security definer set search_path=public as $$
declare d public.competitive_drafts;
begin
 if not public.is_session_admin(p_session) then raise exception 'Нет доступа'; end if;
 if not (p_settings ?| array['mapSeconds','preferredSeconds','heroSeconds','resultSeconds','landslideThreshold','preferredPenalty','lobbyBan','recentMapExclusion','recentFallback','mapPreferenceWeighting']) then raise exception 'Нет допустимых настроек'; end if;
 insert into public.competitive_drafts(session_id,match_number,settings)
 select id,match_number,p_settings from public.sessions where id=p_session
 on conflict(session_id) do update set settings=public.competitive_drafts.settings||excluded.settings,updated_at=clock_timestamp()
 returning * into d;
 return d;
end $$;

create or replace function public.set_competitive_catalog_enabled(p_session uuid,p_kind text,p_id text,p_enabled boolean)
returns public.competitive_drafts language plpgsql security definer set search_path=public as $$
declare d public.competitive_drafts; s public.sessions; v_key text; v_ids text[]; v_disabled jsonb;
begin
 select * into s from public.sessions where id=p_session and admin_id=auth.uid() and active for update;
 if not found then raise exception 'Нет доступа'; end if;
 select * into d from public.competitive_drafts where session_id=p_session for update;
 if not found then
  insert into public.competitive_drafts(session_id,match_number) values(p_session,s.match_number) returning * into d;
 end if;
 if d.phase not in ('Waiting','DraftCompleted','Cancelled') then raise exception 'Каталог можно менять между драфтами'; end if;
 if p_kind='map' then
  if not exists(select 1 from public.map_catalog where id=p_id) then raise exception 'Карта не найдена'; end if;
  v_ids:=array[p_id];v_key:='disabledMaps';
 elsif p_kind='mode' then
  select array_agg(id) into v_ids from public.map_catalog where mode=p_id;
  if v_ids is null then raise exception 'Режим не найден'; end if;
  v_key:='disabledMaps';
 elsif p_kind='hero' then
  if not exists(select 1 from public.hero_catalog where id=p_id) then raise exception 'Герой не найден'; end if;
  v_ids:=array[p_id];v_key:='disabledHeroes';
 else raise exception 'Неизвестный тип каталога'; end if;
 select coalesce(jsonb_agg(distinct id),'[]'::jsonb) into v_disabled from (
  select jsonb_array_elements_text(coalesce(d.settings->v_key,'[]'::jsonb)) id
  union all select unnest(v_ids) where not p_enabled
 ) q where not (p_enabled and id=any(v_ids));
 update public.competitive_drafts set settings=jsonb_set(settings,array[v_key],v_disabled,true),updated_at=clock_timestamp()
  where session_id=p_session returning * into d;
 return d;
end $$;

create or replace function public.process_expired_phases() returns int
language plpgsql security definer set search_path=public as $$
declare phase_row record; finished int:=0;
begin
 for phase_row in select id,phase from public.sessions where active and phase in ('map_vote','hero_blind')
  and not timer_paused and timer_deadline<=clock_timestamp() loop
  begin
   if phase_row.phase='map_vote' then perform public.finish_map_vote(phase_row.id);
   else perform public.finish_hero_vote(phase_row.id); end if;
   finished:=finished+1;
  exception when others then
   insert into public.action_history(session_id,action,payload) values(phase_row.id,'auto_finalize_error',jsonb_build_object('error',SQLERRM));
  end;
 end loop;
 for phase_row in select d.session_id from public.competitive_drafts d join public.sessions s on s.id=d.session_id
  where s.active and d.deadline is not null and d.phase in ('MapVoting','MapResult','PreferredHeroSelection','HeroBanVoting','HeroBanResult') loop
  begin
   perform public.advance_competitive_draft(phase_row.session_id,false);
   finished:=finished+1;
  exception when others then
   insert into public.action_history(session_id,action,payload) values(phase_row.session_id,'competitive_tick_error',jsonb_build_object('error',SQLERRM));
  end;
 end loop;
 return finished;
end $$;

revoke all on function public.competitive_weighted_pick(jsonb,double precision,int),public.resolve_competitive_map(uuid),public.resolve_competitive_hero(uuid),public.advance_competitive_draft(uuid,boolean),
 public.process_expired_phases() from public,anon,authenticated;
revoke all on function public.control_competitive_draft(uuid,text,int,text),public.set_competitive_settings(uuid,jsonb),
 public.set_competitive_catalog_enabled(uuid,text,text,boolean) from public,anon,authenticated;
grant execute on function public.control_competitive_draft(uuid,text,int,text),public.set_competitive_settings(uuid,jsonb),
 public.set_competitive_catalog_enabled(uuid,text,text,boolean) to authenticated;

commit;