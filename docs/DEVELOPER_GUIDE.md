# Developer guide

## How the app is organised

```text
app/lib
├── models/     Plain data classes
├── core/       Booking rules, theme, translations, providers, reminders
├── data/       Repository interfaces and the mock versions
├── features/   Screens: auth, driver, trip, owner, profile
└── widgets/    Shared interface parts
```

- **Rules** for prices, refunds, late fees and booking status are pure functions in `core/rules.dart`. The backend must apply the same rules. Never trust totals sent by the app.
- **Translations** sit side by side: `context.tr('Book', 'बुक करें')`.
- **Sample listings** are generated around any searched point in `data/mock_store.dart`.

## Connecting the backend

Start with the draft [API contract](API_CONTRACT.md).

1. Write API versions of `AuthRepository`, `SpaceRepository` and `BookingRepository` from `data/repositories.dart`.
2. Swap them in at the three providers near the top of `core/providers.dart`.
3. `MockStore` is also used directly for the app clock, the free-day check in `space_screen.dart`, and Preview tools. Replace the first two and remove the third.
4. Enforce one booking per space per day with a database constraint.

## Before a public launch

- OpenStreetMap's public tile server is fine for light preview use, but not for a busy app. Choose a map provider and update both `TileLayer` widgets.
- Replace pretend sign-in and payments, and remove Preview tools.
- Check the name, privacy policy, terms, tax and insurance.

## Checks

```bash
cd app
flutter analyze
flutter test
```

Tests cover the rules, the data layer, and complete driver and owner journeys on six screen setups, including Hindi and large text. The same checks run on GitHub for each push, along with an unsigned iOS build.

## Release an Android version

The signing key is not in this repository. Android only accepts updates signed with the same key, so keep a backup.

1. Put `key.properties` in `app/android` with `storeFile`, `storePassword`, `keyAlias` and `keyPassword`.
2. Raise `version` in `app/pubspec.yaml`, for example `1.0.1+2`.
3. Run `flutter build apk --release`.
4. Check the signature with `apksigner verify --print-certs`. Without the key file the build falls back to a debug key, which must not be released.

## Update the website

```bash
cd website && python3 build.py
cd ../app && flutter build web --release --base-href /KhaaliSpot/app/
```

Page text is in `website/src`. The shared header, footer and page titles are in `build.py`. The calculators in `tools.js` repeat the rules in `app/lib/core/rules.dart`, so change both together.

The `gh-pages` branch holds the published files: the contents of `website` without `src` and `build.py`, plus `app/build/web` as `app`.

To receive contact messages by email instead of public GitHub posts, set `EMAIL` in `website/contact.js`.
