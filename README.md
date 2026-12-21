# OW Mix Draft

Платформа для проведения миксов Overwatch: WPF-приложение администратора и сайт игроков синхронизируются через Supabase.

## Состав проекта

- `AdminApp` — .NET 8 WPF/MVVM клиент администратора.
- `WebApp` — React, TypeScript, Vite, hash routing и Supabase Realtime.
- `Backend` — Supabase Edge Functions с проверками доступа и RPC.
- `Database` — миграции PostgreSQL, RLS и серверные операции.
- `Shared` — общие игровые каталоги (JSON).
- `Documentation` — установка и запуск.

## Запуск

Создайте проект Supabase, выполните `Database/migrations/001_initial.sql`, `Database/seed_catalog.sql` и `Database/migrations/002_map_voting.sql`, установите функции из `Backend/functions`, задайте `SUPABASE_URL` и публичный `SUPABASE_ANON_KEY` через шаблоны `.env.example` и `AdminApp/appsettings.example.json`. Секреты service role храните только в Supabase secrets.

Веб: `cd WebApp; npm install; npm run dev`. Администратор: `dotnet run --project AdminApp`. Публикация Pages выполняется workflow в `.github/workflows/pages.yml`.

Подробности: [инструкция установки](Documentation/Setup.md). Для полнофункционального использования необходимо развернуть Supabase-проект и Edge Functions.
