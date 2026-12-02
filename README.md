# Сборник христианских песен

Мобильное приложение (Flutter, Android-first) для христианского песенного сборника:
**полностью офлайн** тексты, поиск, избранное и сборники; локальный поиск «по смыслу»
на TF-IDF; серверная часть — только для синхронизации, заявок и модерации.

## Что уже работает

- Офлайн-библиотека: SQLite-каталог вшит в приложение (10 демо-песен).
- Поиск: FTS5 (слова и номера) + TF-IDF косинус («по смыслу») в одном гибридном ранжировании.
- Карточка песни: куплеты/припев, аккорды, транспонирование в любую тональность, режим сцены, размер текста.
- Избранное, личные сборники (сетлисты) с добавлением песен и копированием списка.
- Настройки: тема, статистика каталога, информация о контенте.
- Пайплайн контента на Python: JSON-каталог → `songs.sqlite` + `pack.json`.
- API на Cloudflare Workers (Hono + D1): аккаунты, синк, заявки, модерация.
- Telegram-бот модерации (grammY).

## Структура

```
app/              Flutter-приложение (Android/iOS)
content/demo/     демо-каталог песен (JSON)
content_cli/      Python-пайплайн: каталог → SQLite + манифест
backend/workers/  Cloudflare Workers API (Hono, D1, R2)
backend/bot/      Telegram-бот модерации (grammY)
docs/             архитектура, API, пайплайн, отчёт
```

## Быстрый старт

Требуется: Flutter 3.50+, Python 3.11+, Node 20+.

```bash
# 1. Собрать контент (создаёт app/assets/seed/songs.sqlite и pack.json)
cd content_cli
PYTHONPATH=src python3 -m songbook_cli.cli build \
  --catalog ../content/demo/catalog.json --out ../app/assets/seed

# 2. Приложение
cd ../app
flutter pub get
flutter test
flutter run              # устройство/эмулятор
flutter build apk --debug
```

API и бот:

```bash
cd backend/workers && npm install && npm run dev
cd backend/bot && npm install && cp .env.example .env && npm run dev
```

## Документация

- [docs/architecture.md](docs/architecture.md) — слои, данные, поиск, синхронизация.
- [docs/api.md](docs/api.md) — контракты API.
- [docs/content-pipeline.md](docs/content-pipeline.md) — как добавлять песни и собирать паки.
- [docs/what-was-done.md](docs/what-was-done.md) — что сделано и как проверено.

## Статус

MVP-каркас: офлайн-ядро и поиск готовы, API/бот — рабочие заготовки.
Дальше по плану: аудио, PDF-ноты, синхронизация с сервером, заявки из приложения,
офлайн-эмбеддинги (ONNX) вместо TF-IDF.
