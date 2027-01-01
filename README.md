<p align="center"><img src="brand/icon.svg" width="112" alt="KhaaliSpot logo"></p>

<h1 align="center">KhaaliSpot</h1>

<p align="center">Rent out your parking for the hours it sits empty, or find a bay near work.</p>

<p align="center">
<a href="https://galahad-arpit03.github.io/KhaaliSpot/">Website</a> ·
<a href="https://galahad-arpit03.github.io/KhaaliSpot/app/">Try it in your browser</a> ·
<a href="https://github.com/galahad-arpit03/KhaaliSpot/releases/latest">Download for Android</a>
</p>

| Find | Book | Enter | List |
|---|---|---|---|
| ![Search results](docs/images/search.webp) | ![Space details](docs/images/space.webp) | ![Entry code](docs/images/booking.webp) | ![Owner hours and price](docs/images/owner.webp) |

> **This is a preview.** Listings are samples, payments are pretend and data stays on your device. There is no backend yet, so two phones do not see each other's listings.

## Try it

Sign in with any 10-digit mobile number starting with 6 to 9, and the code **123456**. No SMS is sent.

- **Android:** download `KhaaliSpot.apk` from the [latest release](https://github.com/galahad-arpit03/KhaaliSpot/releases/latest) and allow the install when asked.
- **iPhone, tablet or computer:** use the [browser version](https://galahad-arpit03.github.io/KhaaliSpot/app/). On iPhone, choose Share, then Add to Home Screen.

A full tour, including late fees and failed payments, is in the [user guide](docs/USER_GUIDE.md).

## What works

- **Drivers:** search by place and hours, list and map, day, 5-day and monthly passes, QR and four-digit entry, extending, late fees, backup spaces, refunds and ratings
- **Owners:** listing with photos, hours and price, approval, blocking days, early return and earnings
- **Both:** English and Hindi, large text, offline entry codes and reminders on phones

## Run the code

You need [Flutter](https://docs.flutter.dev/get-started/install) 3.50 or later.

```bash
cd app
flutter pub get
flutter run            # phone or emulator
flutter run -d chrome  # browser
flutter test
```

## Project layout

| Folder | Contents |
|---|---|
| [app](app) | Flutter app for Android, iOS and web |
| [website](website) | Website. Edit the pages in `src`, then run `python3 build.py` |
| [brand](brand) | Logo files |
| [docs](docs) | [Product plan](docs/PRODUCT_PLAN.md), [app phases](docs/MOBILE_APP_PLAN.md), [user guide](docs/USER_GUIDE.md), [developer guide](docs/DEVELOPER_GUIDE.md), [API contract](docs/API_CONTRACT.md) |

## Before real bookings

The backend, real sign-in, payments, guard page, legal review and insurance are still to come. See [Phase 6](docs/MOBILE_APP_PLAN.md#phase-6-backend-database-and-launch).

## Credits

Maps © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright). Fonts: Overpass and Mukta, both under the SIL Open Font License.
