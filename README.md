# Liquid Player (iOS)

Минималистичный плеер личной музыкальной библиотеки в палитре **Graphite Silver Liquid Glass**. Проект написан на Swift и SwiftUI и открывается в Xcode.

![Liquid Player preview](Preview/LiquidPlayer-Preview.png)

> Важно: репозиторий подготовлен в Linux-среде без macOS/Xcode. Структура, ресурсы, plist и Swift-синтаксис проверяются здесь, но компиляция iOS-приложения и запуск на симуляторе должны быть подтверждены Xcode на Mac или workflow GitHub Actions. Успешная сборка заранее не заявляется.

## Что реализовано

- Медиатека iPhone через `MediaPlayer` с запросом доступа только по действию пользователя.
- Импорт собственных аудиофайлов через системный `fileImporter`. Выбранные файлы копируются в `Documents/Imported`, поэтому доступ не зависит от временного security-scoped URL.
- Воспроизведение импортированных файлов через `AVPlayer`, песен медиатеки через `MPMusicPlayerController`.
- Пауза, продолжение, следующий/предыдущий трек, перемотка, shuffle и repeat.
- Фоновое воспроизведение, Now Playing и команды на экране блокировки/наушниках через `AVAudioSession`, `MPNowPlayingInfoCenter` и `MPRemoteCommandCenter`.
- Очередь: запуск выбранной композиции, добавление следующим/в конец, изменение порядка и удаление.
- Плейлисты: создание, переименование, описание, добавление и удаление треков, изменение порядка, запуск целиком.
- Избранное, история воспроизведения и пользовательские плейлисты сохраняются в `UserDefaults` в Codable-формате.
- Поиск по трекам, артистам, альбомам и плейлистам.
- Графитово-серебристый интерфейс. Используется системный `glassEffect` на iOS 26+ и material-fallback на более ранних версиях.
- Проект настроен на iOS 17.0 и новее.

## Ограничения текущей версии

- Приложение не извлекает музыку из Apple Music, Spotify или других стриминговых сервисов и не обходит DRM.
- Доступ к медиатеке зависит от системного разрешения и доступности соответствующего контента на устройстве. Защищённые и недоступные для стороннего воспроизведения элементы не обещаются.
- Метаданные импортированных файлов в первой версии берутся из имени файла; продолжительность считывается AVPlayer после подготовки элемента.
- Длительность и системное управление воспроизведением для отдельных форматов следует проверить на реальном iPhone.
- Visual preview в `Preview/LiquidPlayer-Preview.png` — иллюстрация ожидаемого стиля, а не захват работающего симулятора.

## Структура проекта

```text
LiquidPlayerProject/
├── LiquidPlayer.xcodeproj/
│   └── xcshareddata/xcschemes/LiquidPlayer.xcscheme
├── LiquidPlayer/
│   ├── LiquidPlayerApp.swift
│   ├── Info.plist
│   ├── Assets.xcassets/
│   ├── Models/
│   │   └── Track.swift
│   ├── Services/
│   │   ├── AudioLibraryService.swift
│   │   ├── LibraryStore.swift
│   │   └── PlaybackManager.swift
│   ├── Views/
│   │   ├── ContentView.swift
│   │   ├── LibraryViews.swift
│   │   ├── PlaylistDetailView.swift
│   │   ├── SearchFavoritesSettings.swift
│   │   └── PlayerView.swift
│   └── Components/
│       └── LiquidGlass.swift
├── .github/workflows/
│   ├── ios-build.yml
│   └── testflight.yml
├── Preview/
│   └── LiquidPlayer-Preview.png
├── .gitignore
└── README.md
```

## Открыть и запустить в Xcode

1. Распакуйте архив на Mac.
2. Откройте `LiquidPlayer.xcodeproj` в Xcode 27 или более новой совместимой версии.
3. В настройках Target → Signing & Capabilities выберите свою Team и измените Bundle Identifier с `com.example.liquidplayer` на уникальный идентификатор, например `com.yourcompany.liquidplayer`.
4. Если меняли Bundle Identifier, измените это же значение в `.github/workflows/testflight.yml` в блоке ExportOptions.
5. Выберите iPhone Simulator и запустите приложение (`⌘R`). Для установки на физический iPhone выберите подключённое устройство и настройте подпись.
6. Для проверки доступа к музыке нажмите «Разрешить доступ» на карточке медиатеки. Для проверки импорта нажмите `+` и выберите свои аудиофайлы в системном файловом интерфейсе.

Минимальная версия iOS задана как 17.0. Системный Liquid Glass применяется при доступности iOS 26+, иначе используются `ultraThinMaterial` и тонкая серебристая граница.

## GitHub: загрузка проекта

Через GitHub Desktop:

1. Создайте пустой репозиторий на GitHub.
2. В GitHub Desktop выберите **Add Existing Repository** и укажите распакованную папку `LiquidPlayerProject`.
3. Сделайте первый commit, например `Initial Liquid Player project`.
4. Нажмите **Publish repository** и отправьте проект в созданный репозиторий.

Через Terminal на Mac:

```bash
cd /path/to/LiquidPlayerProject
git init
git add .
git commit -m "Initial Liquid Player project"
git branch -M main
git remote add origin https://github.com/YOUR_ACCOUNT/YOUR_REPOSITORY.git
git push -u origin main
```

В `.gitignore` уже исключены локальные сборки, DerivedData, пользовательские настройки Xcode и секретные файлы подписи. Не добавляйте сертификаты `.p12`, provisioning profiles, пароли или App Store Connect `.p8` в Git.

## GitHub Actions: сборка симулятора

Workflow находится в `.github/workflows/ios-build.yml`.

- Запускается при push в `main`/`master`, pull request и вручную через **Actions → iOS Build → Run workflow**.
- Использует macOS runner с Xcode 27 (`xcode-27`).
- Проверяет plist, структуру Xcode-проекта и доступность scheme.
- Собирает приложение для `generic/platform=iOS Simulator` без подписи.
- Упаковывает `LiquidPlayer.app` в ZIP и сохраняет build log.

Чтобы получить результат:

1. Откройте репозиторий на GitHub и перейдите на вкладку **Actions**.
2. Откройте успешный запуск `iOS Build`.
3. Внизу страницы найдите **Artifacts**.
4. Скачайте `liquid-player-ios-simulator`.

Артефакт содержит `.app.zip` для симулятора и `xcodebuild.log`. **Это не IPA** и не предназначено для прямой установки на обычный iPhone.

## Симуляторная сборка и IPA: разница

- `LiquidPlayer.app` для iOS Simulator компилируется под платформу iOS Simulator. Её можно открыть в установленном на Mac симуляторе, но нельзя просто установить на физический iPhone.
- IPA — экспортированный и подписанный пакет для устройств iOS. Для него необходима корректная подпись и provisioning profile.
- Наличие `.app` в CI Artifacts не означает, что IPA уже создан.

## Подготовка IPA и TestFlight

Дополнительный workflow находится в `.github/workflows/testflight.yml`. Он запускается вручную и ожидает настроенную подпись. Перед запуском:

1. В Apple Developer Program создайте App ID, соответствующий Bundle Identifier проекта.
2. Создайте сертификат **Apple Distribution** и экспортируйте закрытый ключ вместе с сертификатом в `.p12`.
3. Создайте App Store provisioning profile для этого App ID и сертификата.
4. В App Store Connect создайте API Key с ролью, достаточной для загрузки сборок. Скачайте `.p8` один раз и сохраните его безопасно.
5. В GitHub откройте **Settings → Secrets and variables → Actions → New repository secret** и добавьте секреты:

| GitHub Secret | Содержимое |
|---|---|
| `IOS_CERTIFICATE_BASE64` | Base64-кодированный файл `.p12` |
| `IOS_CERTIFICATE_PASSWORD` | Пароль от `.p12` |
| `IOS_PROVISIONING_PROFILE_BASE64` | Base64-кодированный App Store provisioning profile (`.mobileprovision`) |
| `IOS_TEAM_ID` | Team ID из Apple Developer |
| `APP_STORE_CONNECT_API_KEY_ID` | Key ID App Store Connect |
| `APP_STORE_CONNECT_ISSUER_ID` | Issuer ID App Store Connect |
| `APP_STORE_CONNECT_API_KEY_BASE64` | Base64-кодированное содержимое `.p8` |

Base64 можно подготовить локально на Mac:

```bash
base64 -i Certificates.p12 | tr -d '\n'
base64 -i YourProfile.mobileprovision | tr -d '\n'
base64 -i AuthKey_XXXXXXXXXX.p8 | tr -d '\n'
```

Скопируйте вывод в соответствующий GitHub Secret. Не публикуйте эти значения в Issues, исходниках или логах. После настройки запустите **Actions → TestFlight Archive and Upload → Run workflow**. Workflow создаёт временный keychain, устанавливает профиль, архивирует приложение, экспортирует IPA и отправляет сборку в TestFlight через Fastlane.

Обязательно замените `com.example.liquidplayer` в проекте и в `testflight.yml` на тот же реальный Bundle Identifier. `ExportOptions.plist` использует имя установленного provisioning profile; профиль должен соответствовать указанному Bundle ID, Team и сертификату.

Загрузка в TestFlight не означает мгновенную готовность к тестированию: Apple должна обработать сборку в App Store Connect, после чего её можно назначить внутренним/внешним тестировщикам согласно настройкам аккаунта.

## Установка на iPhone

- Для разработки: подключите iPhone к Mac, выберите устройство в Xcode, настройте Team и нажмите Run. На устройстве может потребоваться подтвердить доверие к профилю разработчика.
- Через TestFlight: после обработки сборки в App Store Connect добавьте тестировщиков и установите приложение через TestFlight.
- IPA, созданный для App Store Connect, не следует считать универсальным способом боковой установки вне предусмотренного Apple процесса распространения.

## Проверка на реальном устройстве

Проверьте отдельно:

- предоставление, отказ и повторное предоставление доступа к медиатеке;
- импорт поддерживаемых аудиоформатов и воспроизведение после перезапуска;
- фоновое воспроизведение, экран блокировки, Control Center и команды наушников;
- прерывания аудио входящим звонком/системным звуком;
- работу очереди, перемотки, повторения и перемешивания;
- восстановление плейлистов, избранного и истории после закрытия приложения;
- размеры экрана и safe areas разных моделей iPhone.

## Лицензия и музыка

В репозитории нет аудиозаписей, тестовых треков, сторонних музыкальных файлов или интеграции с нелегальными источниками. Пользователь импортирует только те файлы, которые вправе использовать.
