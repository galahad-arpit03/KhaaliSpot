import 'package:flutter_test/flutter_test.dart';
import 'package:khaalispot/core/rules.dart';
import 'package:khaalispot/models/models.dart';

import 'helpers.dart';

void main() {
  group('late fee', () {
    test('is free for ten minutes, then rises every 15', () {
      int fee(int m) => Rules.lateFee(Duration(minutes: m));
      expect([fee(-30), fee(0), fee(10)], [0, 0, 0]);
      expect([fee(11), fee(25)], [50, 50]);
      expect([fee(26), fee(40)], [125, 125]);
      expect(fee(41), 225);
      expect(fee(100000), Rules.maxLateFee);
    });
  });

  group('money split', () {
    test('matches the published example', () {
      final s = Rules.split(150, society: true);
      expect((s.owner, s.society, s.platform), (105, 15, 30));
      expect(Rules.split(150, society: false).owner, 120);
    });
    test('always adds up to the amount', () {
      for (var a = 0; a <= 500; a++) {
        for (final society in [true, false]) {
          final s = Rules.split(a, society: society);
          expect(s.owner + s.society + s.platform, a);
        }
      }
    });
  });

  group('refund', () {
    test('is full 12 hours ahead and half after', () {
      final b = booking();
      expect(Rules.cancellationRefund(b, DateTime(2030, 1, 6, 23)), 300);
      expect(Rules.cancellationRefund(b, DateTime(2030, 1, 6, 23, 1)), 225);
      expect(Rules.cancellationRefund(b, DateTime(2030, 1, 7, 12)), 150);
      expect(Rules.cancellationRefund(b, DateTime(2030, 1, 9)), 0);
    });
    test('never exceeds what was paid', () {
      final b = booking().copyWith(refund: 250);
      expect(Rules.cancellationRefund(b, DateTime(2030)), 50);
    });
  });

  test('owners are not paid for refunded or cancelled days', () {
    final b = booking();
    expect(b.days.every((d) => Rules.ownerPaidFor(b, d)), isTrue);
    final cancelled = b.copyWith(cancelledAt: DateTime(2030, 1, 7, 12));
    expect(Rules.ownerPaidFor(cancelled, '2030-01-07'), isTrue);
    expect(Rules.ownerPaidFor(cancelled, '2030-01-08'), isFalse);
    final refunded = b.copyWith(refundedDays: {'2030-01-07'});
    expect(Rules.ownerPaidFor(refunded, '2030-01-07'), isFalse);
  });

  group('status', () {
    BookingStatus at(Booking b, int day, int h, [int m = 0]) =>
        Rules.status(b, DateTime(2030, 1, day, h, m));
    final parked = booking(
      visits: {'2030-01-07': DayVisit(checkIn: DateTime(2030, 1, 7, 11))},
    );
    test('covers every state', () {
      expect(at(booking(), 7, 9), BookingStatus.confirmed);
      expect(at(parked, 7, 12), BookingStatus.checkedIn);
      expect(at(parked, 7, 17, 1), BookingStatus.overstayed);
      expect(at(parked, 8, 9), BookingStatus.overstayed);
      expect(at(booking(), 9, 9), BookingStatus.noShow);
      final done = booking(
        visits: {
          '2030-01-07': DayVisit(
            checkIn: DateTime(2030, 1, 7, 11),
            checkOut: DateTime(2030, 1, 7, 16),
          ),
        },
      );
      expect(at(done, 7, 18), BookingStatus.confirmed);
      expect(at(done, 9, 9), BookingStatus.completed);
      expect(
        at(booking().copyWith(cancelledAt: monday), 7, 9),
        BookingStatus.cancelled,
      );
      final issue = Issue(type: IssueType.other, note: '', createdAt: monday);
      expect(
        at(booking().copyWith(issues: [issue]), 7, 9),
        BookingStatus.disputed,
      );
    });
    test('check-in opens 15 minutes early and closes at the end', () {
      bool ok(int h, int m) =>
          Rules.canCheckIn(booking(), DateTime(2030, 1, 7, h, m));
      expect([ok(10, 44), ok(10, 45), ok(16, 59)], [false, true, true]);
    });
  });

  group('pass days', () {
    List<String> days(PassType p, {Space? s, DateTime? now}) => Rules.passDays(
      space: s ?? space(),
      pass: p,
      from: now ?? monday,
      now: now ?? monday,
      endMinute: 17 * 60,
      bookings: const [],
    );
    test('skip weekends, blocked days and a finished today', () {
      expect(days(PassType.week).last, '2030-01-11');
      expect(
        days(PassType.week, s: space(blocked: {'2030-01-08'})).last,
        '2030-01-14',
      );
      expect(
        days(PassType.week, now: DateTime(2030, 1, 7, 16, 30)).first,
        '2030-01-08',
      );
      expect(days(PassType.month).length, 22);
    });
    test('a one-day pass never slips to another date', () {
      expect(days(PassType.day, now: DateTime(2030, 1, 12)), isEmpty);
      expect(days(PassType.day, now: DateTime(2030, 1, 7, 17)), isEmpty);
    });
    test('paused spaces are never free', () {
      expect(
        days(PassType.day, s: space(status: ListingStatus.paused)),
        isEmpty,
      );
    });
  });

  test('phone and number plate checks', () {
    expect(Rules.validPhone('9876543210'), isTrue);
    for (final bad in ['1234567890', '98765', '98765432101']) {
      expect(Rules.validPhone(bad), isFalse);
    }
    for (final good in ['MH 02 AB 1234', 'dl3cab1234', '22 BH 1234 AA']) {
      expect(Rules.validPlate(good), isTrue, reason: good);
    }
    for (final bad in ['', 'MH02', 'ABCD1234', '1234']) {
      expect(Rules.validPlate(bad), isFalse, reason: bad);
    }
  });

  test('entry code is four digits and stable', () {
    final code = Rules.entryCode('KS1', '2030-01-07');
    expect(code, matches(r'^\d{4}$'));
    expect(Rules.entryCode('KS1', '2030-01-07'), code);
    expect(Rules.entryCode('KS1', '2030-01-08'), isNot(code));
  });

  test('models survive saving and loading', () {
    final b = booking(
      visits: {
        '2030-01-07': DayVisit(checkIn: monday, lateFee: 50, photos: ['x']),
      },
    ).copyWith(movedDays: {'2030-01-08': 's2'}, extensions: {'2030-01-07': 30});
    expect(Booking.fromJson(b.toJson()).toJson(), b.toJson());
    expect(Space.fromJson(space().toJson()).toJson(), space().toJson());
  });
}
