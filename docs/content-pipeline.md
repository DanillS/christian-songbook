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
      "title": "…",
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

- `number` уникален и > 0;
- `title` не пустой и не дублируется;
- `stanzas` не пуст, тип ∈ `stanza|refrain|bridge`;
- строки не пустые.

## Сборка

```bash
cd content_cli
PYTHONPATH=src python3 -m songbook_cli.cli build \
  --catalog ../content/demo/catalog.json \
  --out ../app/assets/seed \
  --pack-id texts-ru-demo
```

Результат:

| Файл | Что внутри |
|---|---|
| `app/assets/seed/songs.sqlite` | `song`, `stanza`, `tag`, `song_fts`, `song_term`, `term_idf`, `song_norm` |
| `app/assets/seed/pack.json` | манифест: версия, размеры, `sha256`, версия ИИ-модели |

Сборка детерминирована: `built_at` фиксирован, поэтому хэш меняется только при изменении контента — это основа дельта-обновлений.

## Проверка

```bash
PYTHONPATH=src python3 -m songbook_cli.cli validate --catalog ../content/demo/catalog.json
PYTHONPATH=src python3 -m songbook_cli.cli stats --db ../app/assets/seed/songs.sqlite
```

## Как добавить песню

1. Добавить объект в `content/demo/catalog.json` (или в свой файл каталога).
2. Запустить `validate`, затем `build`.
3. `flutter test` — проверки БД подхватят новый сид.
4. Для реального релиза: загрузить `songs.sqlite` + `pack.json` в R2, обновить запись `pack` в D1
   (эндпоинт публикации паков добавляется на этапе v1.0).

## Будущее расширение

- Аудио: AAC/M4A, отдельный пак `audio-<collection>`.
- Ноты: PDF (партии для инструментов) и MusicXML (транспонирование на клиенте).
- Эмбеддинги: ONNX `rubert-tiny2` → `vectors.f16`; поле `ai.model` в манифесте уже есть.
