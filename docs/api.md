# API

Базовый URL: `https://<worker>.workers.dev`

Аутентификация: `Authorization: Bearer <token>` (кроме `/health`, `/packs`, `/auth/*`).
Админ: `X-Admin-Token: <ADMIN_TOKEN>`.

## Health

```http
GET /health
→ 200 { "ok": true, "time": "2026-12-02T18:00:00.000Z" }
```

## Пакеты контента

```http
GET /packs
→ 200 {
  "items": [
    { "id": "texts-ru-demo", "kind": "texts+audio", "version": "abc123", "schema": 1,
      "manifest": { "files": [{ "path": "songs.sqlite", "sha256": "…", "bytes": 180224 },
                              { "path": "audio/sb-001.wav", "sha256": "…", "bytes": 819200 }] },
      "publishedAt": 1700000000 }
  ]
}
```

## Вход

```http
POST /auth/anonymous
Content-Type: application/json

{ "deviceId": "install-uuid-1234" }

→ 200 { "token": "<jwt-like>", "userId": "dev_install-uuid-1234" }
```

## Синхронизация

```http
GET /sync?since=1700000000
→ 200 {
  "cursor": 1700000123,
  "since": 1700000000,
  "favorites": [{ "song_id": 5, "created_at": 1700000100 }],
  "collections": [{ "id": "uuid", "title": "Воскресение", "is_public": 0, "updated_at": 1700000110 }],
  "collectionItems": [{ "collection_id": "uuid", "song_id": 5, "position": 1, "key_override": null }],
  "packs": [{ "id": "texts-ru-demo", "version": "abc123", "published_at": 1700000000 }]
}
```

## Избранное

```http
GET    /favorites
POST   /favorites            { "songId": 5 }
DELETE /favorites/5
```

## Сборники

```http
GET  /collections
POST /collections
{
  "title": "Пасхальное служение",
  "items": [{ "songId": 6, "position": 1, "key": "A" }]
}
→ 201 { "id": "uuid" }

POST /collections/:id/share
→ 200 { "slug": "ab12cd34" }
```

## Заявки (UGC)

```http
POST /submissions
{
  "type": "song_text",
  "payload": { "title": "…", "stanzas": ["…"] }
}
→ 201 { "id": "uuid", "status": "pending" }

GET /submissions/mine
→ 200 { "items": [{ "id": "uuid", "type": "song_text", "status": "pending", "created_at": … }] }
```

Допустимые типы: `song_text`, `translation`, `sheet`, `audio`.
Статусы: `pending` → `approved` | `rejected` | `changes_requested`.

## Админ / бот

```http
GET  /admin/submissions?status=pending
POST /admin/submissions/:id/approve
POST /admin/submissions/:id/reject            { "comment": "дубль №12" }
POST /admin/submissions/:id/request_changes   { "comment": "поправьте припев" }
```

## Коды ошибок

| Код | Значение |
|---|---|
| 400 | невалидное тело (zod) |
| 401 | нет/просрочен токен |
| 403 | нет админ-доступа |
| 404 | маршрут не найден |
| 500 | внутренняя ошибка (логи в `wrangler tail`) |

## Как это использует приложение

`SyncService` (Flutter) выполняет за один проход:

1. `POST /auth/anonymous` — если токена ещё нет (device-id из SharedPreferences).
2. `POST /favorites` — для каждого локального избранного (идемпотентно).
3. `POST /collections` — для сборников без `remote_id`; серверный id сохраняется локально.
4. `POST /submissions` — для заявок в статусе `queued`; локальный статус → `pending`.
5. `GET /sync` — новые избранные и сборники с других устройств.
6. `GET /submissions/mine` — актуальные статусы и комментарии редактора.

Ошибки сети не блокируют приложение: очередь остаётся локально и повторяется
при следующей синхронизации.
