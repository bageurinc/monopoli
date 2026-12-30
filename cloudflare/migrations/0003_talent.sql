-- Preferensi dapat disimpan sebelum pemain punya riwayat atau nama.
CREATE TABLE talent_preferences (
    uid TEXT PRIMARY KEY,
    talent INTEGER NOT NULL CHECK (talent BETWEEN 0 AND 5)
) WITHOUT ROWID;
