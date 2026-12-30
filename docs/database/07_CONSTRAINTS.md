# 07 · Ràng buộc và lớp chịu trách nhiệm

Thiết kế logic, chưa có DDL. Có 22 PK, 28 FK gồm hai FK ghép của viewer và reaction, 14 UNIQUE thường, 5 unique index từng phần và 49 CHECK có tên. Không cộng NOT NULL, enum, default hay index tự sinh thành CHECK. Một biểu thức ghép trong một dòng tính là một CHECK.

## Phân bổ trách nhiệm

| Cơ chế | Cưỡng chế được | Ví dụ không được suy diễn |
|---|---|---|
| PK, UNIQUE, NOT NULL | Danh tính, duy nhất trên bộ giá trị chuẩn hóa | Email phải được chuẩn hóa trước. UNIQUE mặc định vẫn cho nhiều NULL |
| FK | Cha tồn tại, thứ tự xóa, đúng cặp recipient | Không chứng minh friendship còn mở |
| CHECK và enum | Điều kiện ổn định trên một hàng | Không dùng now() để áp thời hạn vĩnh viễn hoặc đọc bảng khác |
| Partial unique | Duy nhất trên tập con, gồm token chưa dùng, lời mời chờ và friendship mở | Không tự ngăn một pending và một friendship tồn tại ở hai bảng |
| Transaction và khóa | Kiểm tra chéo bảng, hợp thức hóa chuyển trạng thái, chống chạy đua | Mọi đường ghi kể cả job phải tuân thủ thứ tự khóa |
| Backend | Phiên và policy, chuẩn hóa, grapheme, quyền sở hữu, mã hóa và hạn mức | Không dựa vào client |
| Worker | Retry, TTL, xóa byte, cảnh báo, đồng bộ hậu kỳ | Không được trì hoãn thu hồi quyền đến khi worker chạy |

Danh sách PK và UNIQUE chi tiết ở [08](08_INDEX_STRATEGY.md), FK ở [04](04_RELATIONSHIP_DESIGN.md). CHECK PostgreSQL chỉ từ chối FALSE, nên “có giá trị” luôn đòi IS NOT NULL rõ ràng, đặc biệt các nhánh kèm phép so sánh. Các từ bắt buộc, chỉ khi và đòi diễn đạt điều kiện cần. Hai chiều ghi bằng ⇔.

## CHECK theo bảng

| Bảng | Tên | Điều kiện phải đúng |
|---|---|---|
| `users` | `ck_users_identity` | state=deleted ⇔ deleted_at có giá trị. Khi deleted cả email_norm và password_hash phải NULL, ngược lại cả hai bắt buộc có giá trị |
| `users` | `ck_users_email` | email_norm NULL hoặc khác rỗng, đã trim và bằng dạng lower |
| `users` | `ck_users_verified` | active cần verified_at, pending cấm verified_at |
| `users` | `ck_users_cursor` | 0 ≤ sync_floor ≤ sync_head |
| `user_profiles` | `ck_user_profiles_name` | username khớp ^[a-z0-9_]{3,24}$ theo collation C |
| `user_profiles` | `ck_user_profiles_display` | trim(display_name) khác rỗng |
| `user_settings` | `ck_user_settings_theme` | theme thuộc system, light, dark |
| `devices` | `ck_devices_token` | Hai trường token cùng NULL hoặc cùng có giá trị. push_enabled đòi token tồn tại |
| `devices` | `ck_devices_version` | token_version ≥ 0 |
| `sessions` | `ck_sessions_expiry` | expires_at > created_at |
| `sessions` | `ck_sessions_revoke` | revoked_at và revoke_reason cùng NULL hoặc cùng có giá trị |
| `refresh_tokens` | `ck_refresh_tokens_range` | generation ≥ 0 và expires_at > created_at |
| `refresh_tokens` | `ck_refresh_tokens_used` | used_at NULL hoặc created_at ≤ used_at < expires_at |
| `verification_codes` | `ck_verification_codes_attempts` | attempts từ 0 đến 5, bằng 5 đòi closed_at |
| `verification_codes` | `ck_verification_codes_issue` | issued_at và expires_at cùng NULL hoặc cùng có giá trị với expires_at > issued_at |
| `verification_codes` | `ck_verification_codes_secret` | verifier có giá trị khi và chỉ khi đã issued và chưa đóng |
| `verification_codes` | `ck_verification_codes_consumed` | consumed_at NULL hoặc bằng closed_at khác NULL, có issued_at và nằm trong khoảng phát hành đến trước hạn |
| `friend_requests` | `ck_friend_requests_self` | sender_id khác receiver_id |
| `friend_requests` | `ck_friend_requests_resolution` | state=pending ⇔ resolved_at NULL |
| `friendships` | `ck_friendships_order` | low_id < high_id |
| `friendships` | `ck_friendships_close` | Cả ended_at và end_reason NULL hoặc cả hai có giá trị, ended_at ≥ started_at và lý do thuộc unfriend, block, deletion |
| `user_blocks` | `ck_user_blocks_self` | blocker_id khác blocked_id |
| `media_assets` | `ck_media_assets_size` | source_bytes NULL hoặc thuộc 1 đến 10485760 |
| `media_assets` | `ck_media_assets_dimensions` | Cả hai kích thước trống hoặc cả hai có giá trị dương, tích tính bằng bigint ≤ 20000000 |
| `media_assets` | `ck_media_assets_lease` | lease_id và lease_until cùng NULL hoặc cùng có giá trị |
| `media_assets` | `ck_media_assets_removed` | state=deleted ⇔ deleted_at có giá trị. purged_at chỉ có khi deleted_at đã có và purged_at ≥ deleted_at |
| `media_assets` | `ck_media_assets_retry` | cleanup_attempts ≥ 0 |
| `media_assets` | `ck_media_assets_ready` | ready đòi source_bytes, source_width, source_height, source_checksum, source_mime khác NULL và MIME thuộc image/jpeg, image/png, image/webp |
| `media_variants` | `ck_media_variants_size` | byte_size > 0, width=height > 0, tối đa 320 nếu thumbnail, 1600 nếu display |
| `media_variants` | `ck_media_variants_type` | mime_type thuộc image/jpeg, image/png, image/webp |
| `moments` | `ck_moments_time` | deleted_at NULL hoặc ≥ published_at |
| `moments` | `ck_moments_version` | version ≥ 1 |
| `moments` | `ck_moments_colors` | caption NULL đòi text_color và background NULL |
| `moment_views` | `ck_moment_views_order` | last_viewed_at ≥ first_viewed_at |
| `moment_reactions` | `ck_moment_reactions_version` | version ≥ 1 |
| `moment_reactions` | `ck_moment_reactions_emoji` | emoji NULL hoặc không rỗng |
| `notifications` | `ck_notifications_parties` | user_id khác actor_id |
| `notifications` | `ck_notifications_target` | friend chỉ có request_id, moment và reaction chỉ có moment_id, khóa tương ứng bắt buộc khác NULL |
| `notification_deliveries` | `ck_notification_deliveries_token` | token_version ≥ 0 |
| `notification_deliveries` | `ck_notification_deliveries_receipt` | delivered_at khác NULL đòi accepted_at khác NULL và delivered_at ≥ accepted_at |
| `notification_deliveries` | `ck_notification_deliveries_state` | state=delivered ⇔ delivered_at có giá trị. state thuộc accepted, delivered ⇔ accepted_at có giá trị |
| `outbox_events` | `ck_outbox_events_range` | retry_count ≥ 0 và event_version ≥ 1 |
| `outbox_events` | `ck_outbox_events_lock` | processing đòi đủ locked_at, lease_until, lease_id và lease_until > locked_at. Ngoài processing cả ba NULL |
| `outbox_events` | `ck_outbox_events_done` | processed_at có giá trị ⇔ status=processed |
| `outbox_events` | `ck_outbox_events_payload` | jsonb_typeof(payload)='object' và pg_column_size(payload) ≤ 4096 |
| `idempotency_keys` | `ck_idempotency_keys_ttl` | expires_at > created_at |
| `idempotency_keys` | `ck_idempotency_keys_result` | Trạng thái succeeded hoặc failed phải có result_code |
| `sync_events` | `ck_sync_events_value` | seq ≥ 1 và version ≥ 1 |
| `sync_events` | `ck_sync_events_entity` | action khác invalidate cần entity_id |

## Kiểm tra sự nhất quán giữa các điều kiện

| Tình huống | Thứ tự hợp lệ | Sai lầm dễ gặp |
|---|---|---|
| Chuyển user sang deleted | Cùng một lần ghi đặt deleted_at và xóa cả email_norm lẫn password_hash | Đổi state trước rồi cập nhật hai cột ở lệnh sau sẽ vướng CHECK |
| Đóng mã sau lần sai cuối | Cùng lần cập nhật thứ 5 phải có closed_at và đặt verifier NULL | Chỉ tăng đếm rồi trông chờ worker khóa |
| Rotate hoặc gửi lại mã | Đóng bản đang mở trước khi thêm bản mới trong cùng transaction | Chèn trước làm vi phạm unique từng phần ngay cả khi dự định đóng sau |
| Hủy hoặc kết thúc claim | Đổi status và xóa cả ba trường lease cùng lần cập nhật. Đặt processed_at chỉ khi xử lý xong | Để lease của worker cũ còn giá trị trên hàng retry |
| Xóa caption | Đặt caption và hai thuộc tính màu thành NULL trong cùng lần sửa | Giữ màu cũ ở bài không có caption |
| Gỡ push | Tắt push_enabled, xóa cả token_cipher và token_digest, tăng token_version nguyên tử | Bỏ ciphertext nhưng giữ digest khiến máy khác không đăng ký được |

Các ví dụ kiểm tra được bằng suy luận từ miền giá trị. Để chứng minh trên PostgreSQL, Phase triển khai cần ca dương và âm cho từng biểu thức, gồm cả trường hợp một toán hạng là NULL.

## Enum PostgreSQL dự kiến

| Kiểu vật lý | Prisma enum | Giá trị |
|---|---|---|
| `account_state` | AccountState | `pending`, `active`, `deleted` |
| `client_platform` | ClientPlatform | `web`, `android`, `ios` |
| `challenge_purpose` | ChallengePurpose | `verify`, `reset` |
| `request_state` | RequestState | `pending`, `accepted`, `declined`, `cancelled` |
| `media_kind` | MediaKind | `avatar`, `moment` |
| `media_state` | MediaState | `pending`, `uploaded`, `processing`, `ready`, `failed`, `deleted` |
| `variant_kind` | VariantKind | `display`, `thumbnail` |
| `notice_kind` | NoticeKind | `moment`, `friend`, `reaction` |
| `delivery_state` | DeliveryState | `queued`, `sending`, `accepted`, `delivered`, `skipped`, `failed`, `uncertain` |
| `job_stage` | JobStage | `webhook`, `provider`, `socket`, `cleanup` |
| `job_state` | JobState | `pending`, `processing`, `processed`, `retry`, `dead` |
| `operation_state` | OperationState | `running`, `succeeded`, `failed`, `uncertain` |
| `change_action` | ChangeAction | `upsert`, `remove`, `invalidate` |

Enum giới hạn miền, không ép thứ tự chuyển trạng thái. Chỉ chuyển qua use case hợp lệ dưới khóa. Chủ thiết bị, đầu cặp, người nhận, phiên của token và media của bài bất biến sau khi tạo. Nếu sau này cho phép nhiều ứng dụng ghi trực tiếp, đánh giá trigger hoặc quyền cột với migration riêng. Không tính trigger vào thiết kế này.

Tham khảo [PostgreSQL 17 về constraint và NULL](https://www.postgresql.org/docs/17/ddl-constraints.html).

[↑ Mục lục database](00_DATABASE_INDEX.md)
