CREATE TABLE IF NOT EXISTS reward_events (
  transaction_id TEXT NOT NULL,
  event_status TEXT NOT NULL CHECK(event_status IN ('1','2')),
  user_id TEXT NOT NULL,
  reward_decimal TEXT NOT NULL,
  received_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  PRIMARY KEY(transaction_id,event_status)
);
CREATE INDEX IF NOT EXISTS reward_events_user ON reward_events(user_id);
