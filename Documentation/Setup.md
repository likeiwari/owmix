# Установка OW Mix Draft

## Supabase

1. В новом проекте откройте SQL Editor и один раз выполните [Database/setup.sql](../Database/setup.sql). В уже настроенном проекте после миграций 001–006 выполните только [007_fix_hero_finalize.sql](../Database/migrations/007_fix_hero_finalize.sql).
2. В Authentication → Providers включите Email и Anonymous sign-ins.
3. В Authentication → URL Configuration установите Site URL `https://likeiwari.github.io/owmix/` и Redirect URL `https://likeiwari.github.io/owmix/?email-confirmed=1`.
4. Создайте учётную запись администратора через вкладку Register в EXE, подтвердите адрес и войдите через Sign in. Если письма подтверждения от Supabase пустые, настройте шаблон письма в Authentication → Email Templates. Публичный сайт не требует регистрации игроков.
5. Проверка автоматического завершения: `Database/migrations/005_auto_finalize.sql` создаёт задание `pg_cron`, которое каждые пять секунд вызывает `process_expired_phases()`. Edge Function для этого не требуется.

## Windows EXE

Требуется .NET 8 SDK. Из корня репозитория:

```powershell
$env:DOTNET_CLI_HOME=(Get-Location).Path
dotnet publish AdminApp/AdminApp.csproj -c Release -r win-x64 --self-contained true -p:PublishSingleFile=true -p:IncludeNativeLibrariesForSelfExtract=true -p:DebugType=none -o AdminApp/publish
```

Запустите `AdminApp/publish/AdminApp.exe`. В этом проекте URL Supabase, публичный ключ и URL сайта уже установлены. Для другого проекта настройте их через Settings. Настройки сохраняются в `%LOCALAPPDATA%/OWMixDraft/appsettings.json`. Секретный ключ Supabase не нужен клиенту.

## GitHub Pages

Workflow [.github/workflows/pages.yml](../.github/workflows/pages.yml) собирает `WebApp` и публикует его на GitHub Pages. В настройках репозитория выберите Pages → Source → GitHub Actions. `WebApp/vite.config.ts` задаёт путь репозитория; ссылки используют hash routing. Для другого репозитория обновите base path, URL сайта в EXE и переменные workflow.

## Проверка

Войдите в EXE, создайте сессию, скопируйте две ссылки. Откройте их в отдельных браузерных профилях. Игроки вводят ник и присоединяются без пароля. Запустите голосование за карту или слепые баны героев. Можно менять голос до истечения времени. После завершения оба клиента видят результат. Кнопка Next Match сохраняет игроков и ссылки.

Текущая версия не реализует все режимы и параметры из технического задания. Подробный перечень ограничений указан в [README](../README.md).
