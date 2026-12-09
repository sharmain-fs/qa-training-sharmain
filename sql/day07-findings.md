# Day 7 — Data validation and time zones: Verified findings

## PART 1 - Sign-off checks that can actually fail (about 90 minutes)

### 1. Proposed sign-off query

**Observed: 263 rows (verified after re-execution).**

This query is not a reliable validation check because it only
returns shipment-notification pairs that satisfy the scheduling
condition.

The query has the following limitations:

1. **WHERE clause:** The condition only includes notifications
   scheduled exactly 2 hours before the delivery window.
   Incorrectly scheduled notifications are excluded instead
   of being identified as failures.

2. **INNER JOIN:** The query only includes shipments with
   matching notifications. Shipments with no notifications
   are excluded entirely.

3. **Missing channel filter:** The query does not restrict
   notifications to `channel = 'SMS'`.

4. **Missing eligibility filter:** The query does not restrict
   shipments to the eligible statuses: `PickedUp`, `InTransit`,
   `Delivered`, and `Returned`.

5. **Missing uniqueness validation:** The query does not verify
   that each eligible shipment has exactly one SMS notification.

As a result, **"Rows returned -> PASS"** can incorrectly indicate
a successful validation whenever at least one matching
notification exists, even if other shipments have missing,
incorrectly scheduled, or duplicate SMS notifications.

The observed 263 rows represent matching shipment-notification
pairs, not the number of eligible shipments that satisfy the
complete SMS scheduling business rule.

The replacement validation checks identified 5 eligible
shipments with missing SMS notifications and 5 with incorrectly
scheduled SMS notifications, despite the teammate's query
returning 263 matching rows.

Therefore, the proposed query cannot reliably determine
whether the business rule has passed or failed.

### 2–3. Replacement checks (zero returned rows = PASS)

| Check | Observed rows | Shipment IDs | Verdict |
|---|---:|---|---|
| (a) Eligible shipments with no SMS | 5 | 8, 21, 36, 49, 68 | FAIL |
| (b) Eligible shipments with SMS at wrong UTC time | 5 | 261, 262, 264, 265, 266 | FAIL |
| (c) Eligible shipments with more than one SMS | 0 | None | PASS |

### 4. Wrong-time evidence and defect hypothesis

| Shipment ID | Recipient timezone | Notification ID | Signed error (hours) |
|---:|---|---:|---:|
| 261 | America/Chicago | 217 | +14 |
| 262 | America/Chicago | 218 | +14 |
| 264 | America/Chicago | 220 | +14 |
| 265 | America/Chicago | 221 | +14 |
| 266 | America/Chicago | 222 | +14 |

**Hypothesis:** The SMS scheduler may be mixing the Manila
time-zone offset (UTC+8) with the recipient's
`America/Chicago` time-zone offset (UTC-6 for the affected
delivery window dates), resulting in a systematic
14-hour scheduling error.

**Time-Zone Calculation:**
- Manila: UTC+8
- Chicago (affected delivery window dates): UTC-6
- Offset difference: +8 - (-6) = **14 hours**

The consistent +14-hour scheduling error across all five
affected shipments suggests a systematic time-zone conversion
issue rather than a random delay. The offset difference is
consistent with the observed error, but it does not establish
the exact conversion performed by the scheduler.

The scheduler code and intermediate timestamps must be
inspected to confirm the root cause and direction of the
incorrect offset.

**Additional Verification:**

The SMS scheduling accuracy query in `day07-validation.sql`
(PART 1.4a) groups eligible shipments by `recipient_tz`
using the same eligibility filter as PART 1.2b.

Shipments without SMS notifications are included in the
total eligible count and classified separately as missing SMS.
They are not counted as correctly scheduled notifications.

**Observed results:**

| Recipient timezone | Total eligible | Missing SMS | Wrong SMS | Correct SMS | Duplicate SMS |
|---|---:|---:|---:|---:|---:|
| America/Chicago | 52 | 0 | 5 | 47 | 0 |
| Asia/Manila | 218 | 5 | 0 | 213 | 0 |
| **Total** | **270** | **5** | **5** | **260** | **0** |

**Observations:**

- **America/Chicago:** 5 of 52 eligible shipments (9.62%)
  have incorrectly scheduled SMS notifications. The remaining
  47 have correctly scheduled SMS notifications. No missing
  or duplicate SMS notifications were found.

- **Asia/Manila:** 213 of 218 eligible shipments have correctly
  scheduled SMS notifications. The remaining 5 have missing
  SMS notifications. No incorrectly scheduled or duplicate
  SMS notifications were found.

- **Overall:** Of the 270 eligible shipments, 260 (96.30%)
  satisfy the SMS scheduling business rule, while 10 (3.70%)
  fail due to missing or incorrectly scheduled SMS notifications.

**Comparison of affected shipments:**

The comparison query in `day07-validation.sql` (PART 1.4b)
returned five affected shipments with the following
characteristics:

| Shipment ID | Service | Status | Recipient timezone | Window start (UTC) |
|---:|---|---|---|---|
| 261 | Standard | Delivered | America/Chicago | 2026-11-05 14:06:00 |
| 262 | Express | Delivered | America/Chicago | 2026-11-09 19:32:00 |
| 264 | Standard | Delivered | America/Chicago | 2026-11-11 16:51:00 |
| 265 | Express | InTransit | America/Chicago | 2026-11-11 18:48:00 |
| 266 | Express | InTransit | America/Chicago | 2026-11-06 07:40:00 |

**Comparison findings:**

- **Service:** Two shipments use Standard and three use
  Express. The issue is not limited to a single service type
  among the affected shipments.

- **Status:** Three shipments are Delivered and two are
  InTransit. The issue is not limited to a single shipment
  status among the affected shipments.

- **Delivery window:** All five shipments have different
  delivery window start times. No identical window time
  was identified.

- **Recipient timezone:** All five affected shipments belong
  to recipients in `America/Chicago`.

- **Scheduling error:** All five have the same previously
  verified signed scheduling error of +14 hours.

**Conclusion:** No single shared service type, shipment status,
or delivery window time was identified. The common
characteristics are the America/Chicago recipient timezone
and the consistent +14-hour scheduling error.

These findings support the hypothesis of a systematic
timezone conversion issue. However, 47 of the 52 eligible
America/Chicago shipments have correctly scheduled SMS
notifications, indicating that the issue does not affect
every eligible shipment in that timezone.

**Further investigation:** Inspect the scheduler code and
intermediate timestamps to determine why only a subset
of America/Chicago shipments is affected and confirm the
exact cause and direction of the incorrect timezone conversion.

### 5. Additional tracking-events check

**Check:** `tracking_events` rows whose `shipment_id` has no matching `shipments.id` (LEFT JOIN / IS NULL). **Observed: 0 rows — PASS.** This protects tracking-history referential integrity, including cases where SQLite foreign-key enforcement was disabled during imports. No orphan tracking-event IDs were found.

## Part 2 — Bayside Bakery dashboard discrepancy

### 1–2. Tested hypotheses

Manila's **Saturday, 2026-11-07** runs from **2026-11-06 16:00:00 UTC (inclusive)** to **2026-11-07 16:00:00 UTC (exclusive)**. The supplied dashboard instead uses the UTC date 2026-11-07.

| Hypothesis | SQL test in validation file | Observed finding |
|---|---|---|
| H1. UTC day used instead of Manila day | Separate H1 date-only comparison, retaining exact-case status and soft-deletion filters | Both counts are **12**, but only **9** IDs overlap; **3 UTC-only** and **3 Manila-only** shipments. The date-boundary defect changes shipment membership without changing the total count. |
| H2. Status capitalization differs | Group local-day deliveries by `status` | **14 `Delivered`**, **3 `delivered`** |
| H3. Soft-deleted deliveries are excluded | Local-day query with `is_deleted = 1` | **2** rows: IDs **150, 151** |
| H4. Duplicate shipment references inflate the merchant's count | Original H4 and extended H4b queries in `day07-validation.sql`, grouping by `recipient_ref` with `HAVING COUNT(*) > 1` | **Not supported.** Both queries returned 0 rows. The extended check covers all 17 merchant-local delivery records, including lowercase statuses and soft-deleted shipments. No duplicate recipient references were found. |
| H5. Delivered shipments have missing delivery timestamps | Query shipments with `status = 'Delivered'` and `delivered_at_utc IS NULL` | **Not supported.** The query returned 0 rows. No exact-case `Delivered` shipments with missing delivery timestamps were found for merchant 2. |
| H6. Differences can be decomposed by status and deletion flag | H6 query in `day07-validation.sql`: group merchant-local delivery records by `status` and `is_deleted` | **Verified: 12 active `Delivered` + 3 active `delivered` + 2 soft-deleted `Delivered` = 17.** Lowercase IDs: 119, 123, 124. Soft-deleted IDs: 150, 151. Excluding soft-deleted records gives the correct count of **15**. |

### 3. Which number is correct?

The correct dashboard count is 15 delivered shipments, using the Manila calendar day, case-insensitive status matching, and excluding soft-deleted records. The count of 12 results from UTC and exact-case filtering, while 17 incorrectly includes two soft-deleted shipments.

**PO Follow-up:** Confirm whether legacy lowercase `delivered` status values should be normalized to `Delivered` in the database to maintain data consistency and prevent future reporting discrepancies.

### 4. Same shipments or just the same total?

Two separate comparisons were executed to distinguish the
impact of the date-boundary correction from the combined
date-boundary and status-filter corrections.

#### A. Date-only comparison

The date-only comparison retains `status = 'Delivered'`
and `is_deleted = 0` in both queries, changing only the
date boundary from UTC to the Manila calendar day.

**Observed results:**

| Metric | Count |
|---|---:|
| UTC-day count | 12 |
| Manila-day count | 12 |
| Shared shipment IDs | 9 |
| UTC-only shipments | 3 |
| Manila-only shipments | 3 |
| Total membership differences | 6 |

Although both queries return 12 shipments, they do not
return the same set of shipments.

This confirms a genuine date-boundary defect even though
the total count remains unchanged.

#### B. Original dashboard vs fully corrected dashboard

The original dashboard query uses exact-case status
matching and the UTC calendar day.

The fully corrected query uses the Manila calendar day,
case-insensitive status matching, and excludes
soft-deleted shipments.

**Observed results:**

| Metric | Count |
|---|---:|
| Original dashboard count | 12 |
| Fully corrected dashboard count | 15 |
| Shared shipment IDs | 9 |
| Dashboard-only shipments | 3 |
| Corrected-only shipments | 6 |
| Total membership differences | 9 |
| Net count increase | 3 |

**Shipment membership differences:**

- **Dashboard-only:** 174, 179, 250
  (UTC Nov 7, but Manila Nov 8).

- **Corrected-only due to the date-boundary correction:**
  201, 203, 256
  (UTC Nov 6, but Manila Nov 7).

- **Additional corrected-only shipments due to
  case-insensitive status matching:** 119, 123, 124
  (lowercase `delivered` status).

- **Shared IDs:** 157, 169, 177, 190, 192, 198, 199,
  208, 214.

**Conclusion:**

The date-boundary correction removes three incorrect
shipments and adds three valid shipments, resulting in
no net change in the total count.

Case-insensitive status matching includes three additional
valid shipments with lowercase `delivered` status,
increasing the correct dashboard count from 12 to 15.

Overall, the fully corrected dashboard removes three
shipments and adds six valid shipments, resulting in
nine membership differences and a net increase of three
shipments.

Both comparisons are reproducible using the membership,
summary, and separate H1 date-only queries in
`day07-validation.sql`.

### 5a. Reply to Bayside Bakery

> Hello Bayside Bakery team,
>
> Thank you for reporting the discrepancy. After reviewing the shipment records, we confirmed that the correct delivery count for November 7 (Manila time) is 15 shipments.
>
> The dashboard displayed 12 because it used the wrong date boundary and excluded three valid deliveries due to inconsistent status capitalization. Your reported count of 17 includes two records that have been removed.
>
> We are coordinating with our development team to address these issues. We will provide a confirmed resolution timeline within two business days and notify you once the fix has been deployed and verified.
>
> Thank you for your patience and for bringing this to our attention.

### 5b. Bug report — Delivered-on-date dashboard

**Title:** Bayside Bakery delivered-day tile uses incorrect date boundaries and case-sensitive status filtering

**Severity:** Medium — inaccurate customer-facing delivery metrics and shipment membership.

**Proposed Priority:** High (merchant-visible data); to confirm with PO.

**Preconditions:**
- Merchant 2 (`Bayside Bakery`) timezone is `Asia/Manila`.
- Test date: 2026-11-07.
- Populated `parcelpoint(1).db`.

**Steps to reproduce:**

1. Run the supplied dashboard query for merchant 2 on 2026-11-07.
2. Run the corrected dashboard query using the Manila-day UTC range, `LOWER(status) = 'delivered'`, and `is_deleted = 0`.
3. Compare the shipment counts and IDs using the updated membership and summary queries.
4. Run the status and deletion breakdown query to investigate the merchant's reported count of 17.

**Expected:**

The delivered-day tile should return **15 delivered shipments** based on the following reporting definition:

- Use the merchant's local calendar day (`Asia/Manila`).
- Include shipments with `Delivered` or `delivered` status using case-insensitive status matching.
- Exclude soft-deleted shipments (`is_deleted = 0`).
- Use `delivered_at_utc` within the UTC range from `2026-11-06 16:00:00` (inclusive) to `2026-11-07 16:00:00` (exclusive).

**Actual:**

The original dashboard returns **12 shipments** instead of the expected **15 shipments**.

The investigation identified the following causes:

- **Incorrect date boundary:** The dashboard uses the UTC calendar day instead of the merchant's Manila calendar day, resulting in shipments from the wrong local date being included and valid shipments being excluded.
- **Case-sensitive status filtering:** The dashboard uses `status = 'Delivered'`, excluding three valid merchant-local shipments with lowercase `delivered` status.
- **Soft-deleted records:** The merchant's reported count of 17 includes two soft-deleted shipments. These records are correctly excluded from the dashboard and should remain excluded.

The merchant-local delivery records consist of 12 active `Delivered`, 3 active `delivered`, and 2 soft-deleted `Delivered` shipments. Excluding the two soft-deleted shipments produces the correct dashboard count of **15**.

**Evidence:**

- Original dashboard count: 12.
- Fully corrected dashboard count: 15.
- Shared shipment count: 9.
- Dashboard-only shipment count: 3.
- Corrected-only shipment count: 6.
- Total membership differences: 9.
- Net count increase: 3.

**Shipment-level evidence:**

- Dashboard-only shipment IDs: 174, 179, 250.
- Corrected-only shipment IDs: 119, 123, 124, 201, 203, 256.
- Shared shipment IDs: 157, 169, 177, 190, 192, 198,
  199, 208, 214.
- Lowercase-status shipment IDs: 119, 123, 124.
- Soft-deleted shipment IDs: 150, 151.

**Date-only comparison:**

- UTC-day count: 12.
- Manila-day count: 12.
- Shared shipment count: 9.
- UTC-only shipment count: 3.
- Manila-only shipment count: 3.

The date-only comparison confirms that the incorrect
UTC date boundary changes shipment membership even
when the total count remains unchanged.

The fully corrected comparison confirms that applying
both the Manila date boundary and case-insensitive
status matching produces the expected count of 15.

- Merchant 2 timezone: `Asia/Manila`, verified in the
  `merchants` table.
- Supporting SQL queries: `day07-validation.sql`.

**Status:** Reproduced. Incorrect UTC date-boundary handling and case-sensitive status filtering confirmed. The corrected reporting definition uses the merchant-local calendar day, case-insensitive status matching, and excludes soft-deleted shipments.

**Open PO Question:** Confirm whether legacy lowercase `delivered` status values should be normalized to `Delivered` in the database to maintain data consistency and prevent future reporting discrepancies.
