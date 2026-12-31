import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:khaalispot/app.dart';
import 'package:khaalispot/core/providers.dart';
import 'package:khaalispot/data/mock_store.dart';
import 'package:khaalispot/models/models.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() async {
    WidgetController.hitTestWarningShouldBeFatal = true;
    await initializeDateFormatting('en');
    await initializeDateFormatting('hi');
  });

  late MockStore store;

  Future<void> start(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    double text = 1,
    String language = 'en',
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = text;
    addTearDown(() {
      tester.view.reset();
      tester.platformDispatcher.clearAllTestValues();
    });
    SharedPreferences.setMockInitialValues({'khaalispot.language': language});
    final prefs = await SharedPreferences.getInstance();
    store = MockStore(prefs, latency: Duration.zero);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          prefsProvider.overrideWithValue(prefs),
          storeProvider.overrideWithValue(store),
        ],
        child: const KhaaliSpotApp(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder key(String k) => find.byKey(ValueKey(k));

  Future<void> tap(WidgetTester tester, Finder f) async {
    if (f.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        f,
        200,
        scrollable: find.byType(Scrollable).first,
      );
    }
    await tester.ensureVisible(f.first);
    await tester.pumpAndSettle();
    await tester.tap(f.first);
    await tester.pumpAndSettle();
  }

  Future<void> signIn(WidgetTester tester, {bool owner = false}) async {
    await tap(tester, find.byType(FilledButton));
    await tester.enterText(key('phone'), '9876543210');
    await tap(tester, key('send'));
    await tester.enterText(key('code'), '123456');
    await tester.pump();
    await tap(tester, key('verify'));
    await tester.enterText(key('name'), 'Asha');
    await tester.pump();
    if (owner) await tap(tester, find.byIcon(Icons.local_parking));
    await tap(tester, find.byType(FilledButton));
  }

  Future<void> driverJourney(WidgetTester tester) async {
    await signIn(tester);
    await store.commit(
      () => store.vehicles = const [
        Vehicle(id: 'v', number: 'MH02AB1234', size: VehicleSize.hatchback),
      ],
    );
    await tester.pumpAndSettle();
    await tap(tester, find.textContaining('★'));
    await tap(tester, key('book'));
    await tap(tester, key('pay'));
    expect(store.bookings, hasLength(1));
    final b = store.bookings.single;
    await store.commit(
      () => store.clockOffset = atMinute(
        b.days.first,
        b.startMinute + 5,
      ).difference(DateTime.now()),
    );
    await tester.pumpAndSettle();
    await tap(tester, key('checkin'));
    await tap(tester, key('gate'));
    expect(store.bookings.single.visits, hasLength(1));
    await tap(tester, key('checkout'));
    await tap(tester, key('gate'));
    expect(store.bookings.single.visits.values.first.checkOut, isNotNull);
  }

  Future<void> ownerJourney(WidgetTester tester) async {
    await signIn(tester, owner: true);
    await tap(tester, key('add-space'));
    await tester.enterText(key('space-title'), 'Garden house');
    await tester.enterText(key('space-bay'), 'B-12');
    await tap(tester, find.byIcon(Icons.expand_more));
    await tap(tester, find.text('Bandra Kurla Complex'));
    await tap(tester, key('next0'));
    await tap(tester, key('next1'));
    await tap(tester, key('agree'));
    await tap(tester, key('next2'));
    expect(store.spaces.single.status, ListingStatus.inReview);
    await tap(tester, key('approve'));
    expect(store.spaces.single.status, ListingStatus.live);
    await tap(tester, key('sample-booking'));
    expect(find.text('MH00XX0000'), findsOneWidget);
    await tap(tester, find.byIcon(Icons.account_balance_wallet_outlined));
    await tap(tester, find.byIcon(Icons.person_outline));
  }

  // Any overflow or layout error fails these tests.
  const setups = [
    ('phone', Size(390, 844), 1.0, 'en'),
    ('small phone, large text', Size(320, 568), 1.5, 'en'),
    ('small phone, Hindi, large text', Size(320, 568), 1.5, 'hi'),
    ('tablet', Size(820, 1180), 1.0, 'en'),
    ('desktop', Size(1440, 900), 1.0, 'en'),
    ('phone sideways', Size(740, 360), 1.0, 'hi'),
  ];
  for (final (name, size, text, language) in setups) {
    testWidgets('driver books, parks and leaves: $name', (tester) async {
      await start(tester, size: size, text: text, language: language);
      await driverJourney(tester);
    });
    testWidgets('owner lists a space: $name', (tester) async {
      await start(tester, size: size, text: text, language: language);
      await ownerJourney(tester);
    });
  }

  testWidgets('wrong code and bad phone number are explained', (tester) async {
    await start(tester);
    await tap(tester, find.byType(FilledButton));
    await tester.enterText(key('phone'), '12345');
    await tap(tester, key('send'));
    expect(find.textContaining('10-digit'), findsOneWidget);
    await tester.enterText(key('phone'), '9876543210');
    await tap(tester, key('send'));
    await tester.enterText(key('code'), '000000');
    await tester.pump();
    await tap(tester, key('verify'));
    expect(find.textContaining('not right'), findsOneWidget);
    expect(store.user, isNull);
  });

  testWidgets('no internet shows a retry', (tester) async {
    await start(tester);
    await signIn(tester);
    store
      ..offline = true
      ..notify();
    await tester.pumpAndSettle();
    expect(find.text('Try again'), findsOneWidget);
    store.offline = false;
    await tap(tester, find.text('Try again'));
    expect(find.textContaining('free spaces'), findsOneWidget);
  });
}
