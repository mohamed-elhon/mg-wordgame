const MODES = new Set(['classic', 'endless', 'speed', 'expert', 'zen', 'daily']);
const LANGS = new Set(['ar', 'en']);

function cors() {
  return {
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Methods': 'GET,POST,OPTIONS',
    'Access-Control-Allow-Headers': 'Content-Type',
  };
}

function json(data, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { 'Content-Type': 'application/json; charset=utf-8', ...cors() },
  });
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);

    if (request.method === 'OPTIONS') {
      return new Response(null, { status: 204, headers: cors() });
    }

    if (url.pathname === '/api/health') {
      return json({ ok: true });
    }

    if (request.method === 'GET' && url.pathname === '/api/leaderboard') {
      const mode = String(url.searchParams.get('mode') || 'classic');
      const lang = String(url.searchParams.get('lang') || 'ar');
      const season = String(url.searchParams.get('season') || '');
      const rawLimit = parseInt(url.searchParams.get('limit') || '20', 10);
      const limit = Math.min(Math.max(Number.isFinite(rawLimit) ? rawLimit : 20, 1), 100);
      if (!MODES.has(mode) || !LANGS.has(lang) || !/^\d{4}-W\d{2}$/.test(season)) {
        return json({ error: 'bad_request' }, 400);
      }
      const { results } = await env.DB.prepare(
        'SELECT name, score, updated_at FROM scores WHERE mode = ? AND lang = ? AND season = ? ORDER BY score DESC, updated_at ASC LIMIT ?'
      )
        .bind(mode, lang, season, limit)
        .all();
      return json({ entries: results || [] });
    }

    if (request.method === 'POST' && url.pathname === '/api/score') {
      let body;
      try {
        body = await request.json();
      } catch (_) {
        return json({ error: 'bad_json' }, 400);
      }
      const name = String(body.name || '').trim().slice(0, 16);
      const mode = String(body.mode || '');
      const lang = String(body.lang || '');
      const season = String(body.season || '');
      const device = String(body.device || '').trim().slice(0, 64);
      const score = Number(body.score);
      if (
        !name ||
        !MODES.has(mode) ||
        !LANGS.has(lang) ||
        !/^\d{4}-W\d{2}$/.test(season) ||
        device.length < 8 ||
        !Number.isInteger(score) ||
        score < 0 ||
        score > 100000
      ) {
        return json({ error: 'bad_request' }, 400);
      }
      const now = new Date().toISOString();
      await env.DB.prepare(
        `INSERT INTO scores (device, name, mode, lang, season, score, updated_at)
         VALUES (?, ?, ?, ?, ?, ?, ?)
         ON CONFLICT(device, mode, lang, season) DO UPDATE SET
           name = excluded.name,
           score = CASE WHEN excluded.score > scores.score THEN excluded.score ELSE scores.score END,
           updated_at = excluded.updated_at`
      )
        .bind(device, name, mode, lang, season, score, now)
        .run();
      return json({ ok: true });
    }

    return json({ error: 'not_found' }, 404);
  },
};
