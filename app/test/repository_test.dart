import 'package:flutter_test/flutter_test.dart';
import 'package:khaalispot/core/rules.dart';
import 'package:khaalispot/data/mock_store.dart';
import 'package:khaalispot/data/repositories.dart';
import 'package:khaalispot/models/models.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers.dart';

Matcher fails(Failure f) =>
    throwsA(isA<AppException>().having((e) => e.failure, 'failure', f));

void main() {
  late MockStore store;
  late MockSpaceRepository spaces;
  late MockBookingRepository bookings;
  const car = Vehicle(
    id: 'v',
    number: 'MH02AB1234',
    size: VehicleSize.hatchback,
  );
  const query = SpaceQueryArgs();

  setUp(() async {
    store = await makeStore();
    spaces = MockSpaceRepository(store);
    bookings = MockBookingRepository(store, spaces);
  });

  Future<Booking> book({PassType pass = PassType.day}) async {
    final r = (await spaces.search(query.build(pass))).first;
    return bookings.create(
      space: r.space,
      vehicle: car,
      pass: pass,
      days: r.days,
      startMinute: 660,
      endMinute: 960,
      method: PaymentMethod.upi,
    );
  }

  test('search finds spaces that match every filter', () async {
    final all = await spaces.search(query.build(PassType.month));
    expect(all, isNotEmpty);
    for (final r in all) {
      expect(r.days, hasLength(22));
      expect(r.space.startMinute, lessThanOrEqualTo(660));
      expect(r.space.endMinute, greaterThanOrEqualTo(960));
    }
    final covered = await spaces.search(
      query.build(PassType.day).copyWith(coveredOnly: true, maxPrice: 200),
    );
    expect(
      covered.every((r) => r.space.covered && r.space.pricePerDay <= 200),
      isTrue,
    );
  });

  test('the same space and day cannot be booked twice', () async {
    final b = await book();
    final s = await spaces.byId(b.spaceId);
    final again = bookings.create(
      space: s,
      vehicle: car,
      pass: PassType.day,
      days: b.days,
      startMinute: 660,
      endMinute: 960,
      method: PaymentMethod.upi,
    );
    await expectLater(again, fails(Failure.spaceTaken));
    final results = await spaces.search(query.build(PassType.day));
    expect(results.any((r) => r.space.id == b.spaceId), isFalse);
  });

  test('two simultaneous bookings result in only one', () async {
    final r = (await spaces.search(query.build(PassType.day))).first;
    Future<bool> attempt() async {
      try {
        await bookings.create(
          space: r.space,
          vehicle: car,
          pass: PassType.day,
          days: r.days,
          startMinute: 660,
          endMinute: 960,
          method: PaymentMethod.upi,
        );
        return true;
      } on AppException {
        return false;
      }
    }

    final outcomes = await Future.wait([attempt(), attempt()]);
    expect(outcomes.where((ok) => ok), hasLength(1));
    expect(store.bookings, hasLength(1));
  });

  test('a failed payment books nothing and the retry works', () async {
    store.nextPayment = Failure.paymentFailed;
    await expectLater(book(), fails(Failure.paymentFailed));
    expect(store.bookings, isEmpty);
    await book();
    expect(store.bookings, hasLength(1));
  });

  test('check in, extend, leave late, pay the fee', () async {
    final b = await book();
    final day = b.days.first;
    await expectLater(bookings.checkIn(b.id, []), fails(Failure.notAllowed));
    goTo(store, atMinute(day, 661));
    await bookings.checkIn(b.id, []);
    await bookings.extend(b.id, 30);
    goTo(store, atMinute(day, 990 + 20));
    expect(await bookings.checkOut(b.id, []), 50);
    expect(
      Rules.status(store.bookings.first, store.now()),
      BookingStatus.completed,
    );
  });

  test('cannot extend past the owner’s buffer', () async {
    final b = await book();
    goTo(store, atMinute(b.days.first, 661));
    await bookings.checkIn(b.id, []);
    await expectLater(bookings.extend(b.id, 600), fails(Failure.spaceTaken));
  });

  test('a cancelled booking frees the space', () async {
    final b = await book();
    expect(await bookings.cancel(b.id), greaterThan(0));
    final results = await spaces.search(query.build(PassType.day));
    expect(results.any((r) => r.space.id == b.spaceId), isTrue);
    await expectLater(bookings.cancel(b.id), fails(Failure.notAllowed));
  });

  test('blocked space: move the day, or refund with credit', () async {
    final b = await book(pass: PassType.week);
    final options = await bookings.backups(b.id, b.days[0]);
    expect(options, isNotEmpty);
    await bookings.moveDay(b.id, b.days[0], options.first.space.id);
    expect(store.bookings.first.spaceIdOn(b.days[0]), options.first.space.id);
    final refund = await bookings.refundDay(b.id, b.days[1], credit: true);
    expect(refund, b.pricePerDay);
    expect(store.user!.credit, Rules.blockedCredit);
    await expectLater(
      bookings.refundDay(b.id, b.days[1], credit: true),
      fails(Failure.notAllowed),
    );
  });

  test('credit lowers the next payment', () async {
    store.user = store.user!.copyWith(credit: 50);
    final b = await book();
    expect(b.paid, b.pricePerDay - 50);
    expect(store.user!.credit, 0);
  });

  test('owner: review, approval, booked-day block', () async {
    await spaces.submit(space(mine: true, status: ListingStatus.inReview));
    Future<bool> visible() async =>
        (await spaces.search(query.near(19.1, 72.8)))
            .any((r) => r.space.id == 's1');
    expect(await visible(), isFalse);
    await spaces.setStatus('s1', ListingStatus.live);
    expect(await visible(), isTrue);

    await bookings.addSampleBooking('s1');
    final day = store.bookings.first.days.first;
    await expectLater(
      spaces.setBlocked('s1', day, blocked: true),
      fails(Failure.dayBooked),
    );
    await spaces.setBlocked('s1', day, blocked: true, cancelBooking: true);
    expect(store.bookings.first.refundedDays, contains(day));
    expect(store.bookings.first.refund, 150);
    expect(store.spaces.first.blockedDays, contains(day));
  });

  test('owners cannot book their own space', () async {
    store.spaces = [space(mine: true)];
    final own = bookings.create(
      space: store.spaces.first,
      vehicle: car,
      pass: PassType.day,
      days: const ['2030-01-08'],
      startMinute: 660,
      endMinute: 960,
      method: PaymentMethod.upi,
    );
    await expectLater(own, fails(Failure.notAllowed));
  });

  test('offline blocks changes but saved bookings still open', () async {
    final b = await book();
    store.offline = true;
    await expectLater(bookings.cancel(b.id), fails(Failure.offline));
    expect(await bookings.asDriver(), hasLength(1));
  });

  test('everything is still there after a restart', () async {
    final b = await book();
    final prefs = await SharedPreferences.getInstance();
    final again = MockStore(prefs, latency: Duration.zero);
    expect(again.user!.name, 'Test');
    expect(again.bookings.single.toJson(), b.toJson());
  });

  test('damaged saved data starts clean instead of crashing', () async {
    SharedPreferences.setMockInitialValues({'khaalispot.preview.v1': '{"a":'});
    final broken = MockStore(await SharedPreferences.getInstance());
    expect(broken.user, isNull);
  });
}

class SpaceQueryArgs {
  const SpaceQueryArgs();

  SpaceQuery build(PassType pass) => SpaceQuery(
    place: const Place('Andheri East', 'Mumbai', 19.1136, 72.8697),
    day: DateTime(2030, 1, 8),
    startMinute: 660,
    endMinute: 960,
    pass: pass,
    maxWalkMinutes: 30,
  );

  SpaceQuery near(double lat, double lng) =>
      build(PassType.day).copyWith(place: Place('', '', lat, lng));
}
