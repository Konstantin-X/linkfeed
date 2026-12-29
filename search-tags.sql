-- Tags: removed together with their link
CREATE TABLE IF NOT EXISTS link_tags (
  link_id INTEGER NOT NULL REFERENCES links(id) ON DELETE CASCADE,
  tag     TEXT NOT NULL,
  PRIMARY KEY (link_id, tag)
);
CREATE INDEX IF NOT EXISTS link_tags_tag ON link_tags(tag);

-- Full-text search (case-insensitive, including non-Latin scripts)
CREATE VIRTUAL TABLE IF NOT EXISTS links_fts USING fts5(
  title, description, url, content='links', content_rowid='id'
);
CREATE TRIGGER IF NOT EXISTS links_ai AFTER INSERT ON links BEGIN
  INSERT INTO links_fts(rowid, title, description, url) VALUES (new.id, new.title, new.description, new.url);
END;
CREATE TRIGGER IF NOT EXISTS links_ad AFTER DELETE ON links BEGIN
  INSERT INTO links_fts(links_fts, rowid, title, description, url) VALUES ('delete', old.id, old.title, old.description, old.url);
END;
CREATE TRIGGER IF NOT EXISTS links_au AFTER UPDATE OF title, description, url ON links BEGIN
  INSERT INTO links_fts(links_fts, rowid, title, description, url) VALUES ('delete', old.id, old.title, old.description, old.url);
  INSERT INTO links_fts(rowid, title, description, url) VALUES (new.id, new.title, new.description, new.url);
END;
-- Index the links that are already saved
INSERT INTO links_fts(links_fts) VALUES ('rebuild');
