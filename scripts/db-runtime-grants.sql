REVOKE ALL ON ALL TABLES IN SCHEMA public FROM PUBLIC;
REVOKE ALL ON ALL TABLES IN SCHEMA public FROM "moment_app";
REVOKE ALL ON ALL SEQUENCES IN SCHEMA public FROM PUBLIC;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA public FROM "moment_app";

-- Explicitly protect Prisma migration history
REVOKE ALL ON TABLE "_prisma_migrations" FROM "moment_app";

-- Runtime DML on business tables (no DDL, no TRUNCATE, no REFERENCES, no TRIGGER)
GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE
  "users",
  "user_profiles",
  "user_settings",
  "devices",
  "sessions",
  "refresh_tokens",
  "verification_codes",
  "friend_requests",
  "friendships",
  "user_blocks",
  "media_assets",
  "media_variants",
  "moments",
  "moment_recipients",
  "moment_views",
  "moment_reactions",
  "notifications",
  "notification_deliveries",
  "outbox_events",
  "idempotency_keys",
  "sync_events"
TO "moment_app";

-- Audit logs are append-only for runtime
GRANT SELECT, INSERT ON TABLE "audit_logs" TO "moment_app";
