CREATE TABLE IF NOT EXISTS scores (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  device TEXT NOT NULL,
  name TEXT NOT NULL,
  mode TEXT NOT NULL,
  lang TEXT NOT NULL,
  season TEXT NOT NULL,
  score INTEGER NOT NULL DEFAULT 0,
  updated_at TEXT NOT NULL
);

CREATE UNIQUE INDEX IF NOT EXISTS idx_scores_device
  ON scores(device, mode, lang, season);

CREATE INDEX IF NOT EXISTS idx_scores_board
  ON scores(mode, lang, season, score DESC);
