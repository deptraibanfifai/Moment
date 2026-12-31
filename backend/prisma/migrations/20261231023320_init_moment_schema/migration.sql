-- CreateEnum
CREATE TYPE "account_state" AS ENUM ('pending', 'active', 'deleted');

-- CreateEnum
CREATE TYPE "client_platform" AS ENUM ('web', 'android', 'ios');

-- CreateEnum
CREATE TYPE "challenge_purpose" AS ENUM ('verify', 'reset');

-- CreateEnum
CREATE TYPE "request_state" AS ENUM ('pending', 'accepted', 'declined', 'cancelled');

-- CreateEnum
CREATE TYPE "media_kind" AS ENUM ('avatar', 'moment');

-- CreateEnum
CREATE TYPE "media_state" AS ENUM ('pending', 'uploaded', 'processing', 'ready', 'failed', 'deleted');

-- CreateEnum
CREATE TYPE "variant_kind" AS ENUM ('display', 'thumbnail');

-- CreateEnum
CREATE TYPE "notice_kind" AS ENUM ('moment', 'friend', 'reaction');

-- CreateEnum
CREATE TYPE "delivery_state" AS ENUM ('queued', 'sending', 'accepted', 'delivered', 'skipped', 'failed', 'uncertain');

-- CreateEnum
CREATE TYPE "job_stage" AS ENUM ('webhook', 'provider', 'socket', 'cleanup');

-- CreateEnum
CREATE TYPE "job_state" AS ENUM ('pending', 'processing', 'processed', 'retry', 'dead');

-- CreateEnum
CREATE TYPE "operation_state" AS ENUM ('running', 'succeeded', 'failed', 'uncertain');

-- CreateEnum
CREATE TYPE "change_action" AS ENUM ('upsert', 'remove', 'invalidate');

-- CreateTable
CREATE TABLE "users" (
    "id" UUID NOT NULL,
    "email_norm" VARCHAR(254),
    "password_hash" TEXT,
    "state" "account_state" NOT NULL DEFAULT 'pending',
    "verified_at" TIMESTAMPTZ(3),
    "deleted_at" TIMESTAMPTZ(3),
    "sync_head" BIGINT NOT NULL DEFAULT 0,
    "sync_floor" BIGINT NOT NULL DEFAULT 0,
    "created_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "users_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "user_profiles" (
    "user_id" UUID NOT NULL,
    "username" VARCHAR(24) NOT NULL,
    "display_name" VARCHAR(80) NOT NULL,
    "bio" VARCHAR(280),
    "avatar_id" UUID,
    "created_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "user_profiles_pkey" PRIMARY KEY ("user_id")
);

-- CreateTable
CREATE TABLE "user_settings" (
    "user_id" UUID NOT NULL,
    "searchable" BOOLEAN NOT NULL DEFAULT true,
    "allow_requests" BOOLEAN NOT NULL DEFAULT true,
    "push_moments" BOOLEAN NOT NULL DEFAULT false,
    "push_friends" BOOLEAN NOT NULL DEFAULT false,
    "push_reactions" BOOLEAN NOT NULL DEFAULT false,
    "theme" VARCHAR(10) NOT NULL DEFAULT 'system',
    "created_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "user_settings_pkey" PRIMARY KEY ("user_id")
);

-- CreateTable
CREATE TABLE "devices" (
    "id" UUID NOT NULL,
    "user_id" UUID NOT NULL,
    "installation_id" UUID NOT NULL,
    "platform" "client_platform" NOT NULL,
    "label" VARCHAR(80),
    "push_enabled" BOOLEAN NOT NULL DEFAULT false,
    "token_cipher" BYTEA,
    "token_digest" BYTEA,
    "token_version" INTEGER NOT NULL DEFAULT 0,
    "last_seen_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "created_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "devices_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "sessions" (
    "id" UUID NOT NULL,
    "device_id" UUID NOT NULL,
    "expires_at" TIMESTAMPTZ(3) NOT NULL,
    "revoked_at" TIMESTAMPTZ(3),
    "revoke_reason" VARCHAR(32),
    "last_used_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "created_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "sessions_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "refresh_tokens" (
    "id" UUID NOT NULL,
    "session_id" UUID NOT NULL,
    "generation" INTEGER NOT NULL DEFAULT 0,
    "token_hash" BYTEA NOT NULL,
    "used_at" TIMESTAMPTZ(3),
    "expires_at" TIMESTAMPTZ(3) NOT NULL,
    "created_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "refresh_tokens_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "verification_codes" (
    "id" UUID NOT NULL,
    "user_id" UUID NOT NULL,
    "purpose" "challenge_purpose" NOT NULL,
    "verifier" BYTEA,
    "issued_at" TIMESTAMPTZ(3),
    "expires_at" TIMESTAMPTZ(3),
    "attempts" SMALLINT NOT NULL DEFAULT 0,
    "closed_at" TIMESTAMPTZ(3),
    "consumed_at" TIMESTAMPTZ(3),
    "created_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "verification_codes_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "friend_requests" (
    "id" UUID NOT NULL,
    "sender_id" UUID NOT NULL,
    "receiver_id" UUID NOT NULL,
    "state" "request_state" NOT NULL DEFAULT 'pending',
    "resolved_at" TIMESTAMPTZ(3),
    "created_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "friend_requests_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "friendships" (
    "id" UUID NOT NULL,
    "low_id" UUID NOT NULL,
    "high_id" UUID NOT NULL,
    "started_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "ended_at" TIMESTAMPTZ(3),
    "end_reason" VARCHAR(16),

    CONSTRAINT "friendships_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "user_blocks" (
    "blocker_id" UUID NOT NULL,
    "blocked_id" UUID NOT NULL,
    "created_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "user_blocks_pkey" PRIMARY KEY ("blocker_id","blocked_id")
);

-- CreateTable
CREATE TABLE "media_assets" (
    "id" UUID NOT NULL,
    "owner_id" UUID NOT NULL,
    "kind" "media_kind" NOT NULL,
    "state" "media_state" NOT NULL DEFAULT 'pending',
    "source_key" VARCHAR(255),
    "source_mime" VARCHAR(64),
    "source_bytes" BIGINT,
    "source_width" INTEGER,
    "source_height" INTEGER,
    "source_checksum" BYTEA,
    "lease_id" UUID,
    "lease_until" TIMESTAMPTZ(3),
    "cleanup_at" TIMESTAMPTZ(3),
    "cleanup_attempts" INTEGER NOT NULL DEFAULT 0,
    "error_code" VARCHAR(48),
    "deleted_at" TIMESTAMPTZ(3),
    "purged_at" TIMESTAMPTZ(3),
    "created_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "media_assets_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "media_variants" (
    "asset_id" UUID NOT NULL,
    "kind" "variant_kind" NOT NULL,
    "storage_key" VARCHAR(255) NOT NULL,
    "mime_type" VARCHAR(64) NOT NULL,
    "byte_size" BIGINT NOT NULL,
    "width" INTEGER NOT NULL,
    "height" INTEGER NOT NULL,
    "checksum" BYTEA NOT NULL,
    "purged_at" TIMESTAMPTZ(3),
    "created_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "media_variants_pkey" PRIMARY KEY ("asset_id","kind")
);

-- CreateTable
CREATE TABLE "moments" (
    "id" UUID NOT NULL,
    "asset_id" UUID NOT NULL,
    "caption" TEXT,
    "text_color" VARCHAR(24),
    "background" VARCHAR(24),
    "published_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "deleted_at" TIMESTAMPTZ(3),
    "version" BIGINT NOT NULL DEFAULT 1,

    CONSTRAINT "moments_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "moment_recipients" (
    "moment_id" UUID NOT NULL,
    "user_id" UUID NOT NULL,
    "friendship_id" UUID NOT NULL,

    CONSTRAINT "moment_recipients_pkey" PRIMARY KEY ("moment_id","user_id")
);

-- CreateTable
CREATE TABLE "moment_views" (
    "moment_id" UUID NOT NULL,
    "user_id" UUID NOT NULL,
    "first_viewed_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "last_viewed_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "moment_views_pkey" PRIMARY KEY ("moment_id","user_id")
);

-- CreateTable
CREATE TABLE "moment_reactions" (
    "moment_id" UUID NOT NULL,
    "user_id" UUID NOT NULL,
    "emoji" VARCHAR(32),
    "version" BIGINT NOT NULL DEFAULT 1,
    "created_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "moment_reactions_pkey" PRIMARY KEY ("moment_id","user_id")
);

-- CreateTable
CREATE TABLE "notifications" (
    "id" UUID NOT NULL,
    "user_id" UUID NOT NULL,
    "actor_id" UUID NOT NULL,
    "kind" "notice_kind" NOT NULL,
    "moment_id" UUID,
    "request_id" UUID,
    "source_event_id" UUID NOT NULL,
    "read_at" TIMESTAMPTZ(3),
    "revoked_at" TIMESTAMPTZ(3),
    "created_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "notifications_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "notification_deliveries" (
    "id" UUID NOT NULL,
    "notification_id" UUID NOT NULL,
    "session_id" UUID NOT NULL,
    "token_version" INTEGER NOT NULL,
    "state" "delivery_state" NOT NULL DEFAULT 'queued',
    "provider_ref" VARCHAR(160),
    "accepted_at" TIMESTAMPTZ(3),
    "delivered_at" TIMESTAMPTZ(3),
    "error_code" VARCHAR(48),
    "created_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "notification_deliveries_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "outbox_events" (
    "id" UUID NOT NULL,
    "event_id" UUID NOT NULL,
    "event_type" VARCHAR(64) NOT NULL,
    "aggregate_type" VARCHAR(40) NOT NULL,
    "aggregate_id" UUID NOT NULL,
    "event_version" BIGINT NOT NULL,
    "stage" "job_stage" NOT NULL,
    "payload" JSONB NOT NULL DEFAULT '{}',
    "status" "job_state" NOT NULL DEFAULT 'pending',
    "retry_count" INTEGER NOT NULL DEFAULT 0,
    "next_retry_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "locked_at" TIMESTAMPTZ(3),
    "lease_until" TIMESTAMPTZ(3),
    "lease_id" UUID,
    "accepted_at" TIMESTAMPTZ(3),
    "processed_at" TIMESTAMPTZ(3),
    "error_code" VARCHAR(48),
    "created_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "outbox_events_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "idempotency_keys" (
    "scope_id" UUID NOT NULL,
    "operation" VARCHAR(48) NOT NULL,
    "key_id" UUID NOT NULL,
    "request_hash" BYTEA NOT NULL,
    "state" "operation_state" NOT NULL DEFAULT 'running',
    "result_id" UUID,
    "result_code" VARCHAR(40),
    "expires_at" TIMESTAMPTZ(3) NOT NULL,
    "created_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "idempotency_keys_pkey" PRIMARY KEY ("scope_id","operation","key_id")
);

-- CreateTable
CREATE TABLE "sync_events" (
    "user_id" UUID NOT NULL,
    "seq" BIGINT NOT NULL,
    "event_id" UUID NOT NULL,
    "entity_type" VARCHAR(40) NOT NULL,
    "entity_id" UUID,
    "action" "change_action" NOT NULL,
    "version" BIGINT NOT NULL,
    "created_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "sync_events_pkey" PRIMARY KEY ("user_id","seq")
);

-- CreateTable
CREATE TABLE "audit_logs" (
    "id" UUID NOT NULL,
    "request_id" UUID NOT NULL,
    "action" VARCHAR(64) NOT NULL,
    "outcome" VARCHAR(32) NOT NULL,
    "subject_ref" UUID,
    "created_at" TIMESTAMPTZ(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "audit_logs_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE UNIQUE INDEX "uq_users_email" ON "users"("email_norm");

-- CreateIndex
CREATE UNIQUE INDEX "uq_profiles_name" ON "user_profiles"("username");

-- CreateIndex
CREATE UNIQUE INDEX "uq_profiles_avatar" ON "user_profiles"("avatar_id");

-- CreateIndex
CREATE UNIQUE INDEX "uq_devices_token" ON "devices"("token_digest");

-- CreateIndex
CREATE UNIQUE INDEX "uq_devices_install" ON "devices"("user_id", "installation_id");

-- CreateIndex
CREATE INDEX "ix_sessions_device" ON "sessions"("device_id", "created_at" DESC);

-- CreateIndex
CREATE UNIQUE INDEX "uq_refresh_hash" ON "refresh_tokens"("token_hash");

-- CreateIndex
CREATE UNIQUE INDEX "uq_refresh_gen" ON "refresh_tokens"("session_id", "generation");

-- CreateIndex
CREATE INDEX "ix_codes_history" ON "verification_codes"("user_id", "purpose", "created_at" DESC);

-- CreateIndex
CREATE INDEX "ix_requests_to" ON "friend_requests"("receiver_id", "created_at" DESC, "id" DESC);

-- CreateIndex
CREATE INDEX "ix_requests_from" ON "friend_requests"("sender_id", "created_at" DESC, "id" DESC);

-- CreateIndex
CREATE INDEX "ix_blocks_target" ON "user_blocks"("blocked_id", "blocker_id");

-- CreateIndex
CREATE UNIQUE INDEX "uq_media_source" ON "media_assets"("source_key");

-- CreateIndex
CREATE INDEX "ix_media_owner" ON "media_assets"("owner_id", "created_at" DESC);

-- CreateIndex
CREATE UNIQUE INDEX "uq_variants_key" ON "media_variants"("storage_key");

-- CreateIndex
CREATE UNIQUE INDEX "uq_moments_asset" ON "moments"("asset_id");

-- CreateIndex
CREATE INDEX "ix_recipients_user" ON "moment_recipients"("user_id", "moment_id");

-- CreateIndex
CREATE INDEX "ix_recipients_epoch" ON "moment_recipients"("friendship_id", "moment_id");

-- CreateIndex
CREATE INDEX "ix_views_list" ON "moment_views"("moment_id", "first_viewed_at" DESC, "user_id" DESC);

-- CreateIndex
CREATE UNIQUE INDEX "uq_notices_event" ON "notifications"("user_id", "source_event_id");

-- CreateIndex
CREATE INDEX "ix_deliveries_session" ON "notification_deliveries"("session_id");

-- CreateIndex
CREATE UNIQUE INDEX "uq_deliveries_target" ON "notification_deliveries"("notification_id", "session_id");

-- CreateIndex
CREATE UNIQUE INDEX "uq_outbox_step" ON "outbox_events"("event_id", "stage", "aggregate_type", "aggregate_id");

-- CreateIndex
CREATE UNIQUE INDEX "uq_sync_event" ON "sync_events"("user_id", "event_id");

-- CreateIndex
CREATE INDEX "ix_audit_time" ON "audit_logs"("created_at");

-- CreateIndex
CREATE INDEX "ix_audit_request" ON "audit_logs"("request_id");

-- AddForeignKey
ALTER TABLE "user_profiles" ADD CONSTRAINT "fk_user_profiles_profile" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE RESTRICT;

-- AddForeignKey
ALTER TABLE "user_profiles" ADD CONSTRAINT "fk_user_profiles_avatar" FOREIGN KEY ("avatar_id") REFERENCES "media_assets"("id") ON DELETE RESTRICT ON UPDATE RESTRICT;

-- AddForeignKey
ALTER TABLE "user_settings" ADD CONSTRAINT "fk_user_settings_preferences" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE RESTRICT;

-- AddForeignKey
ALTER TABLE "devices" ADD CONSTRAINT "fk_devices_owns" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE RESTRICT;

-- AddForeignKey
ALTER TABLE "sessions" ADD CONSTRAINT "fk_sessions_signs" FOREIGN KEY ("device_id") REFERENCES "devices"("id") ON DELETE RESTRICT ON UPDATE RESTRICT;

-- AddForeignKey
ALTER TABLE "refresh_tokens" ADD CONSTRAINT "fk_refresh_tokens_rotates" FOREIGN KEY ("session_id") REFERENCES "sessions"("id") ON DELETE CASCADE ON UPDATE RESTRICT;

-- AddForeignKey
ALTER TABLE "verification_codes" ADD CONSTRAINT "fk_verification_codes_challenges" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE RESTRICT;

-- AddForeignKey
ALTER TABLE "friend_requests" ADD CONSTRAINT "fk_friend_requests_sends" FOREIGN KEY ("sender_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE RESTRICT;

-- AddForeignKey
ALTER TABLE "friend_requests" ADD CONSTRAINT "fk_friend_requests_receives" FOREIGN KEY ("receiver_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE RESTRICT;

-- AddForeignKey
ALTER TABLE "friendships" ADD CONSTRAINT "fk_friendships_first" FOREIGN KEY ("low_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE RESTRICT;

-- AddForeignKey
ALTER TABLE "friendships" ADD CONSTRAINT "fk_friendships_second" FOREIGN KEY ("high_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE RESTRICT;

-- AddForeignKey
ALTER TABLE "user_blocks" ADD CONSTRAINT "fk_user_blocks_blocks" FOREIGN KEY ("blocker_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE RESTRICT;

-- AddForeignKey
ALTER TABLE "user_blocks" ADD CONSTRAINT "fk_user_blocks_blocked" FOREIGN KEY ("blocked_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE RESTRICT;

-- AddForeignKey
ALTER TABLE "media_assets" ADD CONSTRAINT "fk_media_assets_uploads" FOREIGN KEY ("owner_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE RESTRICT;

-- AddForeignKey
ALTER TABLE "media_variants" ADD CONSTRAINT "fk_media_variants_renders" FOREIGN KEY ("asset_id") REFERENCES "media_assets"("id") ON DELETE CASCADE ON UPDATE RESTRICT;

-- AddForeignKey
ALTER TABLE "moments" ADD CONSTRAINT "fk_moments_publishes" FOREIGN KEY ("asset_id") REFERENCES "media_assets"("id") ON DELETE RESTRICT ON UPDATE RESTRICT;

-- AddForeignKey
ALTER TABLE "moment_recipients" ADD CONSTRAINT "fk_moment_recipients_addressed" FOREIGN KEY ("moment_id") REFERENCES "moments"("id") ON DELETE CASCADE ON UPDATE RESTRICT;

-- AddForeignKey
ALTER TABLE "moment_recipients" ADD CONSTRAINT "fk_moment_recipients_recipient" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE RESTRICT;

-- AddForeignKey
ALTER TABLE "moment_recipients" ADD CONSTRAINT "fk_moment_recipients_grants" FOREIGN KEY ("friendship_id") REFERENCES "friendships"("id") ON DELETE RESTRICT ON UPDATE RESTRICT;

-- AddForeignKey
ALTER TABLE "moment_views" ADD CONSTRAINT "fk_moment_views_viewed" FOREIGN KEY ("moment_id", "user_id") REFERENCES "moment_recipients"("moment_id", "user_id") ON DELETE CASCADE ON UPDATE RESTRICT;

-- AddForeignKey
ALTER TABLE "moment_reactions" ADD CONSTRAINT "fk_moment_reactions_reacted" FOREIGN KEY ("moment_id", "user_id") REFERENCES "moment_recipients"("moment_id", "user_id") ON DELETE CASCADE ON UPDATE RESTRICT;

-- AddForeignKey
ALTER TABLE "notifications" ADD CONSTRAINT "fk_notifications_inbox" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE RESTRICT;

-- AddForeignKey
ALTER TABLE "notifications" ADD CONSTRAINT "fk_notifications_actor" FOREIGN KEY ("actor_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE RESTRICT;

-- AddForeignKey
ALTER TABLE "notifications" ADD CONSTRAINT "fk_notifications_subject" FOREIGN KEY ("moment_id") REFERENCES "moments"("id") ON DELETE RESTRICT ON UPDATE RESTRICT;

-- AddForeignKey
ALTER TABLE "notifications" ADD CONSTRAINT "fk_notifications_invite" FOREIGN KEY ("request_id") REFERENCES "friend_requests"("id") ON DELETE RESTRICT ON UPDATE RESTRICT;

-- AddForeignKey
ALTER TABLE "notification_deliveries" ADD CONSTRAINT "fk_notification_deliveries_attempts" FOREIGN KEY ("notification_id") REFERENCES "notifications"("id") ON DELETE CASCADE ON UPDATE RESTRICT;

-- AddForeignKey
ALTER TABLE "notification_deliveries" ADD CONSTRAINT "fk_notification_deliveries_targets" FOREIGN KEY ("session_id") REFERENCES "sessions"("id") ON DELETE RESTRICT ON UPDATE RESTRICT;

-- AddForeignKey
ALTER TABLE "sync_events" ADD CONSTRAINT "fk_sync_events_changes" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE CASCADE ON UPDATE RESTRICT;

-- ============================================================================
-- Custom SQL Constraints (49 CHECK constraints)
-- ============================================================================

-- users (4)
ALTER TABLE "users" ADD CONSTRAINT "ck_users_identity" CHECK (
  ("state" = 'deleted'::"account_state" AND "deleted_at" IS NOT NULL AND "email_norm" IS NULL AND "password_hash" IS NULL)
  OR ("state" <> 'deleted'::"account_state" AND "deleted_at" IS NULL AND "email_norm" IS NOT NULL AND "password_hash" IS NOT NULL)
);
ALTER TABLE "users" ADD CONSTRAINT "ck_users_email" CHECK (
  "email_norm" IS NULL OR ("email_norm" <> '' AND "email_norm" = lower(btrim("email_norm")))
);
ALTER TABLE "users" ADD CONSTRAINT "ck_users_verified" CHECK (
  ("state" = 'active'::"account_state" AND "verified_at" IS NOT NULL)
  OR ("state" = 'pending'::"account_state" AND "verified_at" IS NULL)
  OR ("state" = 'deleted'::"account_state")
);
ALTER TABLE "users" ADD CONSTRAINT "ck_users_cursor" CHECK (
  0 <= "sync_floor" AND "sync_floor" <= "sync_head"
);

-- user_profiles (2)
ALTER TABLE "user_profiles" ADD CONSTRAINT "ck_user_profiles_name" CHECK (
  "username" COLLATE "C" ~ '^[a-z0-9_]{3,24}$'
);
ALTER TABLE "user_profiles" ADD CONSTRAINT "ck_user_profiles_display" CHECK (
  btrim("display_name") <> ''
);

-- user_settings (1)
ALTER TABLE "user_settings" ADD CONSTRAINT "ck_user_settings_theme" CHECK (
  "theme" IN ('system', 'light', 'dark')
);

-- devices (2)
ALTER TABLE "devices" ADD CONSTRAINT "ck_devices_token" CHECK (
  (("token_cipher" IS NULL AND "token_digest" IS NULL) OR ("token_cipher" IS NOT NULL AND "token_digest" IS NOT NULL))
  AND (NOT "push_enabled" OR "token_cipher" IS NOT NULL)
);
ALTER TABLE "devices" ADD CONSTRAINT "ck_devices_version" CHECK (
  "token_version" >= 0
);

-- sessions (2)
ALTER TABLE "sessions" ADD CONSTRAINT "ck_sessions_expiry" CHECK (
  "expires_at" > "created_at"
);
ALTER TABLE "sessions" ADD CONSTRAINT "ck_sessions_revoke" CHECK (
  ("revoked_at" IS NULL AND "revoke_reason" IS NULL)
  OR ("revoked_at" IS NOT NULL AND "revoke_reason" IS NOT NULL)
);

-- refresh_tokens (2)
ALTER TABLE "refresh_tokens" ADD CONSTRAINT "ck_refresh_tokens_range" CHECK (
  "generation" >= 0 AND "expires_at" > "created_at"
);
ALTER TABLE "refresh_tokens" ADD CONSTRAINT "ck_refresh_tokens_used" CHECK (
  "used_at" IS NULL OR ("used_at" >= "created_at" AND "used_at" < "expires_at")
);

-- verification_codes (4)
ALTER TABLE "verification_codes" ADD CONSTRAINT "ck_verification_codes_attempts" CHECK (
  "attempts" >= 0 AND "attempts" <= 5 AND ("attempts" < 5 OR "closed_at" IS NOT NULL)
);
ALTER TABLE "verification_codes" ADD CONSTRAINT "ck_verification_codes_issue" CHECK (
  ("issued_at" IS NULL AND "expires_at" IS NULL)
  OR ("issued_at" IS NOT NULL AND "expires_at" IS NOT NULL AND "expires_at" > "issued_at")
);
ALTER TABLE "verification_codes" ADD CONSTRAINT "ck_verification_codes_secret" CHECK (
  ("verifier" IS NOT NULL) = ("issued_at" IS NOT NULL AND "closed_at" IS NULL)
);
ALTER TABLE "verification_codes" ADD CONSTRAINT "ck_verification_codes_consumed" CHECK (
  "consumed_at" IS NULL
  OR ("closed_at" IS NOT NULL AND "consumed_at" = "closed_at" AND "issued_at" IS NOT NULL AND "consumed_at" >= "issued_at" AND "consumed_at" < "expires_at")
);

-- friend_requests (2)
ALTER TABLE "friend_requests" ADD CONSTRAINT "ck_friend_requests_self" CHECK (
  "sender_id" <> "receiver_id"
);
ALTER TABLE "friend_requests" ADD CONSTRAINT "ck_friend_requests_resolution" CHECK (
  ("state" = 'pending'::"request_state") = ("resolved_at" IS NULL)
);

-- friendships (2)
ALTER TABLE "friendships" ADD CONSTRAINT "ck_friendships_order" CHECK (
  "low_id" < "high_id"
);
ALTER TABLE "friendships" ADD CONSTRAINT "ck_friendships_close" CHECK (
  ("ended_at" IS NULL AND "end_reason" IS NULL)
  OR ("ended_at" IS NOT NULL AND "end_reason" IS NOT NULL AND "ended_at" >= "started_at" AND "end_reason" IN ('unfriend', 'block', 'deletion'))
);

-- user_blocks (1)
ALTER TABLE "user_blocks" ADD CONSTRAINT "ck_user_blocks_self" CHECK (
  "blocker_id" <> "blocked_id"
);

-- media_assets (6)
ALTER TABLE "media_assets" ADD CONSTRAINT "ck_media_assets_size" CHECK (
  "source_bytes" IS NULL OR ("source_bytes" >= 1 AND "source_bytes" <= 10485760)
);
ALTER TABLE "media_assets" ADD CONSTRAINT "ck_media_assets_dimensions" CHECK (
  ("source_width" IS NULL AND "source_height" IS NULL)
  OR ("source_width" IS NOT NULL AND "source_height" IS NOT NULL AND "source_width" > 0 AND "source_height" > 0 AND ("source_width"::bigint * "source_height"::bigint) <= 20000000)
);
ALTER TABLE "media_assets" ADD CONSTRAINT "ck_media_assets_lease" CHECK (
  ("lease_id" IS NULL AND "lease_until" IS NULL)
  OR ("lease_id" IS NOT NULL AND "lease_until" IS NOT NULL)
);
ALTER TABLE "media_assets" ADD CONSTRAINT "ck_media_assets_removed" CHECK (
  (("state" = 'deleted'::"media_state") = ("deleted_at" IS NOT NULL))
  AND ("purged_at" IS NULL OR ("deleted_at" IS NOT NULL AND "purged_at" >= "deleted_at"))
);
ALTER TABLE "media_assets" ADD CONSTRAINT "ck_media_assets_retry" CHECK (
  "cleanup_attempts" >= 0
);
ALTER TABLE "media_assets" ADD CONSTRAINT "ck_media_assets_ready" CHECK (
  "state" <> 'ready'::"media_state"
  OR ("source_bytes" IS NOT NULL AND "source_width" IS NOT NULL AND "source_height" IS NOT NULL AND "source_checksum" IS NOT NULL AND "source_mime" IN ('image/jpeg', 'image/png', 'image/webp'))
);

-- media_variants (2)
ALTER TABLE "media_variants" ADD CONSTRAINT "ck_media_variants_size" CHECK (
  "byte_size" > 0 AND "width" > 0 AND "width" = "height"
  AND (("kind" = 'thumbnail'::"variant_kind" AND "width" <= 320) OR ("kind" = 'display'::"variant_kind" AND "width" <= 1600))
);
ALTER TABLE "media_variants" ADD CONSTRAINT "ck_media_variants_type" CHECK (
  "mime_type" IN ('image/jpeg', 'image/png', 'image/webp')
);

-- moments (3)
ALTER TABLE "moments" ADD CONSTRAINT "ck_moments_time" CHECK (
  "deleted_at" IS NULL OR "deleted_at" >= "published_at"
);
ALTER TABLE "moments" ADD CONSTRAINT "ck_moments_version" CHECK (
  "version" >= 1
);
ALTER TABLE "moments" ADD CONSTRAINT "ck_moments_colors" CHECK (
  "caption" IS NOT NULL OR ("text_color" IS NULL AND "background" IS NULL)
);

-- moment_views (1)
ALTER TABLE "moment_views" ADD CONSTRAINT "ck_moment_views_order" CHECK (
  "last_viewed_at" >= "first_viewed_at"
);

-- moment_reactions (2)
ALTER TABLE "moment_reactions" ADD CONSTRAINT "ck_moment_reactions_version" CHECK (
  "version" >= 1
);
ALTER TABLE "moment_reactions" ADD CONSTRAINT "ck_moment_reactions_emoji" CHECK (
  "emoji" IS NULL OR "emoji" <> ''
);

-- notifications (2)
ALTER TABLE "notifications" ADD CONSTRAINT "ck_notifications_parties" CHECK (
  "user_id" <> "actor_id"
);
ALTER TABLE "notifications" ADD CONSTRAINT "ck_notifications_target" CHECK (
  ("kind" = 'friend'::"notice_kind" AND "request_id" IS NOT NULL AND "moment_id" IS NULL)
  OR ("kind" IN ('moment'::"notice_kind", 'reaction'::"notice_kind") AND "moment_id" IS NOT NULL AND "request_id" IS NULL)
);

-- notification_deliveries (3)
ALTER TABLE "notification_deliveries" ADD CONSTRAINT "ck_notification_deliveries_token" CHECK (
  "token_version" >= 0
);
ALTER TABLE "notification_deliveries" ADD CONSTRAINT "ck_notification_deliveries_receipt" CHECK (
  "delivered_at" IS NULL OR ("accepted_at" IS NOT NULL AND "delivered_at" >= "accepted_at")
);
ALTER TABLE "notification_deliveries" ADD CONSTRAINT "ck_notification_deliveries_state" CHECK (
  (("state" = 'delivered'::"delivery_state") = ("delivered_at" IS NOT NULL))
  AND (("state" IN ('accepted'::"delivery_state", 'delivered'::"delivery_state")) = ("accepted_at" IS NOT NULL))
);

-- outbox_events (4)
ALTER TABLE "outbox_events" ADD CONSTRAINT "ck_outbox_events_range" CHECK (
  "retry_count" >= 0 AND "event_version" >= 1
);
ALTER TABLE "outbox_events" ADD CONSTRAINT "ck_outbox_events_lock" CHECK (
  ("status" = 'processing'::"job_state" AND "locked_at" IS NOT NULL AND "lease_until" IS NOT NULL AND "lease_id" IS NOT NULL AND "lease_until" > "locked_at")
  OR ("status" <> 'processing'::"job_state" AND "locked_at" IS NULL AND "lease_until" IS NULL AND "lease_id" IS NULL)
);
ALTER TABLE "outbox_events" ADD CONSTRAINT "ck_outbox_events_done" CHECK (
  ("processed_at" IS NOT NULL) = ("status" = 'processed'::"job_state")
);
ALTER TABLE "outbox_events" ADD CONSTRAINT "ck_outbox_events_payload" CHECK (
  jsonb_typeof("payload") = 'object' AND pg_column_size("payload") <= 4096
);

-- idempotency_keys (2)
ALTER TABLE "idempotency_keys" ADD CONSTRAINT "ck_idempotency_keys_ttl" CHECK (
  "expires_at" > "created_at"
);
ALTER TABLE "idempotency_keys" ADD CONSTRAINT "ck_idempotency_keys_result" CHECK (
  "state" NOT IN ('succeeded'::"operation_state", 'failed'::"operation_state") OR "result_code" IS NOT NULL
);

-- sync_events (2)
ALTER TABLE "sync_events" ADD CONSTRAINT "ck_sync_events_value" CHECK (
  "seq" >= 1 AND "version" >= 1
);
ALTER TABLE "sync_events" ADD CONSTRAINT "ck_sync_events_entity" CHECK (
  "action" = 'invalidate'::"change_action" OR "entity_id" IS NOT NULL
);

-- ============================================================================
-- Custom Partial and Functional Indexes (18 indexes)
-- ============================================================================

CREATE INDEX "ix_users_pending" ON "users" ("created_at") WHERE "state" = 'pending'::"account_state";
CREATE UNIQUE INDEX "pu_sessions_open" ON "sessions" ("device_id") WHERE "revoked_at" IS NULL;
CREATE INDEX "ix_sessions_due" ON "sessions" ("expires_at") WHERE "revoked_at" IS NULL;
CREATE UNIQUE INDEX "pu_refresh_live" ON "refresh_tokens" ("session_id") WHERE "used_at" IS NULL;
CREATE UNIQUE INDEX "pu_codes_open" ON "verification_codes" ("user_id", "purpose") WHERE "closed_at" IS NULL;
CREATE UNIQUE INDEX "pu_requests_pair" ON "friend_requests" (LEAST("sender_id", "receiver_id"), GREATEST("sender_id", "receiver_id")) WHERE "state" = 'pending'::"request_state";
CREATE UNIQUE INDEX "pu_friendships_active" ON "friendships" ("low_id", "high_id") WHERE "ended_at" IS NULL;
CREATE INDEX "ix_friendships_reverse" ON "friendships" ("high_id", "low_id") WHERE "ended_at" IS NULL;
CREATE INDEX "ix_media_cleanup" ON "media_assets" ("cleanup_at", "id") WHERE "cleanup_at" IS NOT NULL;
CREATE INDEX "ix_moments_recent" ON "moments" ("published_at" DESC, "id" DESC) WHERE "deleted_at" IS NULL;
CREATE INDEX "ix_moments_deleted" ON "moments" ("deleted_at") WHERE "deleted_at" IS NOT NULL;
CREATE INDEX "ix_notices_feed" ON "notifications" ("user_id", "created_at" DESC, "id" DESC) WHERE "revoked_at" IS NULL;
CREATE INDEX "ix_notices_unread" ON "notifications" ("user_id", "created_at" DESC) WHERE "read_at" IS NULL AND "revoked_at" IS NULL;
CREATE INDEX "ix_notices_moment" ON "notifications" ("moment_id") WHERE "moment_id" IS NOT NULL;
CREATE INDEX "ix_outbox_due" ON "outbox_events" ("next_retry_at", "id") WHERE "status" IN ('pending'::"job_state", 'retry'::"job_state");
CREATE INDEX "ix_outbox_lease" ON "outbox_events" ("lease_until", "id") WHERE "status" = 'processing'::"job_state";
CREATE INDEX "ix_outbox_done" ON "outbox_events" ("processed_at") WHERE "status" = 'processed'::"job_state";
CREATE INDEX "ix_idem_expiry" ON "idempotency_keys" ("expires_at") WHERE "state" IN ('succeeded'::"operation_state", 'failed'::"operation_state");
