# Конвейер контента

## Формат каталога

`content/msc/catalog.json` (генерируется импортёром):

```json
{
  "schema": 1,
  "collection": { "id": 4, "title": "…", "prefix": "PV" },
  "songs": [
    {
      "number": 11,
      "idx": "PV-001",
      "title": "…",
      "credit": "Слова: … Музыка: …",
      "sheet": "assets/sheets/PV-001.pdf",
      "key": "C",
      "tempo": 70,
      "meter": "4/4",
      "tags": ["хвала", "утро"],
      "chords": [],
      "stanzas": [
        { "type": "stanza", "lines": ["…", "…"] },
        { "type": "refrain", "lines": ["…", "…"] }
      ]
    }
  ]
}
```

Правила валидации (`songbook validate`):

- `number` уникален и > 0 (внутренний id, по нему лежат избранное и сборники);
- `idx` уникален, если задан (печатный номер: `PV-693`);
- `title` не пустой (одинаковые названия в сборнике допустимы);
- `stanzas` не пуст, тип ∈ `stanza|refrain|bridge`;
- строки не пустые;
- `sheet`/`audio` — пути внутри `app/assets`, проверяются при сборке.

## Библиотека сборников

`content/library.json` описывает все сборники приложения. Каждый каталог
остаётся самостоятельным JSON-файлом, а манифест задаёт порядок, префикс,
язык и диапазон внутренних id:

```json
{
  "schema": 1,
  "books": [
    {
      "id": 1,
      "title": "Песнь Возрождения",
      "prefix": "PV",
      "language": "ru",
      "catalog": "msc/catalog.json",
      "number_base": 10
    },
    {
      "id": 2,
      "title": "Прекрасный удел",
      "prefix": "PU",
      "language": "ru",
      "catalog": "collections/02-prekrasnyi-udel.json",
      "number_base": 1000
    }
  ]
}
```

При загрузке библиотеки (`load_library`) для каждой песни:

- внутренний `number` = `number_base + порядковый номер` — поэтому id уникальны
  между сборниками, а избранное/подборки продолжают работать;
- `idx` = `<prefix>-<номер>` — печатный номер внутри сборника (`PU-042` → 42);
- `book_id` связывает песню со строкой таблицы `book`.

Для «Песни Возрождения» `number_base = 10`, поэтому давние id 11–810 не
меняются и пользовательские данные переживают обновление. Остальные сборники
получают диапазоны 1000, 2000, … 12000.

## Сборка

```bash
cd content_cli
PYTHONPATH=src python3 -m songbook_cli.cli build \
  --library ../content/library.json \
  --out ../app/assets/seed \
  --pack-id texts-ru-msc \
  --model ../app/assets/models/rubert-tiny2-int8.onnx \
  --vocab ../app/assets/models/vocab.txt
```

Для одиночного каталога по-прежнему работает `--catalog path/to/catalog.json`.

`--model` и `--vocab` включают расчёт семантических векторов. Нужны `numpy` и
`onnxruntime` (`pip install -e "content_cli[semantic]"`). Если их нет, сборка
предупредит и создаст сид без таблицы `song_embedding` — приложение перейдёт на TF-IDF.

Или из корня: `make content`.

Результат:

| Файл | Что внутри |
|---|---|
| `app/assets/seed/songs.sqlite` | `book`, `song` (`idx`, `book_id`, `credit`, `sheet`, `audio`), `stanza`, `tag`, `song_fts`, `song_term`, `term_idf`, `song_norm`, `song_embedding` |
| `app/assets/audio/` | пусто: записи не входят в поставку (см. «Аудио» ниже) |
| `app/assets/sheets/PV-XXX.pdf` | 800 официальных листов импортированной коллекции |
| `app/assets/seed/pack.json` | манифест: версия, размеры, `sha256`, список файлов, блок `ai` (модель, размерность) |

Сборка детерминирована: `built_at` фиксирован, аудио синтезируется без случайности,
поэтому хэш меняется только при изменении контента — это основа дельта-обновлений.

`--audio-out` необязателен: аудио синтезируется только для песен с аккордами,
а у импортированных песен аккордов нет, поэтому `song.audio` остаётся `NULL`.

## Семантические векторы

`content_cli/semantic.py` считает эмбеддинги той же int8-моделью, что лежит в
`app/assets/models/`:

1. токенизация WordPiece (`do_lower_case=false`, максимум 160 токенов);
2. эмбеддинг «название + темы» и эмбеддинг текста;
3. смесь `0.75 · title_tags + 0.25 · lyrics`, затем L2-нормировка;
4. 312 float32 little-endian в `song_embedding(song_id, dim, vector)`.

Векторы входят в SQLite-сид, поэтому на телефоне не нужно ничего считать при
установке — только вектор запроса. Формат имена модели/размерности попадают в
`pack.json` (`ai.model`, `ai.dim`), приложение проверяет их при обновлении контента.

## Импорт mscmusic.org

Коллекция №4 «Песни Христиан, Том 1 (Песнь Возрождения)» — первый сборник
приложения: `content/msc/catalog.json`, 800 песен `PV-001`–`PV-800`.
Права подтверждены владельцем проекта; подробности и команды — в
[`content/msc/README.md`](../content/msc/README.md).

Остальные 12 сборников лежат в [`content/collections/`](../content/collections/)
и импортированы из приложения «Сборники христиан» скриптом
`tools/import_collections_app.py`. Подробности и права — в
[`content/collections/README.md`](../content/collections/README.md).

```bash
python3 -m pip install -e "content_cli[sheets]"   # добавляет pypdf
make import-msc     # скачать/обновить каталог и PDF (кэш в content/msc/cache)
make content        # по умолчанию собирает content/msc/catalog.json
```

Импорт выполняется только при сборке контента. В приложении такие песни имеют
печатный номер в `idx`, автора в `credit` и официальный PDF в `sheet`;
аккордов и тональности нет, поэтому транспонирование для них скрыто.

## Проверка

```bash
PYTHONPATH=src python3 -m songbook_cli.cli validate --library ../content/library.json
PYTHONPATH=src python3 -m songbook_cli.cli stats --db ../app/assets/seed/songs.sqlite
PYTHONPATH=src python3 -m unittest discover -s tests -v
```

## Как добавить песню

1. Для песен mscmusic.org — поправить импортёр и выполнить `make import-msc`
   (кэш переиспользуется) либо добавить объект в `content/msc/catalog.json`.
   Для остальных сборников — добавить/поправить JSON в `content/collections/`
   и при необходимости строку в `content/library.json`.
2. Запустить `make validate-content`, затем `make content`.
3. `flutter test` — проверки БД подхватят новый сид.
4. Для реального релиза: загрузить `songs.sqlite`, ноты и `pack.json` в R2,
   обновить запись `pack` в D1 (эндпоинт публикации паков добавляется на этапе v1.0).

Номера импортированных песен начинаются с 11: id 1–10 принадлежали удалённому
демо-каталогу и оставлены свободными, чтобы избранное и сборники версии 0.4.0
не переехали на другие песни.

## Переводы текстов

После сборки сида можно заполнить `song_translation` офлайн-переводами:

```bash
python3 tools/translate_songs.py --db app/assets/seed/songs.sqlite
```

Скрипт переводит название и каждый куплет на RU/EN/ZH (кроме совпадающего с
оригиналом языка), кэширует результаты по хешу текста в
`/private/tmp/songbook_translate_cache.sqlite` и допускает повторный запуск.
Без этого шага приложение продолжит показывать оригиналы — ошибки нет.

## Аудио

1. Положить файлы в `app/assets/audio/` (AAC/M4A предпочтительнее WAV по размеру)
   или импортировать MP3 через `import-msc --with-audio`.
2. Указать путь в поле `audio` каталога (`assets/audio/...`).
3. Пересобрать сид; схема и плеер не меняются.

Права: аудио и тексты публикуются только с разрешения правообладателя.

## Будущее расширение

- Ноты: PDF (партии для инструментов) и MusicXML (транспонирование на клиенте).
- Аудио-пак отдельно от текстового, чтобы не перекачивать тексты при обновлении записей.
- Оценка recall@10 на реальном каталоге и, при необходимости, модель побольше или
  дообучение на парах «запрос → песня».
