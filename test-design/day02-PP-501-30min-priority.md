# PP-501 — 30-Minute Risk-Based Test Priority

## Objective

With only 30 minutes remaining before release, prioritize
five PP-501 test cases that expose the highest business
risks and are more likely to reveal defects that ordinary
smoke testing may miss.

## Prioritization Rule

Risk score = Likelihood × Impact.

Both likelihood and impact are rated using a three-point scale:

- 1 = Low
- 2 = Medium
- 3 = High

Rank cases by descending risk score. For equal scores,
prioritize financial accuracy first, followed by wrongly
accepted orders, then wrongly rejected orders.

The scores represent qualitative QA risk assessments,
not measured defect probabilities.

## Prioritized Test Cases

| # | Case ID | Data | Expected | Risk type | Why risky |
|---|---|---|---|---|---|
| 1 | TC-PP501-BVA-015 | Standard; 11.01 kg; Cebu City | Accept; surcharge PHP 30; total PHP 150 | Money | Likelihood 3 × Impact 3 = 9 (High). Incorrect rounding of started kilograms could cause repeated overcharging or undercharging. |
| 2 | TC-PP501-BVA-012 | Standard; 10.01 kg; Cebu City | Accept; surcharge PHP 15; total PHP 135 | Money / Boundary | Likelihood 3 × Impact 3 = 9 (High). Incorrect surcharge threshold logic could omit or miscalculate the first started-kilogram charge. |
| 3 | TC-PP501-BVA-009 | Express; 20.01 kg; Cebu City | Reject; weight exceeds Express limit | Hard to undo / Boundary | Likelihood 3 × Impact 3 = 9 (High). Incorrect weight-limit comparison or rounding could allow an overweight Express shipment to be booked. |
| 4 | TC-PP501-DT-007 | SameDay; 15 kg; Davao City | Reject; unsupported destination | Customer-visible / Operational | Likelihood 2 × Impact 3 = 6 (Medium). Incorrect city eligibility validation could create delivery promises that cannot be fulfilled. |
| 5 | TC-PP501-BVA-008 | Express; 20.00 kg; Cebu City | Accept; surcharge PHP 150; total PHP 370 | Wrongly rejected order / Boundary | Likelihood 3 × Impact 2 = 6 (Medium). An incorrect comparison operator could reject shipments at the maximum permitted Express weight, resulting in lost bookings. |

## Tests to Skip or Defer

Defer basic Standard smoke testing (TC-PP501-EP-002),
non-boundary overweight Express testing (TC-PP501-EP-005),
and the remaining EP, BVA, and DT cases because the selected
five prioritize subtle financial and service eligibility
defects within the 30-minute time constraint.

The deferred tests are not considered passed. Remaining
coverage gaps must be communicated before release, and
deferred cases must be executed during subsequent testing.