# Lampa Clean для Android TV

Локальная сборка интерфейса yumata/lampa-source и оболочки lampa-app/LAMPA Lite. Для установки нужен только подписанный APK. Приложение использует системный WebView. Сетевые источники и плагины владелец выбирает самостоятельно.

## Воспроизведение

Linux x86_64, Git, curl, unzip, openssl, Python 3.12, Node.js 24.22.3 и npm 11.19.1. При наличии Android SDK задайте ANDROID_HOME и JAVA_HOME для JDK 17. Если лицензия SDK ещё не записана, прочтите https://developer.android.com/studio/terms и только при согласии задайте ACCEPT_ANDROID_SDK_LICENSE=yes.

```bash
bash scripts/build-apk.sh
source scripts/env.sh
bash scripts/verify.sh
python3 scripts/smoke.py
```

Сборка использует Gradle Wrapper с проверкой SHA-256, закреплённые версии upstream и npm ci. Для smoke нужны Python Playwright 1.62.0, FFmpeg с libx264 и Chromium (путь задаёт CHROME). Журнал запросов без параметров сохраняется в .cache/requests.txt. Сценарий scripts/tv.sh предназначен только для свежего эмулятора в CI.

Внешняя команда создаёт out/Lampa-Clean-MiBox.apk. По умолчанию versionCode вычисляется по времени в секундах с Unix time 1600000000. Для управляемого релиза укажите возрастающий CLEAN_CODE. Содержимое frontend/dest и frontend/build/github/lampa генерируется заново. Исходные изменения хранятся в patches. При смене upstream или патча используйте свежий checkout. Собственная рабочая копия с несовместимым патчем вызовет ошибку.

## Подпись

Можно указать абсолютный KEYSTORE_FILE, KEYSTORE_PASSWORD, RELEASE_SIGN_KEY_ALIAS и RELEASE_SIGN_KEY_PASSWORD. Без них создаётся локальный тестовый ключ в ~/.lampa-clean. Не публикуйте эту папку. Для сборки обновлений используйте отдельный ручной workflow **Lampa Clean Update** из main. Запустить его может владелец okurilo. Обычная сборка Lampa Clean служит для тестов.

Для обновлений нужны GitHub Actions Secrets KEYSTORE_BASE64 (исходное хранилище в Base64) и KEYSTORE_PASSWORD. В исходном хранилище псевдоним clean и одинаковый пароль для ключа и файла. Секреты передаются только шагу подписи обновления. Он проверяет пакет, рост версии относительно первой сборки и SHA-256 исходного сертификата. При отсутствии ключа или несовпадении сертификата выпуск останавливается. Номер версии в CI равен 300000000 плюс номер запуска workflow. Для новой версии запустите Run workflow заново.

После проверки обновления в [Releases](https://github.com/okurilo/lampa/releases) создаётся черновик с одним APK и его SHA-256. Черновики видны участникам с правом записи. Не нажимайте Publish release в публичном репозитории, если APK должен остаться приватным. Тестовые сборки в Releases не попадают.

Если интеграция не имеет доступа к Secrets, откройте [Actions Secrets](https://github.com/okurilo/lampa/settings/secrets/actions) и в личном терминале среды с исходным ключом выполните `bash scripts/store-signing-secrets.sh --manual`. После подтверждения YES скрипт покажет по одному два значения. Для каждого выберите New repository secret, введите имя и скопируйте значение целиком, затем нажмите Add secret. Не передавайте значения через чат или журналы. Учитывайте, что запись терминала и история буфера обмена могут сохранять секреты. Временный токен не нужен. Храните отдельную защищённую резервную копию ключа. GitHub Secrets не позволяет скачать исходное значение.

Подробности и результаты приведены в [отчёте](build-report.md).
