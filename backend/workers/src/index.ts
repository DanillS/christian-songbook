/**
 * Songbook API — Cloudflare Workers + D1 + R2.
 *
 * Deliberately small: content lives in packs (R2), this service only keeps
 * accounts, sync cursors, personal data and the moderation queue.
 */
import { Hono } from 'hono';
import { cors } from 'hono/cors';
import { z } from 'zod';

type Env = {
  DB: D1Database;
  MEDIA: R2Bucket;
  ADMIN_TOKEN: string;
  AUTH_SECRET?: string;
};

type Variables = { userId: string };

const app = new Hono<{ Bindings: Env; Variables: Variables }>();

app.use('*', cors({ origin: '*', allowHeaders: ['Content-Type', 'Authorization', 'X-Admin-Token'] }));

// ---------------------------------------------------------------------------
// Token helpers (HMAC-SHA256, stateless JWT-like)
// ---------------------------------------------------------------------------

const encoder = new TextEncoder();

function toBase64Url(bytes: Uint8Array): string {
  let binary = '';
  for (const byte of bytes) binary += String.fromCharCode(byte);
  return btoa(binary).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
}

function fromBase64Url(value: string): Uint8Array {
  const padded = value.replace(/-/g, '+').replace(/_/g, '/');
  const binary = atob(padded + '='.repeat((4 - (padded.length % 4)) % 4));
  return Uint8Array.from(binary, (char) => char.charCodeAt(0));
}

async function hmac(secret: string, data: string): Promise<Uint8Array> {
  const key = await crypto.subtle.importKey(
    'raw',
    encoder.encode(secret),
    { name: 'HMAC', hash: 'SHA-256' },
    false,
    ['sign'],
  );
  const signature = await crypto.subtle.sign('HMAC', key, encoder.encode(data));
  return new Uint8Array(signature);
}

const secretOf = (env: Env) => env.AUTH_SECRET ?? env.ADMIN_TOKEN;

/** Constant-time string comparison for signatures and admin tokens. */
function timingSafeEqual(a: string, b: string): boolean {
  if (a.length !== b.length) return false;
  let diff = 0;
  for (let i = 0; i < a.length; i++) {
    diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  }
  return diff === 0;
}

async function issueToken(userId: string, env: Env): Promise<string> {
  const header = toBase64Url(encoder.encode(JSON.stringify({ alg: 'HS256', typ: 'JWT' })));
  const payload = toBase64Url(
    encoder.encode(
      JSON.stringify({ sub: userId, iat: Math.floor(Date.now() / 1000), exp: Math.floor(Date.now() / 1000) + 60 * 60 * 24 * 90 }),
    ),
  );
  const signature = toBase64Url(await hmac(secretOf(env), `${header}.${payload}`));
  return `${header}.${payload}.${signature}`;
}

async function verifyToken(token: string, env: Env): Promise<string | null> {
  const [header, payload, signature] = token.split('.');
  if (!header || !payload || !signature) return null;
  const expected = toBase64Url(await hmac(secretOf(env), `${header}.${payload}`));
  if (!timingSafeEqual(expected, signature)) return null;
  try {
    const data = JSON.parse(new TextDecoder().decode(fromBase64Url(payload))) as {
      sub?: string;
      exp?: number;
    };
    if (!data.sub || !data.exp || data.exp < Date.now() / 1000) return null;
    return data.sub;
  } catch {
    return null;
  }
}

app.use('/collections/*', authMiddleware);
app.use('/collections', authMiddleware);
app.use('/favorites/*', authMiddleware);
app.use('/favorites', authMiddleware);
app.use('/submissions/*', authMiddleware);
app.use('/submissions', authMiddleware);
app.use('/sync', authMiddleware);

async function authMiddleware(c: any, next: () => Promise<void>) {
  const header = c.req.header('Authorization') ?? '';
  const token = header.startsWith('Bearer ') ? header.slice(7) : '';
  const userId = await verifyToken(token, c.env as Env);
  if (!userId) return c.json({ error: 'unauthorized' }, 401);
  c.set('userId', userId);
  await next();
}

// ---------------------------------------------------------------------------
// Health & packs
// ---------------------------------------------------------------------------

app.get('/health', (c) => c.json({ ok: true, time: new Date().toISOString() }));

app.get('/packs', async (c) => {
  const rows = await c.env.DB.prepare('SELECT id, kind, version, schema, manifest, published_at FROM pack ORDER BY published_at DESC').all();
  return c.json({
    items: (rows.results ?? []).map((row: any) => ({
      id: row.id,
      kind: row.kind,
      version: row.version,
      schema: row.schema,
      manifest: JSON.parse(row.manifest),
      publishedAt: row.published_at,
    })),
  });
});

// ---------------------------------------------------------------------------
// Auth
// ---------------------------------------------------------------------------

const anonymousSchema = z.object({ deviceId: z.string().min(8).max(128) });

app.post('/auth/anonymous', async (c) => {
  const parsed = anonymousSchema.safeParse(await c.req.json().catch(() => null));
  if (!parsed.success) return c.json({ error: 'invalid_body' }, 400);

  const userId = `dev_${parsed.data.deviceId}`;
  const now = Math.floor(Date.now() / 1000);
  await c.env.DB.prepare('INSERT OR IGNORE INTO user(id, created_at) VALUES (?, ?)').bind(userId, now).run();
  return c.json({ token: await issueToken(userId, c.env), userId });
});

// ---------------------------------------------------------------------------
// Sync
// ---------------------------------------------------------------------------

app.get('/sync', async (c) => {
  const userId = c.get('userId');
  const since = Number(c.req.query('since') ?? 0) || 0;

  const [favorites, collections, items, packs] = await Promise.all([
    c.env.DB.prepare('SELECT song_id, created_at FROM favorite WHERE user_id = ?').bind(userId).all(),
    c.env.DB.prepare('SELECT id, title, is_public, share_slug, updated_at FROM collection WHERE owner_id = ?').bind(userId).all(),
    c.env.DB.prepare(
      'SELECT ci.collection_id, ci.song_id, ci.position, ci.key_override FROM collection_item ci JOIN collection c ON c.id = ci.collection_id WHERE c.owner_id = ?',
    )
      .bind(userId)
      .all(),
    c.env.DB.prepare('SELECT id, version, published_at FROM pack ORDER BY published_at DESC').all(),
  ]);

  return c.json({
    cursor: Math.floor(Date.now() / 1000),
    since,
    favorites: favorites.results ?? [],
    collections: collections.results ?? [],
    collectionItems: items.results ?? [],
    packs: packs.results ?? [],
  });
});

// ---------------------------------------------------------------------------
// Favorites
// ---------------------------------------------------------------------------

app.get('/favorites', async (c) => {
  const rows = await c.env.DB.prepare('SELECT song_id, created_at FROM favorite WHERE user_id = ? ORDER BY created_at DESC')
    .bind(c.get('userId'))
    .all();
  return c.json({ items: rows.results ?? [] });
});

app.post('/favorites', async (c) => {
  const parsed = z.object({ songId: z.number().int().positive() }).safeParse(await c.req.json().catch(() => null));
  if (!parsed.success) return c.json({ error: 'invalid_body' }, 400);
  await c.env.DB.prepare('INSERT OR REPLACE INTO favorite(user_id, song_id, created_at) VALUES (?, ?, ?)')
    .bind(c.get('userId'), parsed.data.songId, Math.floor(Date.now() / 1000))
    .run();
  return c.json({ ok: true });
});

app.delete('/favorites/:songId', async (c) => {
  const songId = Number(c.req.param('songId'));
  if (!Number.isInteger(songId)) return c.json({ error: 'invalid_song_id' }, 400);
  await c.env.DB.prepare('DELETE FROM favorite WHERE user_id = ? AND song_id = ?')
    .bind(c.get('userId'), songId)
    .run();
  return c.json({ ok: true });
});

// ---------------------------------------------------------------------------
// Collections
// ---------------------------------------------------------------------------

app.get('/collections', async (c) => {
  const rows = await c.env.DB.prepare(
    'SELECT c.id, c.title, c.is_public, c.share_slug, c.updated_at, (SELECT COUNT(*) FROM collection_item ci WHERE ci.collection_id = c.id) AS count FROM collection c WHERE c.owner_id = ? ORDER BY c.updated_at DESC',
  )
    .bind(c.get('userId'))
    .all();
  return c.json({ items: rows.results ?? [] });
});

const collectionSchema = z.object({
  title: z.string().min(1).max(120),
  items: z.array(z.object({ songId: z.number().int().positive(), position: z.number().int().min(1), key: z.string().max(8).optional() })).default([]),
});

app.post('/collections', async (c) => {
  const parsed = collectionSchema.safeParse(await c.req.json().catch(() => null));
  if (!parsed.success) return c.json({ error: 'invalid_body' }, 400);

  const id = crypto.randomUUID();
  const now = Math.floor(Date.now() / 1000);
  await c.env.DB.prepare('INSERT INTO collection(id, owner_id, title, created_at, updated_at) VALUES (?, ?, ?, ?, ?)')
    .bind(id, c.get('userId'), parsed.data.title, now, now)
    .run();

  const seenSongs = new Set<number>();
  for (const item of parsed.data.items) {
    // `collection_item` is keyed by (collection_id, song_id); silently skip
    // duplicates instead of failing the whole request with a 500.
    if (seenSongs.has(item.songId)) continue;
    seenSongs.add(item.songId);
    await c.env.DB.prepare('INSERT INTO collection_item(collection_id, song_id, position, key_override) VALUES (?, ?, ?, ?)')
      .bind(id, item.songId, item.position, item.key ?? null)
      .run();
  }

  return c.json({ id }, 201);
});

app.post('/collections/:id/share', async (c) => {
  const id = c.req.param('id');
  const owned = await c.env.DB.prepare('SELECT id FROM collection WHERE id = ? AND owner_id = ?')
    .bind(id, c.get('userId'))
    .first();
  if (!owned) return c.json({ error: 'not_found' }, 404);

  const slug = crypto.randomUUID().slice(0, 8);
  await c.env.DB.prepare('UPDATE collection SET is_public = 1, share_slug = ?, updated_at = ? WHERE id = ? AND owner_id = ?')
    .bind(slug, Math.floor(Date.now() / 1000), id, c.get('userId'))
    .run();
  return c.json({ slug });
});

// ---------------------------------------------------------------------------
// Submissions (UGC)
// ---------------------------------------------------------------------------

const submissionSchema = z.object({
  type: z.enum(['song_text', 'translation', 'sheet', 'audio']),
  payload: z.record(z.unknown()),
});

app.post('/submissions', async (c) => {
  const parsed = submissionSchema.safeParse(await c.req.json().catch(() => null));
  if (!parsed.success) return c.json({ error: 'invalid_body', details: parsed.error.flatten() }, 400);

  const id = crypto.randomUUID();
  const now = Math.floor(Date.now() / 1000);
  await c.env.DB.prepare(
    'INSERT INTO submission(id, author_id, type, payload, status, created_at, updated_at) VALUES (?, ?, ?, ?, ?, ?, ?)',
  )
    .bind(id, c.get('userId'), parsed.data.type, JSON.stringify(parsed.data.payload), 'pending', now, now)
    .run();

  return c.json({ id, status: 'pending' }, 201);
});

app.get('/submissions/mine', async (c) => {
  const rows = await c.env.DB.prepare('SELECT id, type, status, moderator_comment, created_at FROM submission WHERE author_id = ? ORDER BY created_at DESC')
    .bind(c.get('userId'))
    .all();
  return c.json({ items: rows.results ?? [] });
});

// ---------------------------------------------------------------------------
// Admin (used by the Telegram bot; protect with X-Admin-Token)
// ---------------------------------------------------------------------------

function requireAdmin(c: any): boolean {
  return timingSafeEqual(c.req.header('X-Admin-Token') ?? '', c.env.ADMIN_TOKEN);
}

app.get('/admin/submissions', async (c) => {
  if (!requireAdmin(c)) return c.json({ error: 'forbidden' }, 403);
  const status = c.req.query('status') ?? 'pending';
  const rows = await c.env.DB.prepare(
    'SELECT id, author_id, type, payload, status, created_at FROM submission WHERE status = ? ORDER BY created_at LIMIT 50',
  )
    .bind(status)
    .all();
  return c.json({
    items: (rows.results ?? []).map((row: any) => ({ ...row, payload: JSON.parse(row.payload) })),
  });
});

app.post('/admin/submissions/:id/:decision', async (c) => {
  if (!requireAdmin(c)) return c.json({ error: 'forbidden' }, 403);

  const id = c.req.param('id');
  const decision = c.req.param('decision');
  const allowed = new Set(['approve', 'reject', 'request_changes']);
  if (!allowed.has(decision)) return c.json({ error: 'invalid_decision' }, 400);

  const status = decision === 'approve' ? 'approved' : decision === 'reject' ? 'rejected' : 'changes_requested';
  const body = await c.req.json().catch(() => ({}));
  const comment = typeof body?.comment === 'string' ? body.comment.slice(0, 1000) : null;

  const updated = await c.env.DB.prepare('UPDATE submission SET status = ?, moderator_comment = ?, updated_at = ? WHERE id = ?')
    .bind(status, comment, Math.floor(Date.now() / 1000), id)
    .run();
  if (((updated.meta as { changes?: number }).changes ?? 0) === 0) {
    return c.json({ error: 'not_found' }, 404);
  }

  await c.env.DB.prepare('INSERT INTO audit_log(actor_id, action, entity, entity_id, created_at) VALUES (?, ?, ?, ?, ?)')
    .bind('admin', decision, 'submission', id, Math.floor(Date.now() / 1000))
    .run();

  return c.json({ id, status });
});

app.notFound((c) => c.json({ error: 'not_found' }, 404));
app.onError((error, c) => {
  console.error(error);
  return c.json({ error: 'internal_error' }, 500);
});

export default app;
