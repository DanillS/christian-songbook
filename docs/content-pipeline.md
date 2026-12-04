# Конвейер контента

## Формат каталога

`content/demo/catalog.json`:

```json
{
  "schema": 1,
  "collection": { "id": 1, "title": "…", "prefix": "SB" },
  "songs": [
    {
      "number": 1,
      "idx": "SB-001",
      "title": "…",
      "credit": "Слова и музыка: …",
      "sheet": "assets/sheets/SB-001.pdf",
      "audio": "assets/audio/sb-001.wav",
      "key": "G",
      "tempo": 76,
      "meter": "4/4",
      "tags": ["хвала", "утро"],
      "chords": ["G", "D", "Em", "C"],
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
- `idx` уникален, если задан (печатный номер: `SB-001`, `PV-693`);
- `title` не пустой (одинаковые названия в сборнике допустимы);
- `stanzas` не пуст, тип ∈ `stanza|refrain|bridge`;
- строки не пустые;
- `sheet`/`audio` — пути внутри `app/assets`, проверяются при сборке.

## Сборка

```bash
cd content_cli
PYTHONPATH=src python3 -m songbook_cli.cli build \
  --catalog ../content/demo/catalog.json \
  --out ../app/assets/seed \
  --audio-out ../app/assets/audio \
  --pack-id texts-ru-demo \
  --model ../app/assets/models/rubert-tiny2-int8.onnx \
  --vocab ../app/assets/models/vocab.txt
```

`--model` и `--vocab` включают расчёт семантических векторов. Нужны `numpy` и
`onnxruntime` (`pip install -e "content_cli[semantic]"`). Если их нет, сборка
предупредит и создаст сид без таблицы `song_embedding` — приложение перейдёт на TF-IDF.

Или из корня: `make content`.

Результат:

| Файл | Что внутри |
|---|---|
| `app/assets/seed/songs.sqlite` | `song` (`idx`, `credit`, `sheet`, `audio`), `stanza`, `tag`, `song_fts`, `song_term`, `term_idf`, `song_norm`, `song_embedding` |
| `app/assets/audio/sb-XXX.wav` | 10 демо-дорожек (синтез по аккордам, 22 кГц, моно) |
| `app/assets/sheets/PV-XXX.pdf` | 800 официальных листов импортированной коллекции |
| `app/assets/seed/pack.json` | манифест: версия, размеры, `sha256`, список файлов, блок `ai` (модель, размерность) |

Сборка детерминирована: `built_at` фиксирован, аудио синтезируется без случайности,
поэтому хэш меняется только при изменении контента — это основа дельта-обновлений.

`--audio-out` необязателен: без него собирается только текстовая часть,
а `song.audio` остаётся `NULL`.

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

Коллекция №4 «Песни Христиан, Том 1 (Песнь Возрождения)» добавлена отдельным
каталогом `content/msc/catalog.json` (800 песен `PV-001`–`PV-800` + 10 демо).
Права подтверждены владельцем проекта; подробности и команды — в
[`content/msc/README.md`](../content/msc/README.md).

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
PYTHONPATH=src python3 -m songbook_cli.cli validate --catalog ../content/demo/catalog.json
PYTHONPATH=src python3 -m songbook_cli.cli stats --db ../app/assets/seed/songs.sqlite
```

## Как добавить песню

1. Добавить объект в `content/demo/catalog.json` (или в свой файл каталога).
2. Запустить `validate`, затем `make content`.
3. `flutter test` — проверки БД подхватят новый сид.
4. Для реального релиза: загрузить `songs.sqlite`, аудио и `pack.json` в R2, обновить запись
   `pack` в D1 (эндпоинт публикации паков добавляется на этапе v1.0).

## Как заменить демо-аудио на реальные записи

1. Положить файлы в `app/assets/audio/` (AAC/M4A предпочтительнее WAV по размеру).
2. В каталоге указать соответствие номер → файл (поле появится в реальном каталоге),
   либо временно прописать `song.audio` при сборке.
3. Пересобрать сид; схема и плеер не меняются.

Права: аудио и тексты публикуются только с разрешения правообладателя.

## Будущее расширение

- Ноты: PDF (партии для инструментов) и MusicXML (транспонирование на клиенте).
- Аудио-пак отдельно от текстового, чтобы не перекачивать тексты при обновлении записей.
- Оценка recall@10 на реальном каталоге и, при необходимости, модель побольше или
  дообучение на парах «запрос → песня».
