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

Можно указать абсолютный KEYSTORE_FILE, KEYSTORE_PASSWORD, RELEASE_SIGN_KEY_ALIAS и RELEASE_SIGN_KEY_PASSWORD. Без них создаётся локальный тестовый ключ в ~/.lampa-clean. Не публикуйте эту папку. Для постоянной подписи приватного workflow используйте секрет KEYSTORE_BASE64 и три секрета паролей и псевдонима с теми же именами. Workflow запускается вручную из main. Для публичного проекта выгрузка APK и использование ключа владельца отключены.

Подробности и результаты приведены в [отчёте](build-report.md).
