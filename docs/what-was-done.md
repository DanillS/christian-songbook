# Что сделано

Дата: 2 декабря 2026. Каталог: `~/Desktop/christian-songbook`.

## 1. Итог

Создан рабочий каркас продукта «Сборник христианских песен»:

- **Flutter-приложение** с офлайн-библиотекой, гибридным поиском, транспонированием,
  избранным, личными сборниками и темами;
- **пайплайн контента** на Python: JSON-каталог → SQLite-сид + манифест пакета;
- **API** на Cloudflare Workers (Hono + D1 + R2) с аккаунтами, синком и модерацией;
- **Telegram-бот** модерации на grammY;
- документация, CI и Makefile.

## 2. Структура

```
christian-songbook/
├── app/                       Flutter (Android/iOS)
│   ├── lib/app/               тема, роутер, корневой виджет
│   ├── lib/core/db/           SQLite, схема, копирование сида
│   ├── lib/core/repos/        песни/поиск, избранное, сборники
│   ├── lib/core/search/       токенизация, стемминг, транспонирование
│   ├── lib/features/          library, search, song, favorites, setlists, settings, shell
│   ├── lib/widgets/           SongTile, EmptyState
│   ├── assets/seed/           songs.sqlite + pack.json (генерируются)
│   └── test/                  16 тестов
├── content/demo/catalog.json  10 демо-песен (оригинальные тексты)
├── content_cli/               Python: validate/build/stats
├── backend/workers/           Hono + D1 (+R2), schema.sql, wrangler.toml
├── backend/bot/               grammY-бот модерации
├── docs/                      architecture, api, content-pipeline, этот отчёт
├── .github/workflows/ci.yml   CI: контент, analyze/test, typecheck
└── Makefile
```

## 3. Что работает

### Приложение

| Функция | Реализация |
|---|---|
| Офлайн-старт | сид `songs.sqlite` копируется в `ApplicationSupport` при первом запуске |
| Полнотекстовый поиск | FTS5 (`unicode61`), префиксные запросы, поиск по номеру |
| Поиск «по смыслу» | TF-IDF косинус: `song_term ⋈ q_terms`, нормировка по `song_norm` |
| Гибридное ранжирование | `0.6·cos + 0.4·fts`, переключатель «По смыслу» |
| Карточка песни | куплеты/припев с выделением, темп, размер, темы |
| Транспонирование | любая из 12 тональностей, аккорды и слэш-аккорды, возврат к оригиналу |
| Режим сцены | чёрный фон, крупный текст, меню размера шрифта |
| Избранное | локально, отражается в списках и карточке |
| Сборники | создание, добавление из карточки, удаление свайпом, копирование списка |
| Настройки | системная/светлая/тёмная тема, статистика каталога, версия схемы |

### Данные

- 10 демо-песен, 30 куплетов, 22 темы, 217 терминов TF-IDF.
- Сборка детерминирована: `built_at` фиксирован, версия пакета = префикс SHA-256.
- Манифест `pack.json` уже содержит блок `ai` — под будущий ONNX-энкодер.

### Сервер

- `GET /health`, `GET /packs`.
- `POST /auth/anonymous` — HMAC-токен на 90 дней.
- `GET /sync` — избранное, сборники, позиции, версии пакетов.
- `GET/POST/DELETE /favorites`, `GET/POST /collections`, `POST /collections/:id/share`.
- `POST /submissions`, `GET /submissions/mine`.
- `GET /admin/submissions`, `POST /admin/submissions/:id/{approve,reject,request_changes}` + audit log.
- Бот: `/pending`, кнопки «Опубликовать / На правки / Отклонить».

## 4. Проверки

| Команда | Результат |
|---|---|
| `songbook_cli validate` | OK, 10 песен |
| `songbook_cli build` | `songs.sqlite` 180 КБ, `pack.json` |
| `flutter analyze` | **No issues found** |
| `flutter test` | **16 тестов, все прошли** (БД, FTS, TF-IDF, номер, транспонирование, виджеты) |
| `tsc --noEmit` (workers) | OK |
| `tsc --noEmit` (bot) | OK |
| `flutter build apk --debug` | ✅ `app-debug.apk` (152 МБ, debug-сборка со всеми ABI) |

## 5. Как запустить

```bash
cd ~/Desktop/christian-songbook

make content     # пересобрать сид из каталога
make test        # analyze + тесты
make app         # запуск на устройстве/эмуляторе

cd app && flutter build apk --debug
```

API локально:

```bash
cd backend/workers
npm run db:local
npm run dev
```

Бот:

```bash
cd backend/bot
cp .env.example .env   # вписать BOT_TOKEN, API_URL, ADMIN_TOKEN
npm run dev
```

## 6. Ограничения текущего этапа

- **Аудио и ноты пока не подключены**: модель данных (`asset`, пакеты) описана в архитектуре,
  но плеер (`just_audio`) и PDF (`pdfrx`) не добавлены — следующий шаг.
- **Синхронизация в приложении не вызывается**: API готов, клиентский sync-движок — v1.0.
- **«ИИ» сейчас TF-IDF, а не нейросеть**: осознанно, чтобы работало на Android 8 без 30 МБ модели;
  интерфейс `search(semantic:)` и формат пакета готовы к ONNX (`rubert-tiny2`).
- **Демо-контент**: тексты написаны для демонстрации, не из действующих изданий; реальный каталог
  подключается заменой `content/demo/catalog.json` и пересборкой.
- **iOS не собирался**: на машине не установлен полный Xcode/CocoaPods; проект iOS сгенерирован
  и готов к сборке после установки.
- **Размер debug-APK — 152 МБ** (все ABI + отладочная информация). Release-сборка будет
  ~40–55 МБ; для Play нужен `flutter build appbundle`.
- Готовый файл лежит в `app-debug.apk` в корне проекта (в git не попадает).

## 7. Дальше по плану

1. Аудио: `just_audio` + `audio_service`, пакеты AAC, фоновое воспроизведение.
2. Ноты: PDF (`pdfrx`) и MusicXML (alphaTab) для партий инструментов.
3. Синхронизация: клиентский движок `/sync`, офлайн-очередь, мерж конфликтов.
4. Заявки из приложения + экран «Мои заявки» и статусы.
5. ONNX-эмбеддинги (`rubert-tiny2`, int8) вместо TF-IDF.
6. Публикация в Google Play / RuStore, затем iOS.
