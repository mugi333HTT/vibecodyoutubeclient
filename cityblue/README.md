# YouTube Lite — клиент YouTube для iOS 15.8.8 (сборка в `.ipa`)

Неофициальный клиент YouTube в виде нативного iOS-приложения: это оболочка вокруг
мобильного сайта `m.youtube.com` с встроенным плеером, Picture-in-Picture,
фоновым воспроизведением, экспериментальным пропуском рекламы и нативным
управлением (назад/вперёд, поиск, «Поделиться», настройки).

* Минимальная версия iOS: **15.0** → работает и на **iOS 15.8.8** (iPhone 6s / 7 / SE 1-го
  поколения, iPad на A8X/A9/A10 — все они arm64).
* Устройства: iPhone и iPad.
* Результат сборки: **`YouTubeLite.ipa`** (ad-hoc подпись; для установки нужна
  переподпись через Sideloadly/AltStore либо TrollStore).

> **Про .ipa и Windows.** iOS-приложения компилирует только Xcode на macOS — iOS SDK
> существует исключительно для macOS. Готовый `.ipa` нельзя собрать на Windows
> «напрямую». Поэтому в проекте настроена автоматическая сборка на бесплатных
> macOS-раннерах GitHub Actions: вы загружаете эти файлы в свой репозиторий GitHub,
> workflow собирает и выкладывает `.ipa` как артефакт, который вы скачиваете.
> Сборка занимает ~3–6 минут.

---

## 1. Быстрое получение `.ipa` без Mac (GitHub Actions)

Нужен бесплатный аккаунт GitHub.

1. Распакуйте архив `YouTubeLite-ipa-project.zip`.
2. Создайте новый репозиторий на GitHub (можно **приватный**): <https://github.com/new>.
3. Загрузите содержимое архива в репозиторий. Удобнее всего — [GitHub Desktop](https://desktop.github.com/):
   - `File → Add local repository…` → укажите распакованную папку; если это ещё не
     git-репозиторий, GitHub Desktop предложит создать его → затем
     `Publish repository` (снимите галочку «Keep this code private», если хотите
     публичный репозиторий).
   - Либо через веб-интерфейс: `Add file → Upload files` и перетащите папки
     `Sources`, `Resources`, `scripts`, `.github` и файлы `project.yml`, `README.md`,
     `LICENSE`, `.gitignore`. Папку `.github` удобно перетащить целиком из
     проводника; если браузер её не принимает, создайте файл вручную:
     `Add file → Create new file`, имя `.github/workflows/build-ipa.yml`, и вставьте
     его содержимое.
4. Сборка запускается автоматически при push (workflow `Build IPA`).
   Если не запустилась: вкладка **Actions** → `Build IPA` → **Run workflow**.
5. Дождитесь зелёной галочки (~3–6 мин), откройте завершённый run и скачайте
   артефакт **`YouTubeLite-ipa`** (ZIP). Внутри —
   **`YouTubeLite.ipa`**.
6. Переименуйте/скопируйте `.ipa` на компьютер, с которого будете устанавливать.
   После скачивания репозиторий и артефакт можно удалить — они больше не нужны.

Ограничения бесплатного тарифа GitHub: для **публичных** репозиториев macOS-раннеры
бесплатны без лимита; для **приватных** тратятся минуты (macOS считается ×10, у Free
аккаунта — 2000 минут в месяц, т.е. ~200 минут сборки на macOS; одной сборки хватит
с большим запасом).

### Альтернативы, если GitHub не подходит

* **Свой Mac или Mac в аренду** (нужен установленный Xcode 16.x): 
  `brew install xcodegen`, затем `bash scripts/build_ipa.sh` — `.ipa` появится в `dist/`.
* **Любой CI с macOS-раннером** (Codemagic, Bitrise, GitLab macOS runners, Azure
  Pipelines): выполните те же шаги, что в `.github/workflows/build-ipa.yml`.
* **Xcode на Mac**: установите XcodeGen, выполните `xcodegen generate`, откройте
  `YouTubeLite.xcodeproj`, `Product → Archive` (архив соберётся без подписи, т.к.
  `CODE_SIGNING_ALLOWED=NO`). Неподписанный `.ipa` получайте через
  `bash scripts/build_ipa.sh` — встроенный `Export`/`Distribute App` требует
  подписи и сертификата.

---

## 2. Установка `.ipa` на iPhone/iPad (iOS 15.8.8)

Файл собран **без Apple-сертификата** (только ad-hoc подпись). iOS не установит
его «как есть» — нужен один из вариантов ниже. Платный Apple Developer-аккаунт и
джейлбрейк не обязательны для первого варианта — достаточно бесплатного Apple ID.

### Вариант A. Sideloadly (Windows/macOS, бесплатный Apple ID)

1. Установите на Windows **Apple Devices** (Microsoft Store) или **iTunes** — нужны
   драйверы для подключения iPhone.
2. Скачайте [Sideloadly](https://sideloadly.io/) и запустите.
3. Подключите iPhone кабелем, разблокируйте, нажмите «Доверять».
4. Перетащите `YouTubeLite.ipa` в окно Sideloadly, укажите свой Apple ID и пароль;
   при включённой двухфакторной аутентификации Sideloadly запросит код подтверждения.
5. `Start`. Sideloadly сам переподпишет приложение.
6. На iPhone: `Настройки → Основные → VPN и управление устройством` → доверьте
   сертификату разработчика.
7. Запустите приложение с домашнего экрана.

Ограничение бесплатного Apple ID: приложение работает **7 дней**, потом нужно
заново «прокинуть» IPA через Sideloadly (данные приложения сохраняются).

### Вариант B. AltStore / AltServer

То же самое, но установка через AltServer на Windows и приложение AltStore на
iPhone; также требует переподписи каждые 7 дней. Инструкция: <https://altstore.io/>.

### Вариант C. TrollStore (если на устройстве есть джейлбрейк)

iOS 15.8.8 стоит на устройствах с чипами A8X–A10, для которых доступен
**palera1n** (эксплойт checkm8, поддерживает iOS 15+ на A8–A11; checkra1n работает
только до iOS 14.8.1). На джейлбрейкнутом устройстве можно поставить
**TrollStore**: он устанавливает неподписанные `.ipa` **навсегда** (без 7-дневного
лимита и без Apple ID).

1. Сделайте джейлбрейк (palera1n), если ещё не сделан.
2. Установите TrollStore: на iOS 15.8.7–15.8.8 проще всего через **TrollRestore**
   (запускается с компьютера; либо TrollHelper, если он уже доступен).
3. Откройте `YouTubeLite.ipa` через TrollStore → `Install`.

> Sideloadly/AltStore — официальный путь для обычного (неджейлбрейкнутого) iPhone.
> TrollStore — удобный путь, если устройство уже джейлбрейкнуто.

Сторонние подписи (например, «бесплатные сертификаты» из интернета) не
рекомендуются: вы доверяете неизвестному сертификату.

---

## 3. Сборка на своём Mac

Требуется macOS с установленным **Xcode 16.x** (App Store или
<https://developer.apple.com/download/all/>) — без Xcode нет iOS SDK и `xcodebuild`.

```bash
brew install xcodegen
bash scripts/build_ipa.sh
# → dist/YouTubeLite.ipa
```

Скрипт делает `xcodegen generate`, собирает Release для `iphoneos` без
Apple-сертификата (`CODE_SIGNING_ALLOWED=NO`), подписывает бандл ad-hoc
(`codesign --sign -`, чтобы `.app` вообще мог запускаться и ставился через
TrollStore) и упаковывает `Payload/YouTubeLite.app` в `.ipa`.

---

## 4. Возможности приложения

| Возможность | Статус |
|---|---|
| Просмотр видео, поиск, главная, подписки, плейлисты, история (локальные cookies) | ✅ |
| Встроенное (inline) воспроизведение, поворот, полноэкранный режим | ✅ |
| Picture-in-Picture (иконка PiP в плеере) | ✅ |
| Фоновое воспроизведение (аудио при свёрнутом приложении) | ✅ (вкл. по умолчанию, экспериментально) |
| Экспериментальный пропуск рекламы и скрытие баннеров | ⚠️ включается в настройках |
| Автозакрытие окна cookie/consent | ✅ |
| Тёмная тема | ✅ (как в системе) |
| Нативный поиск, «Поделиться», очистка кэша | ✅ |
| Вход в Google-аккаунт | ⚠️ Google часто блокирует вход во встроенных браузерах |
| Скачивание видео для офлайна | ❌ (в планах нет) |

Настройки: иконка ⚙️ в нижней панели — «Пропускать рекламу», «Фоновое
воспроизведение», «Полная версия сайта», «Очистить кэш и cookies», «Сбросить
настройки».

### Известные ограничения

* Это **web-оболочка**: контент и плеер — это `m.youtube.com` внутри `WKWebView`.
  Всё, что не работает в мобильном сайте, не работает и здесь.
* **Вход в аккаунт Google** во встроенных браузерах Google обычно блокирует
  («Этот браузер или приложение может быть небезопасным»). Тогда клиент работает
  без входа: без серверной истории и подписок, но просмотр и поиск полностью
  доступны. Это ограничение Google, а не приложения.
* Скрипт пропуска рекламы может перестать работать после изменений на YouTube —
  это нормально для таких решений, обновите селекторы в `Sources/WebScripts.swift`.
* Неподписанный `.ipa` требует Sideloadly/AltStore/TrollStore (см. выше).
* Приложение не связано с Google LLC/YouTube; используйте на свой риск и
  соблюдайте условия использования YouTube.

---

## 5. Структура проекта

```
project.yml                       # спецификация XcodeGen (генерирует .xcodeproj)
Sources/
  AppDelegate.swift               # точка входа + аудиосессия для фонового звука
  SceneDelegate.swift             # окно и корневой контроллер
  BrowserViewController.swift     # WKWebView-клиент, тулбар, навигация, поиск
  SettingsViewController.swift    # экран настроек
  AppSettings.swift               # хранение настроек в UserDefaults
  WebScripts.swift                # JS-инъекции (фон, реклама, consent)
Resources/
  Info.plist                      # бандл, сцены, фоновая аудио-мода, ориентации
  Assets.xcassets/AppIcon.appiconset (иконки 20…1024 px)
scripts/
  build_ipa.sh                    # сборка + упаковка .ipa (macOS)
  make_icon.py                    # перегенерация иконок (Pillow)
.github/workflows/build-ipa.yml   # CI: macOS-раннер → .ipa-артефакт
```

### Изменить название / Bundle ID

* `PRODUCT_BUNDLE_IDENTIFIER: com.example.youtubelite` в `project.yml`.
* Отображаемое имя — `CFBundleDisplayName` в `Resources/Info.plist`
  («YouTube Lite»).
* Версия — `MARKETING_VERSION` / `CURRENT_PROJECT_VERSION` в `project.yml`.
* Домашний адрес приложения — `Constants.homeURLString` в
  `Sources/BrowserViewController.swift` (по умолчанию `https://m.youtube.com/`).

---

## 6. Если сборка в Actions упала

1. Откройте лог шага `Build and package IPA` — там будет ошибка
   компилятора Swift или `xcodebuild`.
2. Если runner `macos-15` недоступен (образы периодически выводят из
   эксплуатации) — замените `runs-on` в `.github/workflows/build-ipa.yml` на
   актуальный `macos-*` (например, `macos-14`), сделайте commit — сборка
   запустится снова.
3. Не хватает Xcode/XcodeGen — на своём Mac установите Xcode 16.x и выполните
   `brew install xcodegen` (в CI XcodeGen ставится автоматически).

---

## Лицензия

MIT — см. [LICENSE](LICENSE). Проект неофициальный; YouTube — торговая марка
Google LLC.
