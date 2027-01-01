# KhaaliSpot: Mobile App Implementation Plan

One Flutter app for Android and iOS. A user can switch between **Driver** and **Owner** in the same account. See the [product plan](PRODUCT_PLAN.md).

**Build order:** all app screens and flows first, using mock data. The backend and database come last, in Phase 6.

| Phase | Focus | Result | Data |
|---|---|---|---|
| 0 | Setup and design | Clickable design and empty app running | None |
| 1 | App shell and login | User can enter the app and choose a role | Mock |
| 2 | Driver flow | User can find and book a space | Mock |
| 3 | Owner flow | User can list and manage a space | Mock |
| 4 | Parking day | Full trip works, including problems | Mock |
| 5 | Device features and testing | Polished demo for real users | Mock |
| 6 | Backend, database and launch | Real bookings and money | Live |

## Progress

Phases 0 to 5 are built as a working preview. A ticked box means the feature is in the app and was exercised by automated tests or a browser or emulator run. Open boxes in Phases 0 to 5 need real people, real phones or a decision. Phase 6 has not started.

Real place search covers a fixed list of metro areas plus current location. Searching any address needs a paid or self-hosted service, so it moves to Phase 6.

## The rule that makes "backend last" work

Screens never create or read mock data directly. They call a repository, and only the repository knows where data comes from.

```text
Screen → Controller → BookingRepository (interface)
                        ├── MockBookingRepository   Phases 1–5
                        └── ApiBookingRepository    Phase 6
```

- Agree the data models and expected API requests in Phase 0, and update them as screens change.
- Mocks must also simulate slow responses, no internet, empty results, failed payments and spaces that were just taken.
- One setting switches the app between mock and live data.

## Phase 0: Setup and design

- [x] Draw the driver and owner journeys, then design the main screens
- [x] Define colours, text styles, buttons, cards and form fields
- [x] Create the Flutter project with mock and live build settings
- [x] Set up navigation, state management, code checks and automated builds
- [x] Define models: `User`, `Vehicle`, `Space`, `Availability`, `Booking`, `Payment`, `Payout`, `Dispute`
- [x] Write the repository interfaces
- [x] Turn them into a written [API contract](API_CONTRACT.md)

**Packages used:** Riverpod (state) and go_router (navigation). Dio (API calls) joins in Phase 6. Models are plain Dart classes.

**Done when:** the app runs on one Android and one iOS device, and five people can follow the clickable design without help.

## Phase 1: App shell and login

- [x] Splash and short introduction
- [x] Phone number and OTP screens, using a test OTP
- [x] Profile and Driver/Owner switch
- [x] Add vehicle: number, type and size
- [x] Identity and vehicle document screens, using sample files only
- [x] Bottom navigation, settings, help and logout
- [x] Shared loading, empty and error screens

**Done when:** a new user can sign up, add a vehicle, switch roles, close the app and return still signed in.

## Phase 2: Driver flow

- [x] Search by destination, dates and hours
- [x] Results as a map and a list, starting with a placeholder map
- [x] Filters: price, walking distance, vehicle size and covered parking
- [x] Space details: photos, rules, hours, price and approximate location
- [x] Weekday and monthly pass selection
- [x] Price breakdown and cancellation policy
- [x] Mock payment: success, failure and pending
- [x] Booking confirmation and My Bookings
- [x] Cancel a booking and see the refund amount

**Done when:** a driver can search, book, "pay" and cancel. The exact bay appears only after booking.

## Phase 3: Owner flow

- [x] Add a space: location, photos, size and access instructions
- [x] Say who controls it: owner, landlord or society
- [x] Upload permission proof, using sample files only
- [x] Weekly availability, such as Monday to Friday, 11 am to 6 pm
- [x] Set a price and preview earnings after fees
- [x] Listing status: draft, in review, live, paused or rejected
- [x] Block dates and manage bookings
- [x] Earnings and payout history, using mock data

**Done when:** an owner can submit a space, mock approval makes it live, and it appears in driver search. An owner cannot block a date that is already booked without cancelling it.

## Phase 4: Parking day

- [x] Active booking screen with time remaining
- [x] Entry QR code and backup OTP
- [x] Entry and exit photos
- [x] Directions to the entrance
- [x] Extend a booking if the space is free
- [x] Reminders 60 and 15 minutes before the end
- [x] Overstay screen with 10-minute grace and late fees
- [x] "Space is blocked" flow: backup space or refund
- [x] Owner's early-return notice
- [x] Report a problem, add photos and track the case
- [x] Ratings after completion

**Done when:** every booking state can be demonstrated: confirmed, checked in, completed, cancelled, no-show, overstayed and disputed.

## Phase 5: Device features and testing

- [x] Real map, place search and current location, with restricted map keys
- [x] Camera, photo compression and permission-denied screens
- [x] Local notifications for reminders
- [x] Saved booking and entry code available offline
- [x] English and Hindi
- [x] Large text, screen-reader labels and good contrast
- [ ] Testing on low-cost Android phones and small screens
- [x] Automated tests for pricing, dates and the main journeys
- [ ] Usability test with 5 drivers and 5 owners
- [ ] Freeze the API contract for Phase 6, after the usability test and its open decisions

**Done when:** at least 4 of 5 people in each group complete their main task without help, and no serious bugs remain.

> The app is still a demo here. Do not collect real money, identity documents or bookings before Phase 6.

## Phase 6: Backend, database and launch

Build these in order. Move one repository at a time from mock to live.

### 6A. Foundation and database
- [ ] NestJS backend with development, staging and production environments
- [ ] PostgreSQL and PostGIS tables, migrations and backups
- [ ] Database rule that prevents overlapping bookings for one space
- [ ] Private file storage, logs and error alerts

### 6B. Accounts
- [ ] Real OTP, sessions, roles and rate limits
- [ ] Identity checks, with encrypted storage and scheduled deletion
- [ ] Account deletion

### 6C. Spaces and bookings
- [ ] Listings, approval, availability and location search
- [ ] Bookings, cancellations, extensions and overstays
- [ ] All prices, fees and refunds calculated on the server

### 6D. Payments
- [ ] UPI and card payment, refunds and owner/society payouts
- [ ] Safe handling of duplicate or delayed payment messages
- [ ] Daily check that bookings, payments and payouts match

### 6E. Operations
- [ ] Guard web page for QR/OTP check-in, with an offline fallback
- [ ] Society web page for approvals, rules and earnings
- [ ] Admin web panel for users, spaces, refunds and disputes
- [ ] Push, SMS and WhatsApp messages

### 6F. Release
- [ ] Replace all mocks and repeat the full app tests
- [ ] Security, load, backup-restore and payment testing
- [ ] Legal terms, privacy policy, tax setup and insurance confirmed
- [ ] Closed test on Android and TestFlight, then the neighbourhood pilot
- [ ] Play Store and App Store release

**Done when:** two people trying to book the same space at once results in only one booking, a real payment can be refunded and paid out, and the pilot runs without manual database fixes.

## Risks of leaving the backend until last

| Risk | How this plan reduces it |
|---|---|
| Screens do not match the real API | Contract drafted in Phase 0 and frozen in Phase 5 |
| Mock data hides real failures | Mocks include delays, errors and booking conflicts |
| Payments or OTP approval cause delays | Apply for provider accounts during Phase 4, integrate in Phase 6 |
| Phase 6 becomes too large | Six smaller steps, each tested before the next |
| No real customers until the end | Run the manual WhatsApp and UPI trial from the product plan alongside Phases 0–3 |

## Not in the first release

Hourly instant booking, dynamic pricing, in-app chat, FASTag, smart barriers and EV charging.
