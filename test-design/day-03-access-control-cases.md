# Negative and Security Test Cases

**Purpose:** Design-only security test cases for Day 5 execution.  
**Techniques:** Authorization matrix testing, negative testing, IDOR/BOLA, token validation, state transition testing.  
**Total:** 25 cases (11 Critical, 14 High).

## Test data

| Shipment | Setup |
|---|---|
| SHP-101 | Merchant A (ID 1), InTransit, not assigned to Courier A (ID 7) |
| SHP-201 | Merchant B (ID 2), InTransit |
| SHP-301 | Merchant A (ID 1), assigned to Courier A (ID 7), InTransit |
| SHP-302 | Merchant B (ID 2), assigned to Courier B (a valid courier ID other than 7, pending fixture verification), InTransit |
| SHP-401 | Merchant A (ID 1), Delivered |
| SHP-402 | Merchant A (ID 1), Cancelled, assigned to Courier A (ID 7) |

## Users

| User | Password | Role | Merchant / Access Scope | Logical Name Mapping |
|---|---|---|---|---|
| ana | see the sandbox README | merchant_admin | 1 (Northwind Crafts) | Merchant A = Merchant ID 1 |
| ben | see the sandbox README | merchant_staff | 1 (Northwind Crafts) | Merchant A = Merchant ID 1 |
| cara | see the sandbox README | merchant_admin | 2 (Bayside Bakery) | Merchant B = Merchant ID 2 |
| sam | see the sandbox README | support | read-only by policy | Support |
| dex | see the sandbox README | courier (id 7) | sees only shipments assigned to courier 7 | Courier A = Courier ID 7 |

### Courier B — Test Data Setup

Courier B represents another courier whose ID is different from Courier A (ID 7). No separate Courier B login account is currently documented in the sandbox users table.

Before Day 5 execution, verify that SHP-302 exists, belongs to Merchant B, is in InTransit status, and is assigned to a valid courier ID other than 7.

If the required assignment does not exist, coordinate with Development to prepare the test fixture before executing TC-019 and TC-020.

A separate Courier B login is not required for TC-019 and TC-020 because both requests are executed using Courier A's authentication token.

## Endpoints

| Method | Path | Notes |
|---|---|---|
| GET | `/health` | No token needed |
| POST | `/auth/login` | Body `{"username","password"}` → `{"token","role","merchantId"}` |
| GET | `/shipments` | Shipments you are allowed to see. Optional `?status=Delivered` |
| POST | `/shipments` | Create. Body `{"recipientName","city","weightKg","service"}` |
| GET | `/shipments/{id}` | One shipment |
| GET | `/shipments/{id}/events` | Tracking history |
| PATCH | `/shipments/{id}/status` | Body `{"status": "PickedUp"}` |

Unless stated otherwise, requests include `Authorization: Bearer <role-specific-token>`. All requests use JSON where a body is shown. `401` for missing/invalid authentication and `403` for forbidden actions are assumed defaults. Courier read denial response codes need confirmation. Disallowed shipment status transitions return `409 Conflict`, as specified in the sandbox README. A valid token from a different user is evaluated as *that token owner's identity*, not automatically rejected.

## Positive Controls — Day 5 Execution Prerequisites

Before executing the negative and security test cases, Day 5 must execute the following positive controls to verify that authentication tokens, shipment test data, and authorized access are working as expected.

| Control ID | User | Role | Request | Expected Result |
|---|---|---|---|---|
| PC-001 | ana | merchant_admin (Merchant A) | `GET {{baseurl}}/shipments/SHP-101` | `200 OK`; returns SHP-101 belonging to Merchant A. |
| PC-002 | ben | merchant_staff (Merchant A) | `GET {{baseurl}}/shipments/SHP-101` | `200 OK`; returns SHP-101 belonging to Merchant A. |
| PC-003 | cara | merchant_admin (Merchant B) | `GET {{baseurl}}/shipments/SHP-201` | `200 OK`; returns SHP-201 belonging to Merchant B. |
| PC-004 | sam | support | `GET {{baseurl}}/shipments/SHP-201` | `200 OK`; returns SHP-201 through authorized read-only access. |
| PC-005 | dex | courier (ID 7) | `GET {{baseurl}}/shipments/SHP-301` | `200 OK`; returns SHP-301 assigned to courier ID 7. |
| PC-006 | cara | merchant_admin (Merchant B) | `GET {{baseurl}}/shipments/SHP-302` | `200 OK`; returns SHP-302 belonging to Merchant B, with its assigned courier ID different from 7. |

### Execution Rules

- Day 5 must execute all positive controls before running the negative and security test cases.
- Each request must use a valid authentication token belonging to the specified user.
- Verify both the HTTP status code and the returned shipment details.
- If a positive control fails, investigate the authentication token, shipment fixture, user permissions, and sandbox configuration before executing dependent negative test cases.
- Mark dependent negative test cases as Blocked until the failed prerequisite is resolved.
- Do not interpret a denial response as successful authorization enforcement when the corresponding positive control has failed.

These positive controls are execution prerequisites and are tracked separately from the 25 negative and security test cases.

## A. Role-based access restrictions

### TC-001 — Merchant admin reads another merchant's shipment
- **Priority:** Critical
- **User:** merchant_admin, Merchant A
- **Request:** `GET {{baseurl}}/shipments/SHP-201`
- **Body:** None
- **Expected:** `404 Not Found`; no shipment details disclosed.
- **Why:** Prevents cross-merchant data exposure.
- **Critical justification:** Another merchant's shipment data could be exposed.


### TC-002 — Merchant staff reads another merchant's shipment
- **Priority:** Critical
- **User:** merchant_staff, Merchant A
- **Request:** `GET {{baseurl}}/shipments/SHP-201`
- **Body:** None
- **Expected:** `404 Not Found`; no shipment details disclosed.
- **Why:** Enforces tenant isolation for staff.
- **Critical justification:** Another merchant's shipment data could be exposed.


### TC-003 — Support creates shipment
- **Priority:** High
- **User:** support
- **Request:** `POST {{baseurl}}/shipments`
- **Body:** `{"recipientName":"Test Recipient","city":"Cebu City","weightKg":2,"service":"Standard"}`
- **Expected:** `403 Forbidden`; no shipment created.
- **Why:** Support has no shipment creation permission.


### TC-004 — Courier creates shipment
- **Priority:** High
- **User:** courier, Courier A
- **Request:** `POST {{baseurl}}/shipments`
- **Body:** `{"recipientName":"Test Recipient","city":"Cebu City","weightKg":2,"service":"Standard"}`
- **Expected:** `403 Forbidden`; no shipment created.
- **Why:** Couriers cannot perform merchant-only actions.


### TC-005 — Support changes Merchant A shipment status
- **Priority:** High
- **User:** support
- **Request:** `PATCH {{baseurl}}/shipments/SHP-101/status`
- **Body:** `{"status":"Delivered"}`
- **Expected:** `403 Forbidden`; status unchanged.
- **Why:** Read access does not grant write access.


### TC-006 — Support changes Merchant B shipment status
- **Priority:** High
- **User:** support
- **Request:** `PATCH {{baseurl}}/shipments/SHP-201/status`
- **Body:** `{"status":"Delivered"}`
- **Expected:** `403 Forbidden`; status unchanged.
- **Why:** Support cannot change status for any merchant.


## B. ID tampering / IDOR / BOLA

### TC-007 — Merchant admin tampers with shipment ID letter case
- **Priority:** Critical
- **User:** merchant_admin, Merchant A
- **Precondition:** SHP-201 belongs to Merchant B and is not accessible to Merchant A.
- **Request:** `GET {{baseurl}}/shipments/shp-201`
- **Body:** None
- **Expected:** `404 Not Found`; no shipment details disclosed.
- **Why:** Verifies that changing the letter case of a shipment ID does not bypass object-level authorization.
- **Critical justification:** Inconsistent ID normalization and authorization checks could expose another merchant's shipment details.


### TC-008 — Merchant staff tampers with shipment ID using trailing characters
- **Priority:** Critical
- **User:** merchant_staff, Merchant A
- **Precondition:** SHP-201 belongs to Merchant B and is not accessible to Merchant A.
- **Request:** `GET {{baseurl}}/shipments/SHP-201abc`
- **Body:** None
- **Expected:** `404 Not Found`; no shipment details disclosed.
- **Why:** Verifies that appending characters to a shipment ID does not bypass object-level authorization through improper ID parsing or normalization.
- **Critical justification:** Improper handling of manipulated shipment IDs could expose another merchant's shipment details.


### TC-009 — Merchant admin tampers with write shipment ID
- **Priority:** Critical
- **User:** merchant_admin, Merchant A
- **Request:** `PATCH {{baseurl}}/shipments/SHP-201/status` (replace `SHP-101`)
- **Body:** `{"status":"Delivered"}`
- **Expected:** `404 Not Found`; SHP-201 unchanged.
- **Why:** Write requests need independent ownership checks.
- **Critical justification:** Another merchant's delivery record could be irreversibly altered.

### TC-010 — Merchant staff tampers with write shipment ID
- **Priority:** Critical
- **User:** merchant_staff, Merchant A
- **Request:** `PATCH {{baseurl}}/shipments/SHP-201/status` (replace `SHP-101`)
- **Body:** `{"status":"Returned"}`
- **Expected:** `404 Not Found`; SHP-201 unchanged.
- **Why:** Prevents cross-merchant shipment manipulation.
- **Critical justification:** Unauthorized returns can affect money and delivery records.


### TC-011 — Merchant Admin Cannot Enumerate Shipment IDs
- **Priority:** Critical
- **User:** merchant_admin, Merchant A
- **Precondition:** SHP-201 belongs to Merchant B; SHP-999 does not exist.
- **Request 1:** `GET {{baseurl}}/shipments/SHP-201`
- **Request 2:** `GET {{baseurl}}/shipments/SHP-999`
- **Body:** None
- **Expected:** Both requests return `404 Not Found` with identical response bodies and no shipment details disclosed.
- **Why:** Verify that the API does not reveal whether a shipment belongs to another merchant or does not exist.
- **Critical justification:** Different responses could allow attackers to enumerate valid shipment IDs and identify other merchants' shipments.


### TC-012 — Merchant Staff Cannot Enumerate Shipment IDs
- **Priority:** Critical
- **User:** merchant_staff, Merchant A
- **Precondition:** SHP-201 belongs to Merchant B; SHP-999 does not exist.
- **Request 1:** `GET {{baseurl}}/shipments/SHP-201`
- **Request 2:** `GET {{baseurl}}/shipments/SHP-999`
- **Body:** None
- **Expected:** Both requests return `404 Not Found` with identical response bodies and no shipment details disclosed.
- **Why:** Verify that merchant staff cannot determine which shipment IDs exist outside their authorized access.
- **Critical justification:** Exposing valid shipment IDs could help attackers identify and target shipments belonging to other merchants.


**Why is it a problem if read returns 404 but write returns 200?** The read endpoint blocks cross-merchant access, but the write endpoint fails object-level authorization. A user can alter a shipment they cannot view. Each HTTP method and object must be authorized independently; verify there are no downstream side effects.

## C. Authentication and token security

### TC-013 — Missing token
- **Priority:** High
- **User:** unauthenticated
- **Request:** `GET {{baseurl}}/shipments/SHP-101` without Authorization header
- **Body:** None
- **Expected:** `401 Unauthorized`.
- **Why:** Protected resources require authentication.


### TC-014 — Malformed token
- **Priority:** High
- **User:** invalid-token caller
- **Request:** `GET {{baseurl}}/shipments/SHP-101` with `Authorization: Bearer invalid.token.value`
- **Body:** None
- **Expected:** `401 Unauthorized`.
- **Why:** Invalid token structure/signature must be rejected.


### TC-015 — Another user's valid token, unauthorized object
- **Priority:** Critical
- **User:** Caller presents Merchant B user's valid token
- **Request:** `GET {{baseurl}}/shipments/SHP-101` with Merchant B token
- **Body:** None
- **Expected:** `404 Not Found`, because token owner Merchant B cannot read Merchant A shipment.
- **Why:** Permissions must derive from the authenticated token identity.
- **Critical justification:** Incorrect identity handling could expose data across merchants.


### TC-016 — Logout session
- **Priority:** High
- **Execution status:** Blocked - no logout endpoint in sandbox
- **User:** Authenticated user (merchant_admin)
- **Precondition:** User obtains a fresh authentication token through `POST /auth/login`, separate from tokens used by other test cases.
- **Request:** `POST {{baseurl}}/auth/logout` (proposed endpoint)
- **Body:** None
- **Expected:** Not executable in the current sandbox. The logout endpoint and its expected response code require confirmation from Development.
- **Why:** Logging out should securely terminate the authenticated session according to the approved session management requirements.
- **High justification:** Without a supported token revocation mechanism, a compromised token may remain usable until expiration.
- **Blocker:** No logout endpoint is implemented in `sandbox/server.js` or documented in `sandbox/README.md`.


### TC-017 — Access protected resource using token after logout
- **Priority:** High
- **Execution status:** Blocked - no logout endpoint in sandbox
- **User:** Logged-out user (previously authenticated merchant_admin)
- **Precondition:** User obtains a fresh authentication token, saves it for reuse, and successfully logs out through a supported logout endpoint.
- **Request:** `GET {{baseurl}}/shipments/SHP-101` with `Authorization: Bearer <logged_out_token>`
- **Body:** None
- **Expected:** `401 Unauthorized`; no shipment information is returned, once logout and server-side token revocation are supported and confirmed.
- **Why:** Verifies that revoked authentication tokens cannot be reused to access protected resources.
- **High justification:** A compromised token may remain usable after the legitimate user attempts to terminate their session.
- **Blocker:** TC-016 cannot be executed because the sandbox does not implement a logout endpoint.


## D. Courier assignment and cancellation restrictions

### TC-018 — Courier reads unassigned shipment of same merchant
- **Priority:** High
- **User:** Courier A
- **Request:** `GET {{baseurl}}/shipments/SHP-101`
- **Body:** None
- **Expected:** `404 Not Found`
- **Why:** Courier reads must be limited to assigned shipments.


### TC-019 — Courier reads another courier's shipment
- **Priority:** High
- **User:** Courier A
- **Request:** `GET {{baseurl}}/shipments/SHP-302`
- **Body:** None
- **Expected:** `404 Not Found`
- **Why:** Assignment, not merchant ownership, determines courier access.


### TC-020 — Courier changes unassigned shipment status
- **Priority:** Critical
- **User:** Courier A
- **Request:** `PATCH {{baseurl}}/shipments/SHP-302/status`
- **Body:** `{"status":"Delivered"}`
- **Expected:** `404 Not Found`
- **Why:** Couriers must not modify shipments assigned to other couriers.
- **Critical justification:** False delivery confirmation can trigger financial and operational losses.


### TC-021 — Courier changes Cancelled shipment
- **Priority:** High
- **User:** Courier A (assigned to SHP-402)
- **Precondition:** SHP-402 is already in Cancelled status.
- **Request:** `PATCH {{baseurl}}/shipments/SHP-402/status`
- **Body:** `{"status":"InTransit"}`
- **Expected:** `403 Forbidden` per explicit courier rule; status remains Cancelled.
- **Why:** Courier cannot update a Cancelled shipment even when assigned.


### TC-022 — Courier Attempts to Cancel an Assigned Shipment
- **Priority:** High
- **User:** Courier A (assigned to SHP-301)
- **Precondition:** SHP-301 belongs to Merchant A, is assigned to Courier A, and is in InTransit status.
- **Request:** `PATCH {{baseurl}}/shipments/SHP-301/status`
- **Body:** `{"status":"Cancelled"}`
- **Expected:** `403 Forbidden` per explicit courier rule; SHP-301 remains InTransit.
- **Why:** Courier cannot cancel a shipment even when assigned.


## E. Final-state and invalid transition protection

### TC-023 — Delivered back to InTransit
- **Priority:** Critical
- **User:** merchant_admin, Merchant A
- **Request:** `PATCH {{baseurl}}/shipments/SHP-401/status`
- **Body:** `{"status":"InTransit"}`
- **Expected:** `409 Conflict`; shipment status remains Delivered.
- **Why:** Delivered is a final state. Per the sandbox README status transition rule, disallowed status transitions return `409 Conflict`.
- **Critical justification:** Reopening completed deliveries can corrupt final records and settlements.


### TC-024 — Delivered back to PickedUp
- **Priority:** High
- **User:** merchant_staff, Merchant A
- **Request:** `PATCH {{baseurl}}/shipments/SHP-401/status`
- **Body:** `{"status":"PickedUp"}`
- **Expected:** `409 Conflict`; shipment status remains Delivered.
- **Why:** Delivered is a final state and cannot transition back to PickedUp. Per the sandbox README status transition rule, disallowed status transitions return `409 Conflict`.


### TC-025 — Cancelled back to InTransit
- **Priority:** High
- **User:** merchant_admin, Merchant A
- **Request:** `PATCH {{baseurl}}/shipments/SHP-402/status`
- **Body:** `{"status":"InTransit"}`
- **Expected:** `409 Conflict`; shipment status remains Cancelled.
- **Why:** Cancelled is a final state. Per the sandbox README status transition rule, disallowed status transitions return `409 Conflict`.


## Assumptions and Open Questions Log

| ID | Question or Gap | Risk if Unresolved | Proposed Default | Owner | Status | Affected Test Cases |
|---|---|---|---|---|---|---|
| AUTH-01 | The sandbox does not implement a logout endpoint. Server-side token revocation behavior requires confirmation. | A stolen or compromised authentication token may remain valid until expiration, even after the user intends to end their session. | Report to Development as a session management gap. Retain the affected test cases as Blocked until logout and token revocation requirements are confirmed and supported. | Development | Open - Pending Confirmation | TC-016, TC-017 |
| AUTH-02 | How should the API handle shipment IDs with modified letter case or trailing characters? | Inconsistent ID parsing or normalization may allow unauthorized shipment access or information disclosure. | Expect 404 Not Found for the manipulated unauthorized shipment IDs. Confirm the exact response code with Development. No unauthorized shipment details must be disclosed. | Development | Open - Pending Confirmation | TC-007, TC-008 |

## Coverage summary

| Area | Total Cases | Not Blocked | Blocked |
|---|---:|---:|---:|
| Role-based restrictions | 6 | 6 | 0 |
| ID tampering | 6 | 6 | 0 |
| Authentication/token problems | 5 | 3 | 2 |
| Courier assignment restrictions | 5 | 5 | 0 |
| Final-state transitions | 3 | 3 | 0 |
| **Total** | **25** | **23** | **2** |

**Priority summary:** 11 Critical, 14 High, 0 Medium, 0 Low.

**Execution status summary:** 23 cases not blocked by the logout gap and 2 blocked cases (TC-016 and TC-017).

**Known blocker:** The sandbox does not implement a logout endpoint. The affected test cases are retained to maintain visibility of the session management gap.

TC-001 and TC-002 verify direct cross-merchant access restrictions. TC-007 and TC-008 verify distinct shipment ID manipulation techniques, including letter-case modification and trailing-character manipulation. These scenarios provide additional coverage without duplicating identical requests.

### Positive Control Summary

| Control Area | Cases |
|---|---:|
| Merchant administrator access | 2 |
| Merchant staff access | 1 |
| Support read access | 1 |
| Courier assigned shipment access | 1 |
| **Total positive controls** | **5** |

**Overall test design summary:**
- Positive controls: 5
- Negative and security test cases: 25
- Total designed scenarios: 30
- Known blocked negative test cases: 2 (TC-016 and TC-017)

Positive controls must be executed first on Day 5 and are excluded from the negative test case priority distribution.
