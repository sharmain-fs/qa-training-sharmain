# PP-520 — Batch Pickup Scheduling

## User Story

> Merchants should be able to schedule a courier pickup for a batch of parcels. Just make it work like the single pickup.

### Existing Single-Pickup Rules
- Merchant selects a date and a 2-hour pickup slot.
- Pickup slots run 08:00–18:00 merchant local time, Monday through Saturday.
- A pickup can be cancelled up to 1 hour before the slot.

## 1. Proposed Acceptance Criteria


### AC-01 — Successfully Schedule a Batch Pickup
**Given** the merchant has selected multiple valid parcels eligible for courier pickup  
**When** the merchant selects an available pickup date and 2-hour slot and confirms the booking  
**Then** the system creates one batch pickup booking for all selected parcels  
**And** generates a unique batch pickup reference number  
**And** displays a confirmation page containing:
- Unique batch pickup reference number
- Total parcel count
- Tracking numbers of all included parcels
- Pickup date
- Selected 2-hour pickup slot
- Merchant's local time zone
- Booking status

### AC-02 — Maximum Number of Parcels per Batch
**Given** the merchant is creating a batch pickup  
**When** the merchant selects more than the confirmed maximum number of parcels (default: 50)  
**Then** the system prevents the booking and displays: "A maximum of {max} parcels is allowed per batch pickup."

### AC-03 — Available Pickup Time Slots
**Given** the merchant is selecting a pickup schedule  
**When** the merchant opens the date and time slot selection  
**Then** the system displays only available 2-hour pickup slots from Monday through Saturday: 08:00–10:00, 10:00–12:00, 12:00–14:00, 14:00–16:00, and 16:00–18:00.

**Proposed availability rules (pending Product Owner confirmation):**
- The pickup slot must start at least 60 minutes from the current time.
- The pickup slot must have available courier capacity.
- Past slots, already-started slots, and slots starting in less than 60 minutes are unavailable for booking.
- Availability is evaluated using the merchant's configured local time zone.

**Reference:** Assumptions and Questions Log, rows 11 and 13.

### AC-04 — Prevent Sunday Pickup Bookings
**Given** the merchant is selecting a pickup schedule  
**When** the merchant attempts to select a Sunday pickup date  
**Then** the system prevents the booking  
**And** displays the validation message: "Pickups are not available on Sundays. Please choose Monday to Saturday."

**Note:** Proposed message text to confirm with the Product Owner.

### AC-05 — Merchant Local Time Zone
**Given** the merchant is located in Manila, Philippines, with a configured time zone of UTC+8  
**When** the merchant selects a pickup schedule for Monday, November 16, 2026, at 10:00 AM  
**Then** the system displays the pickup schedule as November 16, 2026, at 10:00 AM (Manila time) and stores the equivalent UTC time (November 16, 2026, at 2:00 AM) in the booking.

### AC-06 — Successfully Cancel a Batch Pickup
**Given** the merchant has a confirmed batch pickup and its slot starts 60 minutes or more from now
**When** the merchant cancels the batch pickup  
**Then** the system cancels the entire batch, updates its status to "Cancelled", and displays confirmation.

### AC-07 — Validate 1-Hour Pickup Cancellation Cutoff
**Given** the merchant has a confirmed batch pickup and its slot starts fewer than 60 minutes from now  
**When** the merchant attempts to cancel the batch pickup  
**Then** the system rejects the cancellation and keeps the batch status unchanged  
**And** displays the error message: "Batch pickups cannot be cancelled less than 60 minutes before the scheduled pickup time."

**Note:** Proposed message text to confirm with the Product Owner.

### AC-08 — Prevent Duplicate Batch Pickup Bookings
**Given** the merchant has selected one or more parcels that are already associated with an active pickup booking  
**When** the merchant submits a batch pickup request containing those parcels  
**Then** the system rejects the entire batch without creating another pickup booking  
**And** displays the affected parcels with the validation message: "One or more selected parcels already have an active pickup booking. Please remove the affected parcels and try again."

**Relationship to AC-09:** This acceptance criterion covers the specific "already associated with an active pickup" invalid parcel condition defined in AC-09.

**Note:** Proposed message text to confirm with the Product Owner.

### AC-09 — Reject Entire Batch When One or More Parcels Are Invalid
**Given** the merchant has a batch containing one or more invalid parcels  
**When** the merchant submits the batch for booking  
**Then** the system rejects the entire batch without booking any parcels  
**And** displays the invalid parcels with their specific rejection reasons.

The following proposed invalid parcel conditions are pending Product Owner confirmation:

| Invalid Condition | Example Test Data | Expected Rejection Reason |
|---|---|---|
| Parcel is not owned by the merchant | Merchant A attempts to include a parcel owned by Merchant B | Parcel does not belong to the merchant |
| Parcel is already Delivered | Merchant A includes a parcel with Delivered status | Delivered parcels are not eligible for pickup |
| Parcel is already Cancelled | Merchant A includes a parcel with Cancelled status | Cancelled parcels are not eligible for pickup |
| Parcel is already associated with an active pickup | Merchant A includes a parcel with an existing active pickup booking | Parcel already has an active pickup booking |
| Parcel has a missing delivery address | Merchant A includes a parcel with a blank delivery address | Delivery address is required |

If any selected parcel meets one or more of these conditions, the entire batch must be rejected. No partial booking is allowed.

### AC-10 — Validate Mixed Courier Services in Batch Booking
**Given** the merchant has a batch containing parcels with different courier services  
**When** the merchant submits the batch for booking  
**Then** the system allows the booking if the batch contains Standard and Express parcels together  
**And** rejects the entire batch if SameDay parcels are combined with Standard or Express parcels  
**And** displays a validation message identifying the SameDay parcels that caused the rejection.

## 2. Assumptions and Questions Log

| # | Question or Assumption | Why It Matters (Risk if Wrong) | Proposed Default | Owner | Status |
|---|---|---|---|---|---|
| 1 | What is the maximum number of parcels allowed in one batch? | Large batches may cause performance issues or exceed courier capacity. | Maximum of 50 parcels per batch. | Product Owner | Pending Confirmation |
| 2 | Can Standard and Express parcels be combined in one batch, while SameDay parcels must be booked separately? | Undefined service-mixing rules may cause incorrect batch acceptance or rejection and scheduling conflicts. | Allow Standard and Express parcels together. Reject batches combining SameDay with Standard or Express, and display a validation message identifying the SameDay parcels. | Product Owner | Pending Confirmation |
| 3 | What conditions make a parcel invalid for batch pickup, and what happens if one or more parcels are invalid? | Undefined validation rules may cause inconsistent test results, unauthorized bookings, duplicate pickups, missing parcels, or partial bookings. | Treat parcels not owned by the merchant, Delivered parcels, Cancelled parcels, parcels already associated with an active pickup, and parcels with missing delivery addresses as invalid. Reject the entire batch and display the invalid parcels with their specific reasons, as defined in AC-09. | Product Owner | Pending Confirmation |
| 4 | Should batch pickups follow the same available days and time slots as single pickups? | Incorrect scheduling may result in unavailable couriers or missed pickups. | Monday–Saturday, 08:00–18:00, in 2-hour slots. | Product Owner | Based on Existing Feature — Verify |
| 5 | Which time zone should be used for pickup scheduling? | Incorrect time zones may cause missed pickups and customer complaints. | Use the merchant's configured local time zone. | Product Owner | Pending Confirmation |
| 6 | Does cancelling a batch pickup cancel all parcels in the batch? | Partial cancellation may cause unexpected pickups or incorrect booking statuses. | Cancellation applies to the entire batch. | Product Owner | Pending Confirmation |
| 7 | Is cancellation allowed exactly 1 hour before the pickup slot starts? | An unclear cutoff may lead to inconsistent cancellation behavior. | Allow cancellation at or before the 1-hour cutoff; reject later requests. | Product Owner | Pending Confirmation |
| 8 | What information should the merchant see after a successful booking? | Missing booking details may cause confusion and increase support requests. | Display batch reference, parcel list, pickup date, time slot, time zone, and booking status. | Product Owner | Pending Confirmation |
| 9 | Can parcels already assigned to an active pickup be included in another batch? | Duplicate bookings may result in unnecessary courier dispatches and operational costs. | Reject the entire batch if any selected parcel already has an active pickup booking. This is a specific invalid parcel condition under AC-09, covered separately by AC-08. | Product Owner | Pending Confirmation |
| 10 | Can a merchant submit a batch pickup with no parcels selected? | Empty bookings may create invalid records and unnecessary processing. | Require at least one valid parcel before booking. | Product Owner | Pending Confirmation |
| 11 | What happens if courier capacity becomes unavailable during booking? | Overbooking may result in failed or missed pickups. | Reject the booking and ask the merchant to select another available slot. | Product Owner | Pending Confirmation |
| 12 | What happens if a network interruption occurs during booking? | The merchant may retry and accidentally create duplicate bookings. | Verify the booking outcome and prevent duplicate creation on retry. | Product Owner / Engineering | Pending Confirmation |
| 13 | Can a merchant book a slot that has already started or starts within N hours? | Allowing past or imminent pickup bookings may result in missed pickups, insufficient courier preparation time, scheduling conflicts, or bookings that cannot be cancelled. | Allow booking only when the pickup slot starts at least 60 minutes from the current time and has available courier capacity. Reject past, already-started, and imminent slots starting in less than 60 minutes. The proposed lead time aligns with the cancellation cutoff. | Product Owner | Pending Confirmation |

## 3. Traceability

| Test Case ID | Test Case Title | Mapped AC | Traceability Status |
|---|---|---|---|
| TC-001 | Verify successful batch pickup booking with multiple valid parcels | AC-01 | Mapped |
| TC-002 | Verify a unique batch pickup reference number is generated | AC-01 | Mapped |
| TC-003 | Verify booking with exactly 50 parcels is successful | AC-02 | Mapped |
| TC-004 | Verify booking with more than 50 parcels is rejected | AC-02 | Mapped |
| TC-005 | Verify mixed Standard and Express parcels can be booked | AC-10 | Mapped |
| TC-006 | Verify available 2-hour pickup slots between 08:00 and 18:00 | AC-03 | Mapped |
| TC-007 | Verify Sunday pickup bookings are rejected and the specified validation message is displayed | AC-04 | Mapped |
| TC-008 | Verify past, already-started, and pickup slots starting in less than 60 minutes cannot be booked | AC-03 | Mapped (pending PO confirmation, assumptions log row 13) |
| TC-009 | Verify pickup slots are displayed in the merchant's local time zone | AC-05 | Mapped |
| TC-010 | Verify the selected pickup time is preserved correctly after booking | AC-05 | Mapped |
| TC-011 | Verify successful cancellation more than 1 hour before pickup | AC-06 | Mapped |
| TC-012 | Verify cancellation updates the entire batch status to Cancelled | AC-06 | Mapped |
| TC-013 | Verify cancellation is allowed exactly 1 hour before pickup | AC-06 | Mapped |
| TC-014 | Verify cancellation is rejected less than 60 minutes before pickup, the batch status remains unchanged, and the specified error message is displayed | AC-07 | Mapped |
| TC-015 | Verify booking confirmation displays batch reference and parcel details | AC-01 | Mapped |
| TC-016 | Verify booking confirmation displays pickup date, slot, time zone, and status | AC-01 | Mapped |
| TC-017 | Verify duplicate booking requests do not create additional pickups and the specified validation message is displayed | AC-08 | Mapped |
| TC-018 | Verify parcels with active pickup bookings cannot be booked again and the affected parcels are identified | AC-08, AC-09 | Mapped |
| TC-019 | Verify the entire batch is rejected without partial booking when it contains one valid parcel and one invalid parcel, using each invalid condition defined in AC-09 | AC-09 | Mapped |
| TC-020 | Verify each invalid parcel is identified with its specific rejection reason when a batch contains multiple invalid parcels | AC-09 | Mapped |
| TC-021 | Verify SameDay and Standard parcels cannot be booked together | AC-10 | Mapped |
| TC-022 | Verify SameDay and Express parcels cannot be booked together | AC-10 | Mapped |
| TC-023 | Verify Standard, Express, and SameDay parcels cannot be booked together | AC-10 | Mapped |
| TC-024 | Verify Manila pickup time is correctly converted to UTC when stored | AC-05 | Mapped |
| TC-025 | Verify batch pickup booking with zero parcels is rejected | None | Gap: test without AC |
| TC-026 | Verify batch pickup is rejected when courier capacity becomes unavailable | None | Gap: test without AC |
| TC-027 | Verify network interruption does not create duplicate batch pickup bookings | None | Gap: test without AC |


## 4. Message to the Product Owner

**Subject:** PP-520 — Proposed Acceptance Criteria for Confirmation

Hi [PO's Name],

I've drafted 10 acceptance criteria for PP-520 Batch Pickup Scheduling based on the existing single-pickup functionality.

The criteria cover batch size, mixed services, invalid parcels, pickup schedules, time zones, cancellation rules, booking confirmation, and duplicate prevention.

Before finalizing, could you please confirm these four decisions?

1. Invalid parcels: Reject the entire batch if any parcel is invalid, displaying the affected parcels and reasons?
2. Mixed services: Allow Standard and Express together, and require SameDay parcels to be booked separately?
3. Cancellation cutoff: Allow cancellation at exactly 60 minutes before pickup, but reject requests made with less than 60 minutes remaining?
4. Slot availability: Require pickup slots to start at least 60 minutes from the current time and have available courier capacity?

Proposed default if no reply: We will proceed with the above assumptions for test design, mark them as pending PO confirmation, and avoid treating them as approved requirements.

Proposed default if no reply: We will proceed with the above assumptions for test design, mark them as pending PO confirmation, and avoid treating them as approved requirements.

Please confirm or suggest changes in the ticket by **November 13, 2026, at 5:00 PM ET**.

Thank you!

Best regards,  
Sharmain  
Software Test Engineer
