/// Booking and money rules. Pure functions, so they can move to the server.
library;

import 'dart:math' as math;

import '../models/models.dart';

class Rules {
  static const graceMinutes = 10;
  static const lateBlockMinutes = 15;
  static const maxLateFee = 500;
  static const freeCancelHours = 12;
  static const blockedCredit = 50;

  static int daysIn(PassType pass) => switch (pass) {
    PassType.day => 1,
    PassType.week => 5,
    PassType.month => 22,
  };

  /// Rises with every started 15 minutes after the grace period: 50, 75, 100…
  static int lateFee(Duration late) {
    final minutes = (late.inSeconds / 60).ceil();
    if (minutes <= graceMinutes) return 0;
    final blocks = ((minutes - graceMinutes) / lateBlockMinutes).ceil();
    var fee = 0;
    for (var i = 0; i < blocks && fee < maxLateFee; i++) {
      fee += 50 + 25 * i;
    }
    return math.min(fee, maxLateFee);
  }

  /// The owner absorbs rounding, so the three shares always equal [amount].
  static ({int owner, int society, int platform}) split(
    int amount, {
    required bool society,
  }) {
    final platform = (amount * 0.20).round();
    final share = society ? (amount * 0.10).round() : 0;
    return (
      owner: amount - platform - share,
      society: share,
      platform: platform,
    );
  }

  /// Full price for unused days starting 12+ hours away, half for later ones.
  static int cancellationRefund(Booking b, DateTime now) {
    var total = 0;
    for (final day in b.activeDays) {
      if (b.visits.containsKey(day)) continue;
      final start = atMinute(day, b.startMinute);
      if (!start.isAfter(now)) continue;
      final early =
          start.difference(now) >= const Duration(hours: freeCancelHours);
      total += early ? b.pricePerDay : b.pricePerDay ~/ 2;
    }
    return math.min(total, math.max(0, b.paid - b.refund));
  }

  /// Whether the owner is paid for [day]. Refunded days never count, nor do
  /// days that had not started when the driver cancelled.
  static bool ownerPaidFor(Booking b, String day) {
    if (!b.activeDays.contains(day)) return false;
    final cancelled = b.cancelledAt;
    return cancelled == null ||
        b.visits.containsKey(day) ||
        !atMinute(day, b.startMinute).isAfter(cancelled);
  }

  /// Refund for a single day that the driver could not use.
  static int dayRefund(Booking b) =>
      math.min(b.pricePerDay, math.max(0, b.paid - b.refund));

  /// The day in progress or next to come, or null when the pass is finished.
  static String? currentDay(Booking b, DateTime now) {
    if (b.cancelledAt != null) return null;
    for (final day in b.activeDays) {
      final visit = b.visits[day];
      if (visit != null && visit.checkOut == null) return day;
    }
    for (final day in b.activeDays) {
      if (b.visits[day]?.checkOut != null) continue;
      if (atMinute(day, b.endOn(day)).isAfter(now)) return day;
    }
    return null;
  }

  static BookingStatus status(Booking b, DateTime now) {
    if (b.cancelledAt != null) return BookingStatus.cancelled;
    final day = currentDay(b, now);
    if (day != null && b.visits[day] != null) {
      final end = atMinute(day, b.endOn(day));
      return now.isAfter(end)
          ? BookingStatus.overstayed
          : BookingStatus.checkedIn;
    }
    if (b.issues.any((i) => i.open)) return BookingStatus.disputed;
    if (day != null) return BookingStatus.confirmed;
    if (b.visits.isEmpty && b.activeDays.isNotEmpty) {
      return BookingStatus.noShow;
    }
    return BookingStatus.completed;
  }

  static bool canCheckIn(Booking b, DateTime now) {
    final day = currentDay(b, now);
    if (day == null || b.visits[day] != null) return false;
    final start = atMinute(day, b.startMinute);
    final end = atMinute(day, b.endOn(day));
    return !now.isBefore(start.subtract(const Duration(minutes: 15))) &&
        now.isBefore(end);
  }

  /// Whole-day free check. One space takes one booking per day.
  static bool isFree(Space space, String day, Iterable<Booking> bookings) {
    if (space.status != ListingStatus.live) return false;
    if (!space.weekdays.contains(parseDay(day).weekday)) return false;
    if (space.blockedDays.contains(day)) return false;
    return !bookings.any(
      (b) =>
          b.cancelledAt == null &&
          b.activeDays.contains(day) &&
          b.spaceIdOn(day) == space.id,
    );
  }

  /// Next free days from [from]. Empty unless the full pass fits in 60 days.
  static List<String> passDays({
    required Space space,
    required PassType pass,
    required DateTime from,
    required DateTime now,
    required int endMinute,
    required Iterable<Booking> bookings,
  }) {
    final wanted = daysIn(pass);
    final result = <String>[];
    for (var i = 0; i < 60 && result.length < wanted; i++) {
      final date = DateTime(from.year, from.month, from.day + i);
      final key = dayKey(date);
      // Today still counts while at least an hour of the slot is left.
      final usable = atMinute(
        key,
        endMinute,
      ).isAfter(now.add(const Duration(hours: 1)));
      if (usable && isFree(space, key, bookings)) {
        result.add(key);
      } else if (pass == PassType.day) {
        break;
      }
    }
    return result.length == wanted ? result : const [];
  }

  static bool fits(VehicleSize vehicle, VehicleSize max) =>
      vehicle.index <= max.index;

  /// Same four digits for a booking and day on any device.
  static String entryCode(String bookingId, String day) {
    var h = 7;
    for (final c in '$bookingId|$day'.codeUnits) {
      h = (h * 31 + c) % 1000003;
    }
    return (1000 + h % 9000).toString();
  }

  static bool validPhone(String v) => RegExp(r'^[6-9]\d{9}$').hasMatch(v);

  /// Standard state plates (MH02AB1234) and Bharat series (22BH1234AA).
  static bool validPlate(String v) {
    final p = normalPlate(v);
    return RegExp(r'^[A-Z]{2}\d{1,2}[A-Z]{0,3}\d{4}$').hasMatch(p) ||
        RegExp(r'^\d{2}BH\d{4}[A-Z]{1,2}$').hasMatch(p);
  }

  static String normalPlate(String v) =>
      v.toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), '');

  static int walkMinutes(double lat1, double lng1, double lat2, double lng2) {
    const r = 6371000.0;
    double rad(double d) => d * math.pi / 180;
    final dLat = rad(lat2 - lat1), dLng = rad(lng2 - lng1);
    final a =
        math.pow(math.sin(dLat / 2), 2) +
        math.cos(rad(lat1)) *
            math.cos(rad(lat2)) *
            math.pow(math.sin(dLng / 2), 2);
    final metres = 2 * r * math.asin(math.sqrt(a));
    return math.max(1, (metres * 1.3 / 80).round());
  }
}
