# Установка и эксплуатация

## Supabase

1. Создайте проект Supabase и выполните `Database/migrations/001_initial.sql`, затем `Database/seed_catalog.sql`, затем `Database/migrations/002_map_voting.sql` через SQL Editor.
2. Включите Anonymous sign-ins и настройте Email/Password для аккаунта администратора Supabase.
3. Разверните Edge Functions `join` и `finalize-expired`. Задайте секреты `SUPABASE_URL`, `SUPABASE_ANON_KEY`, `SUPABASE_SERVICE_ROLE_KEY`, `CRON_SECRET`. Вызывайте `finalize-expired` планировщиком Supabase раз в минуту с заголовком `x-cron-secret`.
4. Добавьте карты и героев из `Shared/*.json` в каталоги `map_catalog` и `hero_catalog` SQL импортом.

## Веб-сайт

В `WebApp` уже настроены URL проекта и публичный publishable key. Выполните `npm install` и `npm run dev`. В настройках репозитория включите GitHub Pages через GitHub Actions. Адрес опубликованного сайта укажите в кнопке «Настройки» приложения администратора.

## Администратор

Чтобы создать учётную запись администратора, включите Email provider в Supabase Authentication. В Authentication → URL Configuration установите Site URL: `https://likeiwari.github.io/owmix/` и добавьте Redirect URL: `https://likeiwari.github.io/owmix/?email-confirmed=1`. Затем в приложении нажмите «Create Session» → «Create account». Если старое письмо ведёт на localhost, сначала попробуйте «Sign in»: подтверждение могло пройти до ошибки перенаправления. Если вход невозможен, нажмите «Resend email», откройте новое письмо и затем войдите. После входа создание сессии требует выполненных SQL-миграций.

Для одного EXE выполните `dotnet publish AdminApp/AdminApp.csproj -c Release -r win-x64 --self-contained true -p:PublishSingleFile=true -p:IncludeNativeLibrariesForSelfExtract=true -p:PublishTrimmed=false -p:DebugType=none -o AdminApp/publish`. Файл `AdminApp/publish/AdminApp.exe` запускает панель администратора. В нём откройте «Настройки» и введите адрес Supabase, publishable key и адрес опубликованного сайта. Настройки сохраняются в `%LOCALAPPDATA%/OWMixDraft/appsettings.json`; повторный ввод не нужен. Также доступны переменные среды `OW_SUPABASE_URL`, `OW_SUPABASE_ANON_KEY`, `OW_SITE_URL`. Кнопка «Открыть сайт» открывает сайт в браузере. Войдите учётной записью администратора Supabase. Доступ определяется `sessions.admin_id`; ключ service role клиентам не нужен.

## Текущее ограничение реализации

Каталог демонстрационно содержит часть ростера, поэтому заполните полный актуальный состав и портреты в `Shared`. Голосование по картам и подсчёт результата выполняются серверными RPC. Баны героев, капитанские рекомендации, экспорт статистики и UI управления составами требуют дальнейшего расширения. `finalize-expired` завершает истёкшее голосование и сохраняет победителя; его нужно вызывать cron-планировщиком. Supabase Realtime требует корректной настройки RLS.
