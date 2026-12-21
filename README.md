# OW Mix Manager

OW Mix Manager includes a Windows administrator app (.NET 8 WPF), a React player site, and a Supabase backend. The main **Start Draft** action runs map voting, map reveal, preferred hero selection, hero ban voting, ban reveal, and the final match screen. Separate map-only and ban-only actions remain available.

## Live links

- Player site: https://likeiwari.github.io/owmix/
- Repository: https://github.com/likeiwari/owmix
- Backend: the existing Supabase project configured in the app.

## Database

The existing production database has already received `Database/upgrade_competitive.sql`. It applies migrations 008–010 in one transaction:

1. `008_catalog.sql`: 55 heroes and 65 maps, preserving existing enabled flags and statistics.
2. `009_competitive_draft.sql`: draft tables, RLS, profiles, and vote submission functions.
3. `010_competitive_resolution.sql`: authoritative results, admin controls, and automatic transitions.

Migration 005 installs the `ow-mix-finalize-expired` `pg_cron` job. Check that it is still active with:

```sql
select jobname, schedule, command from cron.job where jobname = 'ow-mix-finalize-expired';
```

Do not rerun `Database/setup.sql` on an existing database. Existing sessions and match history are preserved.

## Administrator app

Build a self-contained executable on Windows:

```powershell
$env:DOTNET_CLI_HOME = (Get-Location).Path
dotnet publish AdminApp/AdminApp.csproj -c Release -r win-x64 --self-contained true -p:PublishSingleFile=true -p:PublishTrimmed=false -p:IncludeNativeLibrariesForSelfExtract=true -p:DebugType=none -o AdminApp/publish
```

Run `AdminApp/publish/AdminApp.exe`. Sign in with Supabase Auth, create or restore a session, copy the team invitation links, and select **Start Draft**. The Draft, Rules, Catalog, and Session tabs keep frequent actions on the main screen. Session rules and catalog availability are stored in Supabase.

Connection settings are stored in `AdminApp/appsettings.json` or the app's Settings screen. Use `SupabaseUrl`, `SupabaseAnonKey`, and `SiteUrl`. The `sb_secret_...` key must never be embedded in the executable, website, or repository. See `AdminApp/appsettings.example.json`.

## Player site

GitHub Actions builds and deploys the site when `main` changes. For a local build:

```powershell
cd WebApp
npm install
npm run build
```

Vite uses the repository-specific base path and React uses hash routes. Each player opens a team link, enters an in-game name, signs in anonymously, and keeps their player identity after a refresh. The site receives draft updates through Supabase Realtime and polling recovery.

## Rules and checks

- [Official rules, dates, and implementation assumptions](Documentation/CompetitiveDraftRules.md)
- [Catalog validation and missing image report](Documentation/CatalogValidation.md)
- SQL tests: `Tests/competitive_flow.sql`, `Tests/competitive_algorithms.sql`, and `Tests/competitive_security.sql`.

The original repository did not contain cross-session player profiles, team balancing, ranks, or checkout timers. The separate `CustomGameBalancer` application supplies the desktop color and layout reference; this repository does not alter its data or balancing engine.

Hero and map images are local website assets. Review Blizzard image redistribution rights before wider public distribution. Serenza and five seasonal map variants lack verified previews and are excluded from standard voting.
