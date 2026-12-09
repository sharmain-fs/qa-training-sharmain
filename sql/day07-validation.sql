-- Day 7 - Data validation and time zones

-- PART 1 - Sign-off checks that can actually fail (about 90 minutes)

-- =====================================================
-- Day 7: Teammate Query - SMS Scheduling Validation
-- =====================================================

-- Business Rule:
-- Eligible shipments must have one SMS notification
-- scheduled exactly 2 hours before window_start_utc.

-- PART 1.1: Teammate's proposed sign-off query

SELECT s.id, s.window_start_utc, n.scheduled_at_utc
FROM shipments s
JOIN notifications n ON n.shipment_id = s.id
WHERE n.scheduled_at_utc = datetime(s.window_start_utc, '-2 hours');
-- "Rows returned -> PASS"

-- Observed result: 263 rows (verified after re-execution).

-- PART 1.2a: shipments that should have an SMS but have none
SELECT s.id AS shipment_id, s.status, s.recipient_tz
FROM shipments s
WHERE s.status IN ('PickedUp', 'InTransit', 'Delivered', 'Returned')
  AND NOT EXISTS (
    SELECT 1 FROM notifications n
    WHERE n.shipment_id = s.id AND n.channel = 'SMS')
ORDER BY s.id;

-- PART 1.2b: SMS rows scheduled at the wrong time
SELECT s.id AS shipment_id, s.recipient_tz, s.window_start_utc,
       n.id AS notification_id, n.scheduled_at_utc,
       ROUND((julianday(n.scheduled_at_utc) -
              julianday(s.window_start_utc, '-2 hours')) * 24, 2)
         AS error_hours
FROM shipments s
JOIN notifications n ON n.shipment_id = s.id AND n.channel = 'SMS'
WHERE s.status IN ('PickedUp', 'InTransit', 'Delivered', 'Returned')
  AND (julianday(n.scheduled_at_utc) IS NULL
       OR julianday(s.window_start_utc) IS NULL
       OR ABS(julianday(n.scheduled_at_utc) -
              julianday(s.window_start_utc, '-2 hours')) > 0.00000001)
ORDER BY s.id, n.id;

-- PART 1.2c: shipments with more than one SMS.
SELECT s.id AS shipment_id, COUNT(n.id) AS sms_count
FROM shipments s
JOIN notifications n ON n.shipment_id = s.id AND n.channel = 'SMS'
WHERE s.status IN ('PickedUp', 'InTransit', 'Delivered', 'Returned')
GROUP BY s.id
HAVING COUNT(n.id) > 1
ORDER BY s.id;

-- PART 1.4a: SMS scheduling accuracy by recipient timezone.
-- Uses the same eligibility filter as PART 1.2b.
-- Total eligible includes shipments without SMS notifications.
-- Missing, wrong, correct, and duplicate SMS are classified separately.
-- A correct shipment has exactly one SMS at the required time.

WITH sms_validation AS (
    SELECT
        s.id AS shipment_id,
        s.recipient_tz,
        COUNT(n.id) AS sms_count,
        SUM(
            CASE
                WHEN n.id IS NOT NULL
                 AND (
                     julianday(n.scheduled_at_utc) IS NULL
                     OR julianday(s.window_start_utc) IS NULL
                     OR ABS(
                         julianday(n.scheduled_at_utc) -
                         julianday(s.window_start_utc, '-2 hours')
                     ) > 0.00000001
                 )
                THEN 1
                ELSE 0
            END
        ) AS wrong_sms_count
    FROM shipments s
    LEFT JOIN notifications n
        ON n.shipment_id = s.id
       AND n.channel = 'SMS'
    WHERE s.status IN (
        'PickedUp', 'InTransit', 'Delivered', 'Returned'
    )
    GROUP BY s.id, s.recipient_tz
)
SELECT
    recipient_tz,
    COUNT(*) AS total_eligible,
    SUM(CASE
        WHEN sms_count = 0 THEN 1 ELSE 0
    END) AS missing_sms,
    SUM(CASE
        WHEN sms_count = 1 AND wrong_sms_count > 0
        THEN 1 ELSE 0
    END) AS wrong_sms,
    SUM(CASE
        WHEN sms_count = 1 AND wrong_sms_count = 0
        THEN 1 ELSE 0
    END) AS correct_sms,
    SUM(CASE
        WHEN sms_count > 1 THEN 1 ELSE 0
    END) AS duplicate_sms
FROM sms_validation
GROUP BY recipient_tz
ORDER BY recipient_tz;

-- Observed results:
-- America/Chicago: 52 eligible, 0 missing, 5 wrong,
--                  47 correct, 0 duplicate.
-- Asia/Manila: 218 eligible, 5 missing, 0 wrong,
--              213 correct, 0 duplicate.
-- Total: 270 eligible, 5 missing, 5 wrong,
--        260 correct, 0 duplicate.

-- PART 1.4b: Compare characteristics of incorrectly
-- scheduled SMS notifications.
-- Identify common service, status, timezone, and window time.

SELECT
    s.id AS shipment_id,
    s.service,
    s.status,
    s.recipient_tz,
    s.window_start_utc,
    time(s.window_start_utc) AS window_time_utc,
    n.id AS notification_id,
    datetime(s.window_start_utc, '-2 hours')
        AS expected_sms_utc,
    n.scheduled_at_utc AS actual_sms_utc,
    ROUND(
        (
            julianday(n.scheduled_at_utc) -
            julianday(s.window_start_utc, '-2 hours')
        ) * 24, 2
    ) AS error_hours
FROM shipments s
JOIN notifications n
    ON n.shipment_id = s.id
   AND n.channel = 'SMS'
WHERE s.status IN (
    'PickedUp', 'InTransit', 'Delivered', 'Returned'
)
  AND (
      julianday(n.scheduled_at_utc) IS NULL
      OR julianday(s.window_start_utc) IS NULL
      OR ABS(
          julianday(n.scheduled_at_utc) -
          julianday(s.window_start_utc, '-2 hours')
      ) > 0.00000001
  )
ORDER BY s.id, n.id;

-- Observed result: 5 affected shipments.
-- Shipment IDs: 261, 262, 264, 265, 266.
-- Service: 2 Standard, 3 Express.
-- Status: 3 Delivered, 2 InTransit.
-- Delivery window: 5 distinct UTC start times.
-- All five recipients are in America/Chicago.
-- No single shared service, status, or window time identified.

-- PART 1.5: Extra check: tracking events referencing missing shipments.
-- Protects tracking history integrity, even if SQLite foreign keys were disabled.
SELECT t.id AS tracking_event_id, t.shipment_id
FROM tracking_events t
LEFT JOIN shipments s ON s.id = t.shipment_id
WHERE s.id IS NULL
ORDER BY t.id;

-- PART 2: "Your dashboard is wrong" (about 75 minutes)
-- The dashboard tile runs this query:
SELECT COUNT(*) FROM shipments
WHERE merchant_id = 2 AND status = 'Delivered' AND is_deleted = 0
  AND date(delivered_at_utc) = '2026-11-07';

-- Verify the merchant's configured timezone.

SELECT
    id AS merchant_id,
    name AS merchant_name,
    timezone
FROM merchants
WHERE id = 2;

-- Observed result: 1 row.
-- Merchant ID: 2
-- Merchant name: Bayside Bakery
-- Timezone: Asia/Manila
--
-- Confirms that the delivered-day dashboard should
-- use the merchant's Manila calendar day.

--HYPOTHESES: 
-- H1: Time zone boundary: Manila local Nov 7 vs UTC Nov 7.
-- The merchant is based in Manila; its local day is UTC+8, no DST.
SELECT id, status, is_deleted, delivered_at_utc,
       datetime(delivered_at_utc, '+8 hours') AS delivered_manila,
       date(delivered_at_utc) AS utc_date,
       date(delivered_at_utc, '+8 hours') AS manila_date
FROM shipments
WHERE merchant_id = 2 AND delivered_at_utc >= '2026-11-06 00:00:00'
  AND delivered_at_utc < '2026-11-09 00:00:00'
ORDER BY delivered_at_utc, id;

-- H2: Status values differ from delivery timestamps.
SELECT status, COUNT(*) AS shipment_count
FROM shipments
WHERE merchant_id = 2
  AND delivered_at_utc >= '2026-11-06 16:00:00'
  AND delivered_at_utc < '2026-11-07 16:00:00'
GROUP BY status ORDER BY status;

-- H3: Soft-deleted delivered shipments excluded by dashboard.
SELECT id, status, delivered_at_utc, is_deleted
FROM shipments
WHERE merchant_id = 2 AND is_deleted = 1
  AND delivered_at_utc >= '2026-11-06 16:00:00'
  AND delivered_at_utc < '2026-11-07 16:00:00'
ORDER BY id;

-- H4: Duplicated shipment references might inflate an external order count.
SELECT recipient_ref, COUNT(*) AS shipment_count,
       GROUP_CONCAT(id) AS shipment_ids
FROM shipments
WHERE merchant_id = 2 AND status = 'Delivered' AND is_deleted = 0
  AND delivered_at_utc >= '2026-11-06 16:00:00'
  AND delivered_at_utc < '2026-11-07 16:00:00'
GROUP BY recipient_ref HAVING COUNT(*) > 1
ORDER BY recipient_ref;
-- recipient_ref uniqueness is NOT guaranteed by schema; duplicates are
-- investigative evidence, not automatically duplicate shipments.

-- H4b: Extended duplicate-reference check covering
-- all merchant-local timestamped delivery records,
-- including lowercase statuses and soft-deleted rows.

SELECT
    recipient_ref,
    COUNT(*) AS shipment_count,
    GROUP_CONCAT(id) AS shipment_ids
FROM shipments
WHERE merchant_id = 2
  AND delivered_at_utc >= '2026-11-06 16:00:00'
  AND delivered_at_utc < '2026-11-07 16:00:00'
GROUP BY recipient_ref
HAVING COUNT(*) > 1
ORDER BY recipient_ref;

-- Observed result: 0 rows.
-- No duplicate recipient references were found across
-- all 17 merchant-local delivery records, including
-- lowercase statuses and soft-deleted shipments.
--
-- Duplicate recipient references do not explain
-- the reported dashboard count discrepancy.

-- H5: Delivered status but NULL timestamp (excluded by both date filters).
SELECT id, recipient_ref, status, delivered_at_utc
FROM shipments
WHERE merchant_id = 2 AND status = 'Delivered'
  AND delivered_at_utc IS NULL ORDER BY id;

-- Observed result: 0 rows.
-- No exact-case Delivered shipments with missing
-- delivery timestamps were found for merchant 2.

-- H6: Breakdown of merchant-local delivery records
-- by shipment status and soft-deletion flag.

SELECT
    status,
    is_deleted,
    COUNT(*) AS shipment_count,
    GROUP_CONCAT(id) AS shipment_ids
FROM shipments
WHERE merchant_id = 2
  AND delivered_at_utc >= '2026-11-06 16:00:00'
  AND delivered_at_utc < '2026-11-07 16:00:00'
GROUP BY status, is_deleted
ORDER BY status, is_deleted;

-- Observed results: 3 grouped rows.
-- Delivered, is_deleted = 0: 12 shipments.
-- Delivered, is_deleted = 1: 2 shipments (IDs 150, 151).
-- delivered, is_deleted = 0: 3 shipments (IDs 119, 123, 124).
--
-- Total merchant-local delivery records: 17.
-- Active delivered shipments: 12 + 3 = 15.
-- Soft-deleted shipments excluded: 2.
--
-- The corrected dashboard count is 15 using the Manila
-- calendar day, case-insensitive status matching,
-- and exclusion of soft-deleted shipments.
SELECT COUNT(*) AS manila_delivered_count
FROM shipments
WHERE merchant_id = 2 AND LOWER(status) = 'delivered' AND is_deleted = 0
  AND delivered_at_utc >= '2026-11-06 16:00:00'
  AND delivered_at_utc < '2026-11-07 16:00:00';

-- PART 2.4: Shipment-level membership differences between
-- the original dashboard and the corrected reporting definition.
-- The original dashboard uses exact-case status and UTC date.
-- The corrected definition uses case-insensitive status
-- and the Manila calendar day.

WITH old_ids AS (
    SELECT id
    FROM shipments
    WHERE merchant_id = 2
      AND status = 'Delivered'
      AND is_deleted = 0
      AND date(delivered_at_utc) = '2026-11-07'
), corrected_ids AS (
    SELECT id
    FROM shipments
    WHERE merchant_id = 2
      AND LOWER(status) = 'delivered'
      AND is_deleted = 0
      AND delivered_at_utc >= '2026-11-06 16:00:00'
      AND delivered_at_utc < '2026-11-07 16:00:00'
)
SELECT 'dashboard_only' AS membership, id AS shipment_id
FROM old_ids
WHERE id NOT IN (SELECT id FROM corrected_ids)
UNION ALL
SELECT 'corrected_only' AS membership, id AS shipment_id
FROM corrected_ids
WHERE id NOT IN (SELECT id FROM old_ids)
ORDER BY membership, shipment_id;

-- Summary: Original dashboard vs corrected reporting definition.
-- Compare total counts and overlapping shipment IDs.

WITH old_ids AS (
    SELECT id
    FROM shipments
    WHERE merchant_id = 2
      AND status = 'Delivered'
      AND is_deleted = 0
      AND date(delivered_at_utc) = '2026-11-07'
), corrected_ids AS (
    SELECT id
    FROM shipments
    WHERE merchant_id = 2
      AND LOWER(status) = 'delivered'
      AND is_deleted = 0
      AND delivered_at_utc >= '2026-11-06 16:00:00'
      AND delivered_at_utc < '2026-11-07 16:00:00'
)
SELECT
    (SELECT COUNT(*) FROM old_ids) AS dashboard_count,
    (SELECT COUNT(*) FROM corrected_ids) AS corrected_count,
    (SELECT COUNT(*) FROM old_ids
     WHERE id IN (SELECT id FROM corrected_ids)) AS shared_ids,
    (SELECT COUNT(*) FROM old_ids
     WHERE id NOT IN (SELECT id FROM corrected_ids)) AS dashboard_only_count,
    (SELECT COUNT(*) FROM corrected_ids
     WHERE id NOT IN (SELECT id FROM old_ids)) AS corrected_only_count;

-- Verify shared shipment IDs between the original
-- dashboard and the corrected reporting definition.

WITH old_ids AS (
    SELECT id
    FROM shipments
    WHERE merchant_id = 2
      AND status = 'Delivered'
      AND is_deleted = 0
      AND date(delivered_at_utc) = '2026-11-07'
), corrected_ids AS (
    SELECT id
    FROM shipments
    WHERE merchant_id = 2
      AND LOWER(status) = 'delivered'
      AND is_deleted = 0
      AND delivered_at_utc >= '2026-11-06 16:00:00'
      AND delivered_at_utc < '2026-11-07 16:00:00'
)
SELECT id AS shared_shipment_id
FROM old_ids
INTERSECT
SELECT id
FROM corrected_ids
ORDER BY shared_shipment_id;

-- Observed result: 9 rows.
-- Shared shipment IDs:
-- 157, 169, 177, 190, 192, 198, 199, 208, 214.
--
-- These shipments appear in both the original dashboard
-- and the fully corrected reporting definition.

-- H1: Date-only comparison.
-- Keep the exact-case status and deletion filters unchanged
-- to isolate the impact of the UTC vs Manila date boundary.

WITH utc_ids AS (
    SELECT id
    FROM shipments
    WHERE merchant_id = 2
      AND status = 'Delivered'
      AND is_deleted = 0
      AND date(delivered_at_utc) = '2026-11-07'
), manila_ids AS (
    SELECT id
    FROM shipments
    WHERE merchant_id = 2
      AND status = 'Delivered'
      AND is_deleted = 0
      AND delivered_at_utc >= '2026-11-06 16:00:00'
      AND delivered_at_utc < '2026-11-07 16:00:00'
)
SELECT
    (SELECT COUNT(*) FROM utc_ids) AS utc_count,
    (SELECT COUNT(*) FROM manila_ids) AS manila_count,
    (SELECT COUNT(*) FROM utc_ids
     WHERE id IN (SELECT id FROM manila_ids)) AS shared_ids,
    (SELECT COUNT(*) FROM utc_ids
     WHERE id NOT IN (SELECT id FROM manila_ids)) AS utc_only_count,
    (SELECT COUNT(*) FROM manila_ids
     WHERE id NOT IN (SELECT id FROM utc_ids)) AS manila_only_count;

-- Observed results:
-- utc_count: 12
-- manila_count: 12
-- shared_ids: 9
-- utc_only_count: 3
-- manila_only_count: 3
--
-- Total membership differences: 6 shipments.
-- Net count change: 0.
--
-- Correcting the date boundary changes shipment
-- membership even though the total count remains
-- unchanged.
