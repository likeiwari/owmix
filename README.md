# OW Mix Manager

Админ-панель Windows (.NET 8 WPF) и сайт игроков (React) для соревновательного драфта сообщества Overwatch. Существующие сессии, ссылки приглашений и ручные режимы голосования сохранены. Новый основной сценарий запускается кнопкой **«НАЧАТЬ ДРАФТ»**: карты → результат → предпочитаемые герои → баны → результат → конфигурация матча.

## Адреса

- Сайт: https://likeiwari.github.io/owmix/
- Репозиторий: https://github.com/likeiwari/owmix
- Сервер: существующий проект Supabase, указанный в настройках приложения.

## Обновление существующей базы

Если прежний `Database/upgrade_after_setup.sql` уже выполнялся, вставьте в SQL Editor **один файл** `Database/upgrade_competitive.sql`. Он содержит миграции 008–010 в одной транзакции. Старый `upgrade_after_setup.sql` повторно выполнять не нужно.

Отдельные миграции внутри пакета:

1. `Database/migrations/008_catalog.sql` — каталог 55 героев и 65 карт; существующие флаги `enabled`, статистика и записи матчей сохраняются.
2. `Database/migrations/009_competitive_draft.sql` — новые таблицы, политики RLS и функции приема голосов.
3. `Database/migrations/010_competitive_resolution.sql` — подсчет результатов, управление и автоматические переходы.

Миграция 005 должна быть уже применена: она создает `pg_cron` задачу `ow-mix-finalize-expired` с вызовом `process_expired_phases()` каждые пять секунд. Миграция 010 обновляет эту функцию. Проверьте ее наличие:

```sql
select jobname,schedule,command from cron.job where jobname='ow-mix-finalize-expired';
```

Нельзя повторно выполнять `Database/setup.sql` на существующей базе. Миграции не удаляют таблицы, профили, сессии или историю.

## Сборка приложения

```powershell
$env:DOTNET_CLI_HOME=(Get-Location).Path
dotnet publish AdminApp/AdminApp.csproj -c Release -r win-x64 --self-contained true -p:PublishSingleFile=true -p:PublishTrimmed=false -p:IncludeNativeLibrariesForSelfExtract=true -p:DebugType=none -o AdminApp/publish
```

Запустите `AdminApp/publish/AdminApp.exe`. Зарегистрируйтесь или войдите через Supabase Auth, создайте сессию, скопируйте ссылки команд и нажмите **«НАЧАТЬ ДРАФТ»**. Для каждого игрока можно назначить роль в основном окне. Настройки длительности, штрафа предпочитаемому герою, пятого бана, а также доступность карт, режимов и героев сохраняются в Supabase по сессии.

В `AdminApp/appsettings.json` или в окне «Настройки» задаются `SupabaseUrl`, `SupabaseAnonKey` и `SiteUrl`. Ключ `sb_secret_...` не нужен и никогда не должен попадать в EXE, сайт или репозиторий. Пример — `AdminApp/appsettings.example.json`.

## Сайт

Сайт развертывается GitHub Actions при обновлении `main`. Для локальной сборки:

```powershell
cd WebApp
npm install
npm run build
```

Vite использует базовый путь репозитория `/${repo}/`, а React — маршруты после `#`. Игрок открывает командную ссылку, вводит ник, входит анонимно, сохраняет личный ID после перезагрузки и видит драфт в реальном времени. Секреты Supabase на сайт не передаются.

## Правила и проверки

- [Подтвержденные правила, даты патчей и допущения](Documentation/CompetitiveDraftRules.md)
- [Отчет по каталогу и отсутствующим изображениям](Documentation/CatalogValidation.md)
- SQL-проверки: `Tests/competitive_flow.sql`, `Tests/competitive_algorithms.sql`, `Tests/competitive_security.sql`.

В текущем репозитории до этого обновления не было таблиц общего профиля между сессиями, командного баланса, рангов и таймеров ожидания. Обновление не удаляет такие данные, если они находятся в отдельной системе, но автоматическое объединение с ней требует ее схемы и API.

Изображения героев и карт сохранены локально. Перед публичным распространением проверьте права на повторное использование изображений Blizzard; ссылки на источники записаны в каталоге. У Серенцы и пяти сезонных вариантов нет подтвержденного превью, и они отключены для стандартного голосования.
