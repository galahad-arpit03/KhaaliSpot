# KhaaliSpot: API contract

What the app needs from the Phase 6 backend. Requests, responses and field limits are in [openapi.yaml](openapi.yaml). This page covers the rules a schema cannot show.

> **Status: draft 1.** Nothing here is running yet. Freeze it after the usability tests and the [open decisions](#open-decisions).

## Conventions

- **Money** is whole rupees. The server calculates every price, fee and refund.
- **Days and hours** are India time: `2027-01-11`, and minutes after midnight (`660` is 11:00 am).
- **Timestamps** are UTC, such as `2027-01-11T05:30:00Z`. The app must convert them to India time, even if the phone is set to another time zone.
- **Time checks** use the server clock, never the phone's.
- **Retries:** requests with an `Idempotency-Key` return the first result when repeated with the same key. Repeating a check-in, check-out, cancel, move or day refund must not charge, refund or credit twice.
- **New values:** the app reads an unknown option, such as a new issue type, as the first one in its list. Adding an option is therefore a breaking change until the app handles unknown values.

## App methods and endpoints

| App method | Endpoint |
|---|---|
| `requestCode`, `verifyCode`, `signOut` | `POST /auth/code`, `/auth/verify`, `/auth/sign-out` |
| `currentUser`, `vehicles` | `GET /me`, saved on the phone |
| `updateProfile(name)` | `PATCH /me` |
| `addVehicle`, `removeVehicle` | `POST /me/vehicles`, `DELETE /me/vehicles/{id}` |
| `search`, `SpaceRepository.byId`, `mine` | `GET /spaces/search`, `/spaces/{id}`, `/me/spaces` |
| `submit` | `POST /files`, then `POST /spaces` |
| `setStatus`, `setPrice` | `PATCH /spaces/{id}` |
| `setBlocked` | `PUT` or `DELETE /spaces/{id}/blocked-days/{day}` |
| `asDriver`, `asOwner`, `BookingRepository.byId` | `GET /bookings?role=…`, `/bookings/{id}` |
| `create` | `POST /bookings`, then `GET /payments/{id}` |
| `cancel`, `rate`, `report` | `/bookings/{id}/cancel`, `/rating`, `/issues` |
| `checkIn`, `checkOut`, `extend` | `/bookings/{id}/days/{day}/check-in`, `/check-out`, `/extensions` |
| `backups`, `moveDay`, `refundDay` | `/bookings/{id}/days/{day}/backups`, `/move`, `/refund` |
| `returnEarly` | `PUT /bookings/{id}/days/{day}/early-return` |
| `daysFor` in `space_screen.dart` | `GET /spaces/{id}/quote` |

`resolveIssues` and `updateProfile(verified)` are preview-only. Staff will do both.

## Errors

Every failure returns a `code`. The app shows its own English or Hindi text.

| HTTP | `code` | App `Failure` |
|---|---|---|
| 400 | `invalidRequest` | `notAllowed` |
| 400 | `wrongCode` | `wrongCode` |
| 401 | `signedOut` | New: refresh once, then show sign-in |
| 403 | `notAllowed` | `notAllowed` |
| 404 | `notFound` | `notAllowed` |
| 409 | `spaceTaken` | `spaceTaken` |
| 409 | `dayBooked` | `dayBooked` |
| 429 | `tooManyRequests` | New: ask the user to wait |
| 500 | `serverError` | New: ask the user to try again |
| No reply | | `offline` |

Payment results come from the payment's `status`, not an error: `failed` and `expired` become `paymentFailed`, and `pending` becomes `paymentPending`.

## Booking and payment

1. The app shows the days and total from `/quote`.
2. `POST /bookings` checks everything again and holds the days for 10 minutes. It returns `spaceTaken` if a day has gone, or `invalidRequest` if the total differs from `expectedTotal`.
3. The app opens the payment provider, then checks `GET /payments/{id}`. Only the provider's signed message to the server can mark it paid.
4. When it is paid, the booking appears in both lists. If credit covers the full amount, step 2 already returns `paid`.
5. If the payment fails or the hold expires, the days and any credit are released.
6. If money arrives after the hold expires, the server books the days if they are still free. Otherwise it refunds in full.

**No double booking:** a database constraint allows one active booking per space per day. Holds and moved days count.

## Rules the server must apply

The app's versions are in [rules.dart](../app/lib/core/rules.dart), with examples in [rules_test.dart](../app/test/rules_test.dart).

| Rule | Value |
|---|---|
| Pass length | 1, 5 or 22 free days, all within 60 days of the first |
| Booking today | At least one hour of the slot must remain |
| Latest exit | 30 minutes before the owner returns |
| Check-in | From 15 minutes before the start until the end |
| Extension | 30 free minutes, only while parked and on time, never past the latest exit or after an early-return notice |
| Late fee | Free for 10 minutes, then ₹50, ₹75, ₹100… for each started 15 minutes, up to ₹500 a day |
| Driver cancels | Full price for days 12 or more hours away, half for later ones, nothing once started |
| Owner blocks a booked day | Full refund for that day. Refused if the driver has checked in |
| Space blocked on arrival | Move at no extra cost, or a full day refund plus ₹50 credit |
| Owner returns early | Move, or a full day refund without credit |
| Revenue share | 20% KhaaliSpot, 10% society if it controls the space, the rest to the owner |

Total refunds never exceed what the driver paid.

## Who can see what

| Information | Before booking | Driver with a paid, unfinished booking | Owner |
|---|---|---|---|
| Exact location, bay and entry instructions | Hidden | Shown | Shown |
| Entry codes | | Shown | Hidden |
| Driver name and vehicle number | | Own | Shown |
| Blocked days | Hidden | Hidden | Shown |

Before booking, the map point is rounded to about 100 metres. Backup spaces follow the same rules. For a moved day, the backup space's owner sees the booking and the first owner does not.

## Where the preview is too trusting

The mock data layer skips these checks. Do not copy it line by line.

- **Approval and identity:** the app can approve its own listing and mark itself verified. Only staff may do this.
- **Entry codes** are worked out from the booking ID, so they can be guessed. Create them randomly on the server.
- **Booking** must also check the vehicle size, the start time, the number of days and that the vehicle belongs to the user.
- **Moving a day** must accept only spaces that `/backups` could return.
- **Moved bookings** still appear under the first owner.
- **Day refunds** need an early-return notice or a blocked-space report, or any driver could claim a refund and credit.
- **Early return** must fall between the booking's start and end for that day.
- **Ratings** must be from 1 to 5, and only for completed bookings.

## App changes needed in Phase 6

- Read `entryCodes` instead of `Rules.entryCode`.
- Show photos from links. The preview stores them inside the data.
- Send files before the form, and attach real permission proof.
- Use the quote for the space and checkout screens.
- Save bookings on the phone, so entry codes still open without internet.

## Open decisions

1. **Late fees:** how are they collected after the driver has left? The preview only shows them.
2. **Late cancellation:** who keeps the half that is not refunded? The preview pays the owner nothing.
3. **Credit:** does it come back when a booking is cancelled? In the preview it is lost.
4. **Driver no-show:** the preview pays the owner in full. Keep this?
5. **Owner cancels:** the product plan promises a backup space if available, but the app only refunds.
6. **Payment provider:** this decides the `checkout` fields and how payouts work.

Payout history, guard, society and staff screens are not in this draft. They need their own designs in steps 6D and 6E.
