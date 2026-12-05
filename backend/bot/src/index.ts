/**
 * Moderation bot: lists pending user submissions and approves/rejects them.
 * Free to run: only needs a Telegram token and the API URL.
 */
import { Bot, InlineKeyboard } from 'grammy';

const BOT_TOKEN = process.env.BOT_TOKEN;
const API_URL = (process.env.API_URL ?? '').replace(/\/$/, '');
const ADMIN_TOKEN = process.env.ADMIN_TOKEN ?? '';

if (!BOT_TOKEN || !API_URL || !ADMIN_TOKEN) {
  console.error('BOT_TOKEN, API_URL and ADMIN_TOKEN are required (see .env.example)');
  process.exit(1);
}

type Submission = {
  id: string;
  author_id: string;
  type: string;
  payload: Record<string, unknown>;
  created_at: number;
};

const api = {
  async pending(): Promise<Submission[]> {
    const response = await fetch(`${API_URL}/admin/submissions?status=pending`, {
      headers: { 'X-Admin-Token': ADMIN_TOKEN },
    });
    if (!response.ok) throw new Error(`API ${response.status}`);
    const data = (await response.json()) as { items: Submission[] };
    return data.items;
  },

  async decide(id: string, decision: 'approve' | 'reject' | 'request_changes', comment?: string) {
    const response = await fetch(`${API_URL}/admin/submissions/${id}/${decision}`, {
      method: 'POST',
      headers: { 'X-Admin-Token': ADMIN_TOKEN, 'Content-Type': 'application/json' },
      body: JSON.stringify({ comment }),
    });
    if (!response.ok) throw new Error(`API ${response.status}`);
  },
};

const bot = new Bot(BOT_TOKEN);

bot.command('start', (ctx) =>
  ctx.reply(
    'Модерация сборника.\n\n/pending — заявки в очереди\n/stats — состояние API',
  ),
);

bot.command('stats', async (ctx) => {
  try {
    const response = await fetch(`${API_URL}/health`);
    await ctx.reply(response.ok ? 'API доступен.' : `API ответил ${response.status}`);
  } catch (error) {
    await ctx.reply(`API недоступен: ${String(error)}`);
  }
});

bot.command('pending', async (ctx) => {
  let items: Submission[];
  try {
    items = await api.pending();
  } catch (error) {
    await ctx.reply(`Ошибка: ${String(error)}`);
    return;
  }

  if (items.length === 0) {
    await ctx.reply('Очередь пуста.');
    return;
  }

  for (const item of items) {
    const preview = JSON.stringify(item.payload, null, 2).slice(0, 1200);
    const keyboard = new InlineKeyboard()
      .text('✅ Опубликовать', `approve:${item.id}`)
      .text('✏️ На правки', `request_changes:${item.id}`)
      .row()
      .text('❌ Отклонить', `reject:${item.id}`);

    await ctx.reply(
      `#${item.id.slice(0, 8)} · ${item.type}\nавтор: ${item.author_id}\n\n${preview}`,
      { reply_markup: keyboard },
    );
  }
});

for (const decision of ['approve', 'reject', 'request_changes'] as const) {
  bot.callbackQuery(new RegExp(`^${decision}:(.+)$`), async (ctx) => {
    const id = ctx.match?.[1];
    if (!id) {
      await ctx
        .answerCallbackQuery({ text: 'Некорректная заявка', show_alert: true })
        .catch(() => {});
      return;
    }

    try {
      await api.decide(id, decision);
    } catch (error) {
      await ctx
        .answerCallbackQuery({
          text: `Не удалось: ${String(error)}`,
          show_alert: true,
        })
        .catch(() => {});
      return;
    }

    await ctx.answerCallbackQuery();
    const label =
      decision === 'approve' ? '✅ опубликовано' : decision === 'reject' ? '❌ отклонено' : '✏️ отправлено на правки';
    try {
      await ctx.editMessageText(`${ctx.msg?.text ?? ''}\n\n— ${label}`, {
        // An empty keyboard explicitly removes the decision buttons.
        reply_markup: new InlineKeyboard(),
      });
    } catch (error) {
      console.error('failed to update moderation message', error);
    }
  });
}

bot.catch((error) => console.error('bot error', error));

bot.start();
console.log('Moderation bot is running.');
