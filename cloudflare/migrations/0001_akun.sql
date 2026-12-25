-- Akun pemain, riwayat permainan online, dan poin peringkat.
-- uid berasal dari Firebase dan tidak pernah dikirim ke pemain lain.
CREATE TABLE players (
	uid TEXT PRIMARY KEY,
	name TEXT NOT NULL,
	created_at INTEGER NOT NULL
) WITHOUT ROWID;

-- players: JSON berurutan dari juara, [{name, bot, char, place, worth, out}].
CREATE TABLE games (
	id TEXT PRIMARY KEY,
	ended_at INTEGER NOT NULL,
	mode TEXT NOT NULL,
	round_limit INTEGER NOT NULL,
	reason TEXT NOT NULL,
	players TEXT NOT NULL
) WITHOUT ROWID;

-- Satu baris per akun per permainan. seat menunjuk ke isi games.players.
-- day memakai tanggal WIB.
CREATE TABLE results (
	game_id TEXT NOT NULL REFERENCES games (id),
	uid TEXT NOT NULL REFERENCES players (uid),
	seat INTEGER NOT NULL,
	place INTEGER NOT NULL,
	points INTEGER NOT NULL,
	away INTEGER NOT NULL,
	ended_at INTEGER NOT NULL,
	day TEXT NOT NULL,
	PRIMARY KEY (game_id, uid)
) WITHOUT ROWID;
CREATE INDEX results_history ON results (uid, ended_at DESC);
CREATE INDEX results_day ON results (day, uid);

-- Jumlah siap baca untuk peringkat. period: bulan '2026-12', atau 'semua'.
CREATE TABLE scores (
	period TEXT NOT NULL,
	uid TEXT NOT NULL REFERENCES players (uid),
	points INTEGER NOT NULL,
	games INTEGER NOT NULL,
	wins INTEGER NOT NULL,
	PRIMARY KEY (period, uid)
) WITHOUT ROWID;
CREATE INDEX scores_rank ON scores (period, points DESC, wins DESC);
