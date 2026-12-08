# Day 08 — Defects, troubleshooting, and a release call

## Part 1 — Severity vs. Priority

| # | Severity | Priority | Reasoning |
|---|---|---|---|
| 1 | Low | High | Outdated branding does not break functionality, but tomorrow's merchant-wide rebrand makes correction urgent. |
| 2 | Critical | Critical | Intermittent double charges cause direct financial harm and require urgent containment, refund/reconciliation, and a fix. |
| 3 | High | Low | A crash prevents completing the photo flow for oversized files, but typical camera photos (3–8 MB) are below the 25 MB trigger; verify other sources. |
| 4 | Low | Medium | Backend authorization correctly prevents refunds, but showing an unauthorized action misleads staff and may create support tickets. |
| 5 | Critical | Critical | ID manipulation exposes other merchants' labels (potential personal/address data): a cross-tenant authorization and privacy failure. |
| 6 | Low | Low | A misspelling affects localization quality but not delivery status or workflow; raise if wording changes meaning. |
| 7 | Medium | High | The one-hour window and self-correction cap the severity while the visible money figure drives the priority. |
| 8 | Medium | Medium | A stale shipment list affects 3% of devices and can cause mistaken decisions; a workaround may exist, but needs verification. |

**Priority confirmation:** The Product Owner normally confirms business priority, with input from the PM, engineering lead, security/privacy owner (especially #5), finance/operations (#2 and #7), and brand/marketing (#1). QA proposes severity and priority; engineering and incident leads can escalate urgent production incidents immediately.

### Two defects to raise with the Product Owner today

**#5 (cross-merchant label download)** and **#2 (duplicate batch charge)** present the highest direct customer, security, and financial risks. Escalate #1 separately to the brand/release owner today because its launch deadline is tomorrow.

> Hi [PO], I recommend immediate escalation of two critical ParcelPoint defects: **#5**, changing a label ID lets one merchant download another merchant's shipping labels (cross-merchant data exposure), and **#2**, an interrupted 50-parcel booking sometimes results in a duplicate charge (~1 in 200 occurrences under the stated conditions). Can we confirm **Critical** priority for both today? I propose restricting vulnerable label access while engineering investigates authorization, and containing duplicate billing with reconciliation/refunds and idempotency checks. Please confirm owners and the release decision today. I will provide reproduction steps and evidence as soon as verified.

## Part 2 — Rewritten bug reports

The original reports do not establish the exact screens, test data, build, expected business rules, or reproducibility. The following are **investigation-ready draft reports**, not claims of observed reproduction. Fill the bracketed fields and execute the listed checks before filing as verified defects.

### BUG A — Tracking page fails to display shipment status when opened

**Environment:**
- **App/web build:** ParcelPoint v3.4.0 (verified via `/health`)
- **Platform:** [Collect: Confirm whether the issue occurred on the web application or mobile app; ask the reporter.]
- **OS:** [Collect: Ask reporter or check Settings > System > About]
- **Device/model:** [Collect: Ask reporter or check device system information]
- **Browser and version:** [Collect: Check browser Settings > About]
- **Test account/role:** [Collect: Ask reporter for the account and role used]
- **Merchant time zone:** [Collect: Check merchant profile/settings or confirm with reporter; record IANA time zone if available]

**Reproduction assumption:** The following reproduction steps assume the issue occurred on the web application. Confirm the actual platform with the reporter and adjust the reproduction steps accordingly.

**Preconditions:** Use merchant_admin that has access to a valid shipment with a known tracking ID and status. The browser has an active internet connection.

**Steps:** 
1. Open ParcelPoint web application in Google Chrome.
2. Log in as merchant_admin. 
3. Navigate to Tracking Page.
4. Enter [known shipment ID, e.g., 1001].
5. Wait for 3 seconds and record UI and network response. 
6. Refresh the page and repeat using another valid tracking ID to isolate the trigger.

**Expected:** The Tracking page successfully loads and displays the correct shipment status associated with the tracking ID.

**Actual:** [Collect: Ask the reporter what appears on the Tracking page (blank page, loading spinner, or error message). Request a screenshot, capture the HTTP status of the tracking request using Chrome DevTools Network tab or a HAR file from the affected session, and check the browser Console for errors.]

**Evidence:** Screen recording/screenshot with sensitive details redacted; Chrome Console and Network/HAR (sanitize tokens/cookies); request/response IDs, timestamps, logs, and expected shipment status from a trusted source.

**Scope:** Pending verification. The affected browsers, operating systems, devices, and shipment statuses have not yet been confirmed.
- **Checked:** None yet.
- **To check:** Chrome, Edge, and Safari on desktop using supported operating systems; mobile web on Android and iOS; at least two valid tracking IDs with different shipment statuses (e.g., InTransit and Delivered).
- **Results:** [Collect: Record the browser and version, operating system, device, tracking ID, shipment status, whether the issue occurs, and any observed error messages or network failures for each test.]

**Severity: High** The defect prevents merchants from viewing shipment status, affecting a core tracking functionality. Users cannot reliably monitor shipment progress, potentially causing operational delays and increased customer support inquiries.

**Priority: High** Shipment tracking is an essential merchant-facing feature. The defect should be prioritized for resolution before the next release because it directly affects shipment visibility and user experience. The Product Owner (PO) should confirm the final priority based on business impact, affected users, and release timelines.

### BUG B — Android app intermittently closes after rotating device on Create Shipment screen

**Environment:**
- **Platform:** Android app (reported)
- **Android version:** [Collect: Ask reporter or check Settings > About phone > Software information]
- **Device/model:** [Collect: Ask reporter or check Settings > About phone]
- **App build:** [Collect: Check the app About screen or Settings > Apps > ParcelPoint]
- **Sandbox API version:** ParcelPoint v3.4.0 (verified via `/health`)
- **Test account/role:** [Collect: Ask reporter for the account and role used]
- **Merchant time zone:** [Collect: Check merchant profile/settings or confirm with reporter; record IANA time zone if available]

**Preconditions:** App installed with clean launch; user authenticated and permitted to create shipments; test data available; record battery optimization, available memory, and network state.

**Steps:** 
1. Launch ParcelPoint app in portrait. 
2. Open Create Shipment. 
3. Fill required fields on screen. 
4. Rotate portrait to landscape.
5. Repeat at least 5 times, logging each outcome; test a fresh launch and a partially completed form separately.

**Expected:** App remains open, preserves entered form data where required, and adapts or handles orientation safely without a crash.

**Actual:** App closes sometimes. [Collect: Record the number of crashes out of 5 rotations, the screen state when the crash occurs, and how long after rotation the app closes. Ask the reporter whether the issue occurs with auto-rotate enabled or disabled and whether a form field was focused when the crash occurred.]

**Evidence:** Video showing orientation and termination, Android logcat filtered by app package and crash/fatal exception, crash report/stack trace, build identifier, timestamp, and reproducibility count.

**Scope:** Pending verification. No devices or Android versions have been tested yet.
- **Checked:** None yet.
- **To check:** Android 14, 15, and 16 on Samsung and Google Pixel devices; portrait and landscape orientation lock; fresh installation versus app upgrade.
- **Results:** [Collect: Record affected devices, Android versions, orientation settings, installation types, and whether the crash occurs in each test.]

**Severity: High** The unexpected app closure interrupts the shipment creation process and may cause merchants to lose entered information, requiring them to restart the process. This affects a core business function, even though data loss has not yet been confirmed.

**Priority: High** The defect affects a frequently used merchant workflow and should be fixed before the next release if reproducible. The intermittent crash creates a risk of disrupted shipment bookings and a poor user experience. The Product Owner (PO) should confirm the final priority based on business impact, affected users, and release timelines.

### BUG C — Standard shipment displays incorrect delivery date (Sunday instead of Monday) for US merchant

**Environment:**
- **App/web build:** ParcelPoint v3.4.0 (verified via `/health`)
- **Platform:** [Collect: Confirm whether the issue occurred on the web application or mobile app; ask the reporter.]
- **OS:** [Collect: Ask reporter or check Settings > System > About]
- **Device/model:** [Collect: Ask reporter or check device system information]
- **Browser and version:** [Collect: Check browser Settings > About]
- **Test account/role:** [Collect: Confirm US merchant account and `merchant_admin` role]
- **Merchant time zone:** `America/Chicago` (proposed reproduction configuration; verify actual merchant setting)
- **Browser/device time zone:** [Collect: Check device time-zone settings]
- **Locale:** [Collect: Check browser locale, e.g., `en-US`]

**Reproduction assumption:** The following reproduction steps assume the issue occurred on the web application. Confirm the actual platform with the reporter and adjust the reproduction steps accordingly.

**Preconditions:**
- Merchant is logged into the ParcelPoint web application with a US merchant account configured to use `America/Chicago`.
- Standard shipping service is enabled.
- Valid shipment details are available.
- Expected delivery date must be confirmed against the shipping SLA, cutoff time, business-day calendar, and holidays.

**Steps to Reproduce:**
1. Log in as a US merchant with the `merchant_admin` role.
2. Set the merchant time zone to `America/Chicago`.
3. Create a Standard shipment on Friday, November 13, 2026, at 20:30 CST (Saturday, November 14, 2026, at 02:30 UTC).
4. Submit the shipment and view the estimated delivery date.
5. Record the displayed delivery date and compare it with the expected date based on the merchant's local time zone.
6. Repeat the same booking scenario using a Philippine merchant configured with `Asia/Manila` as a control.
7. Repeat the test for the US merchant with a Monday-morning booking to check whether the issue occurs outside the Friday-evening time boundary.

**Expected:** The system displays the next business day as the estimated delivery date for the Standard shipment, according to the shipping SLA and merchant's local time zone. [Confirm: Verify the delivery cutoff time, business-day rules, and holiday calendar with the Product Owner.]

**Actual:** The system displays Sunday instead of Monday as the estimated delivery date (as reported; not yet reproduced). [Collect: Confirm the exact booking date/time, displayed delivery date, merchant time zone, and screenshots with the reporter.]

**Hypothesis:** The system may calculate the estimated delivery date using UTC instead of the merchant's local time zone (`America/Chicago`), causing incorrect weekend handling and displaying Sunday instead of Monday.

**Evidence to Collect:**
- Screenshot showing the estimated delivery date.
- Booking timestamp in `America/Chicago` and UTC.
- Raw estimated delivery date returned by the API.
- Browser Network request and response or HAR file.
- Results of the Philippine merchant and Monday-morning control tests.

**Scope:**
- **Checked:** None yet.
- **To check:** US merchant in `America/Chicago`, Philippine merchant in `Asia/Manila`, and US merchant with a Monday-morning booking.
- **Results:** [Collect: Record the displayed and expected delivery dates for each scenario.]

**Severity: Medium** The defect displays an incorrect estimated delivery date, potentially misleading merchants and recipients about when their shipments will arrive. Although shipment creation remains functional, inaccurate delivery information can cause customer confusion, scheduling problems, and additional support inquiries.

**Priority: High** The defect affects customer-visible delivery information for US merchants and should be prioritized for correction before the next release. Incorrect delivery estimates may negatively affect customer trust and create avoidable delivery expectations. The Product Owner (PO) should confirm the final priority based on affected merchants, business impact, and release timelines.

## Part 3 — Evidence capture without special tools

### 3.1 Observation – HAR File and Local Storage

While testing the Playwright TodoMVC application, I
enabled Preserve log in Chrome DevTools Network and
reloaded the page to capture the initial page-load
HTTP requests.

I added two todo items while network recording
remained active:

- Pack parcel R-0001
- Ship parcel R-0002

Both todo items were successfully displayed in the
application, with the remaining item count showing
`2 items left`.

The exported HAR file contains one page and six HTTP
request entries:

| Method | Resource | HTTP Status |
|---|---|---|
| GET | /todomvc/ | 200 OK |
| GET | base.css | 200 OK |
| GET | index.css | 200 OK |
| GET | director.js | 200 OK |
| GET | bundle.js | 200 OK |
| GET | favicon.ico | 404 Not Found |

No todo creation API requests were identified in
the exported HAR file.

The Network tab request count was recorded as 6
after reloading, 7 after adding the first todo,
and 7 after adding the second todo. However, the
exported HAR contains only six request entries.
The additional request could not be identified
from the exported evidence and requires further
verification.

The previously captured Local Storage evidence
shows that todo items are stored locally in the
browser under the `react-todos` key.

The Console screenshot shows a React DevTools
informational message and a `404 Not Found` error
for `favicon.ico`. The favicon error did not prevent
the two todo items from being successfully displayed.

These observations support that TodoMVC handles
todo creation locally in the browser. However,
the Network request count discrepancy should be
investigated before concluding that no additional
HTTP requests occurred during the interactions.

**Evidence:**

- [TodoMVC_Network_Chrome158.har](evidence/TodoMVC_Network_Chrome158.har)
- [TodoMVC_Console_Chrome158.webp](evidence/TodoMVC_Console_Chrome158.png)
- [TodoMVC_LocalStorage_Chrome158.webp](evidence/TodoMVC_LocalStorage_Chrome158.png)

### 3.2 Performance Measurement Results

The performance measurements were repeated with the
**Disable cache** option enabled in Chrome DevTools
throughout all six runs to minimize the influence of
browser HTTP caching.

The same device emulation profile, browser version,
viewport dimensions, and other testing conditions were
maintained. Only the network throttling profile was changed.

| Run | Slow 4G Load (ms) | No throttling Load (ms) |
|---|---:|---:|
| 1 | 2710 ms | 912 ms |
| 2 | 2730 ms | 177 ms |
| 3 | 2690 ms | 184 ms |
| **Mean** | **2710 ms** | **424.33 ms** |
| **Median** | **2710 ms** | **184 ms** |

#### Mean and Median Load Time Calculations

**Slow 4G:**

- Mean: (2710 + 2730 + 2690) / 3 = 2710 ms
- Sorted measurements: 2690, 2710, 2730 ms
- Median: 2710 ms

**No throttling:**

- Mean: (912 + 177 + 184) / 3 = 424.33 ms
- Sorted measurements: 177, 184, 912 ms
- Median: 184 ms

#### Performance Analysis

| Metric | Slow 4G | No throttling |
|---|---:|---:|
| Mean load time | 2710 ms | 424.33 ms |
| Median load time | 2710 ms | 184 ms |
| Minimum load time | 2690 ms | 177 ms |
| Maximum load time | 2730 ms | 912 ms |
| Range | 40 ms | 735 ms |

- **Mean-based difference:** 2285.67 ms
- **Mean-based performance ratio:** Approximately 6.39x
  (2710 / 424.33).
- **Median-based difference:** 2526 ms
- **Median-based performance ratio:** Approximately 14.73x
  (2710 / 184).

#### Additional Observations

- The Slow 4G measurements were relatively consistent,
  ranging from 2690 ms to 2730 ms, with a difference
  of 40 ms between the minimum and maximum values.

- The No throttling measurements showed greater
  variability. The first run recorded 912 ms, while
  the subsequent runs recorded 177 ms and 184 ms.

- The first No throttling measurement significantly
  influenced the mean of 424.33 ms. The median of
  184 ms provides a complementary view that is less
  affected by the unusually slow first run.

- Since browser HTTP caching was disabled throughout
  the test, the difference cannot be attributed to
  browser HTTP cache reuse without further evidence.
  Other factors, such as network variability, cold
  connection establishment, server response time,
  or browser initialization, may have contributed
  to the difference.

- All three measurements were retained in the mean
  calculation because there was no verified reason
  to exclude the first run.

- The cause of the slower first run has not been
  confirmed. Additional test runs are recommended
  to determine whether the first reload is
  consistently slower than subsequent reloads.

#### Conclusion

The controlled performance retest indicates that the
TodoMVC application has a mean Load time of
**2710 ms under Slow 4G**, compared with
**424.33 ms under No throttling**.

The median Load time was **2710 ms under Slow 4G**
and **184 ms under No throttling**.

Under the recorded testing conditions:

- The mean Load time under Slow 4G was approximately
  **6.39 times as long** as under No throttling.
- The median Load time under Slow 4G was approximately
  **14.73 times as long** as under No throttling.

Both statistics are presented to provide a more
transparent interpretation of the measured results.
The mean includes all observed measurements, while
the median is less affected by the unusually slow
first No throttling run.

The developer message in Section 3.3 uses the
mean-based ratio as its primary comparison and
includes the median-based ratio as a complementary
measure.

However, the limited sample size of three runs per
condition and the variability observed under
No throttling should be considered when interpreting
the results.

Chrome DevTools device emulation does not fully
represent the CPU, memory, or rendering capabilities
of physical Android devices.

Further testing on real devices is recommended to
investigate potential performance issues related to
JavaScript execution, rendering, memory usage, and
network requests.

### 3.3 5-Line Performance Note

1. **Measured:** Chrome DevTools Network "Load" event time for TodoMVC across three page reloads per network condition.

2. **Conditions:** Google Chrome **158.0.8127.108**, device emulation **Samsung Galaxy A55 (360 × 800 px, DPR 3)**, **Disable cache checked throughout all six runs**, Slow 4G versus No throttling; test timestamp **2026-12-07 15:31:10 (UTC+08:00)**. All other testing conditions remained consistent.

3. **Slow 4G:** **2710 ms, 2730 ms, 2690 ms**; mean **2710 ms**; median **2710 ms**.

4. **No throttling:** **912 ms, 177 ms, 184 ms**; mean **424.33 ms**; median **184 ms**.

5. **Developer message:** "A user reports slowness on older phones. The controlled retest with browser HTTP caching disabled shows a mean Load time of 2710 ms under Slow 4G compared with 424.33 ms under No throttling, approximately 6.39 times as long (mean-based comparison). The median-based comparison is approximately 14.73 times as long (2710 ms versus 184 ms). The first No throttling run of 912 ms significantly influenced the mean and was retained because there was no verified reason to exclude it. Additional measurements are recommended to investigate whether the slower first run is consistently associated with cold connection establishment or other factors. Real-device testing is also recommended to investigate CPU/memory usage, JavaScript execution, rendering, and network activity. These emulated load times alone do not establish older-phone performance."

### 3.4 (optional) Skipped: no Android device with Developer options available.
