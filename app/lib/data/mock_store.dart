import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:shared_preferences/shared_preferences.dart';

import '../core/rules.dart';
import '../models/models.dart';
import 'repositories.dart';

/// Everything the preview remembers, saved on this device only.
class MockStore {
  MockStore(this._prefs, {this.latency = const Duration(milliseconds: 350)}) {
    final raw = _prefs.getString(_key);
    if (raw == null) return;
    try {
      _load(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      // Saved by an incompatible version. Start clean instead of crashing.
      _clear();
    }
  }

  static const _key = 'khaalispot.preview.v1';
  final SharedPreferences _prefs;
  final Duration latency;
  final _changes = StreamController<void>.broadcast();

  Stream<void> get changes => _changes.stream;

  AppUser? user;
  List<Vehicle> vehicles = [];
  List<Space> spaces = [];
  List<Booking> bookings = [];

  /// Preview tools.
  Duration clockOffset = Duration.zero;
  bool offline = false;
  Failure? nextPayment;

  DateTime now() => DateTime.now().add(clockOffset);

  void _clear() {
    user = null;
    vehicles = [];
    spaces = [];
    bookings = [];
    clockOffset = Duration.zero;
    offline = false;
    nextPayment = null;
  }

  void _load(Map<String, dynamic> j) {
    user = j['user'] == null
        ? null
        : AppUser.fromJson(j['user'] as Map<String, dynamic>);
    vehicles = (j['vehicles'] as List)
        .map((v) => Vehicle.fromJson(v as Map<String, dynamic>))
        .toList();
    spaces = (j['spaces'] as List)
        .map((v) => Space.fromJson(v as Map<String, dynamic>))
        .toList();
    bookings = (j['bookings'] as List)
        .map((v) => Booking.fromJson(v as Map<String, dynamic>))
        .toList();
    clockOffset = Duration(minutes: j['clock'] as int);
  }

  String _encode() => jsonEncode({
    'user': user?.toJson(),
    'vehicles': vehicles.map((v) => v.toJson()).toList(),
    'spaces': spaces.map((v) => v.toJson()).toList(),
    'bookings': bookings.map((v) => v.toJson()).toList(),
    'clock': clockOffset.inMinutes,
  });

  /// Runs [change] and saves. Puts everything back if saving fails.
  Future<void> commit(void Function() change) async {
    final before = _encode();
    change();
    var saved = false;
    try {
      saved = await _prefs.setString(_key, _encode());
    } catch (_) {
      saved = false;
    }
    if (!saved) {
      _load(jsonDecode(before) as Map<String, dynamic>);
      _changes.add(null);
      throw const AppException(Failure.storageFull);
    }
    _changes.add(null);
  }

  void notify() => _changes.add(null);

  Future<void> reset() async {
    _clear();
    await _prefs.remove(_key);
    _changes.add(null);
  }

  /// Waits like a network call. Throws when "no internet" is switched on.
  Future<void> request({double weight = 1}) async {
    if (latency > Duration.zero) await Future<void>.delayed(latency * weight);
    if (offline) throw const AppException(Failure.offline);
  }
}

class MockAuthRepository implements AuthRepository {
  MockAuthRepository(this.store);
  final MockStore store;
  static const previewCode = '123456';

  @override
  AppUser? get currentUser => store.user;

  @override
  List<Vehicle> get vehicles => List.unmodifiable(store.vehicles);

  @override
  Future<void> requestCode(String phone) => store.request();

  @override
  Future<AppUser> verifyCode(String phone, String code) async {
    await store.request();
    if (code != previewCode) throw const AppException(Failure.wrongCode);
    final user = AppUser(phone: phone);
    await store.commit(() => store.user = user);
    return user;
  }

  @override
  Future<void> updateProfile({String? name, bool? verified}) async {
    await store.request();
    await store.commit(
      () => store.user = store.user!.copyWith(name: name, verified: verified),
    );
  }

  @override
  Future<void> addVehicle(String number, VehicleSize size) async {
    await store.request();
    final plate = Rules.normalPlate(number);
    if (store.vehicles.any((v) => v.number == plate)) {
      throw const AppException(Failure.notAllowed);
    }
    final id = 'v${DateTime.now().microsecondsSinceEpoch}';
    await store.commit(
      () => store.vehicles = [
        ...store.vehicles,
        Vehicle(id: id, number: plate, size: size),
      ],
    );
  }

  @override
  Future<void> removeVehicle(String id) async {
    await store.request();
    await store.commit(
      () => store.vehicles = store.vehicles.where((v) => v.id != id).toList(),
    );
  }

  @override
  Future<void> signOut() => store.reset();
}

/// Builds sample spaces around any point, so every search has results.
/// The same area always gives the same spaces.
class SampleSpaces {
  static const _names = [
    ('Garden Lane house', SpaceType.house, Controller.owner),
    ('Neem Court society', SpaceType.society, Controller.society),
    ('Corner clinic lot', SpaceType.office, Controller.landlord),
    ('Lakeview Residency', SpaceType.society, Controller.society),
    ('Blue Gate bungalow', SpaceType.house, Controller.owner),
    ('Studio 12 office bay', SpaceType.office, Controller.landlord),
    ('Gulmohar Towers', SpaceType.society, Controller.society),
    ('Banyan Row house', SpaceType.house, Controller.owner),
    ('Market Road shop bay', SpaceType.office, Controller.owner),
  ];

  static List<Space> around(double lat, double lng) {
    final cLat = (lat * 100).round(), cLng = (lng * 100).round();
    return [for (var i = 0; i < _names.length; i++) _make(cLat, cLng, i)];
  }

  static Space? byId(String id) {
    final p = id.split(':');
    if (p.length != 4 || p.first != 'sample') return null;
    return _make(int.parse(p[1]), int.parse(p[2]), int.parse(p[3]));
  }

  static Space _make(int cLat, int cLng, int i) {
    final r = math.Random((cLat * 7919 + cLng * 104729 + i * 31).abs());
    final (name, type, controller) = _names[i];
    final angle = i * 2.4 + r.nextDouble();
    final distance = 0.0015 + i * 0.0010 + r.nextDouble() * 0.0008;
    return Space(
      id: 'sample:$cLat:$cLng:$i',
      title: name,
      area: 'Sample listing',
      bay: '${'ABC'[r.nextInt(3)]}-${10 + r.nextInt(80)}',
      access: 'Show the entry code at the gate. Keep left after the ramp.',
      lat: cLat / 100 + math.sin(angle) * distance,
      lng: cLng / 100 + math.cos(angle) * distance,
      type: type,
      controller: controller,
      maxSize: i % 4 == 0
          ? VehicleSize.sedan
          : i % 5 == 3
          ? VehicleSize.hatchback
          : VehicleSize.suv,
      covered: i.isOdd,
      pricePerDay: 90 + r.nextInt(16) * 10,
      weekdays: i == 5 ? {1, 2, 3, 4, 5, 6, 7} : {1, 2, 3, 4, 5},
      startMinute: (8 + r.nextInt(3)) * 60,
      returnMinute: 18 * 60 + r.nextInt(5) * 30,
      rating: 4 + r.nextInt(10) / 10,
      ratingCount: 4 + r.nextInt(40),
    );
  }
}

class MockSpaceRepository implements SpaceRepository {
  MockSpaceRepository(this.store);
  final MockStore store;

  Space _find(String id) =>
      store.spaces.where((s) => s.id == id).firstOrNull ??
      SampleSpaces.byId(id) ??
      (throw const AppException(Failure.notAllowed));

  List<SpaceResult> matches(SpaceQuery q, {String? onlyDay}) {
    final results = <SpaceResult>[];
    for (final s in [
      ...store.spaces,
      ...SampleSpaces.around(q.place.lat, q.place.lng),
    ]) {
      if (s.status != ListingStatus.live) continue;
      if (s.startMinute > q.startMinute || s.endMinute < q.endMinute) continue;
      if (!Rules.fits(q.size, s.maxSize)) continue;
      if (s.pricePerDay > q.maxPrice) continue;
      if (q.coveredOnly && !s.covered) continue;
      final walk = Rules.walkMinutes(q.place.lat, q.place.lng, s.lat, s.lng);
      if (walk > q.maxWalkMinutes) continue;
      final days = onlyDay != null
          ? (Rules.isFree(s, onlyDay, store.bookings) ? [onlyDay] : <String>[])
          : Rules.passDays(
              space: s,
              pass: q.pass,
              from: q.day,
              now: store.now(),
              endMinute: q.endMinute,
              bookings: store.bookings,
            );
      if (days.isEmpty) continue;
      results.add(SpaceResult(s, walk, days));
    }
    results.sort((a, b) => a.walkMinutes.compareTo(b.walkMinutes));
    return results;
  }

  @override
  Future<List<SpaceResult>> search(SpaceQuery query) async {
    await store.request(weight: 1.5);
    return matches(query);
  }

  @override
  Future<Space> byId(String id) async => _find(id);

  @override
  Future<List<Space>> mine() async => List.unmodifiable(store.spaces);

  @override
  Future<Space> submit(Space draft) async {
    await store.request(weight: 2);
    await store.commit(() => store.spaces = [draft, ...store.spaces]);
    return draft;
  }

  void _replace(String id, Space Function(Space) update) =>
      store.spaces = [for (final s in store.spaces) s.id == id ? update(s) : s];

  @override
  Future<void> setStatus(String id, ListingStatus status) async {
    await store.request();
    await store.commit(() => _replace(id, (s) => s.copyWith(status: status)));
  }

  @override
  Future<void> setPrice(String id, int pricePerDay) async {
    await store.request();
    await store.commit(
      () => _replace(id, (s) => s.copyWith(pricePerDay: pricePerDay)),
    );
  }

  @override
  Future<void> setBlocked(
    String id,
    String day, {
    required bool blocked,
    bool cancelBooking = false,
  }) async {
    await store.request();
    final holders = store.bookings
        .where(
          (b) =>
              b.cancelledAt == null &&
              b.activeDays.contains(day) &&
              b.spaceIdOn(day) == id,
        )
        .toList();
    if (blocked && holders.isNotEmpty) {
      if (!cancelBooking) throw const AppException(Failure.dayBooked);
      if (holders.any((b) => b.visits.containsKey(day))) {
        throw const AppException(Failure.notAllowed);
      }
    }
    await store.commit(() {
      if (blocked) {
        for (final h in holders) {
          store.bookings = [
            for (final b in store.bookings)
              b.id == h.id
                  ? b.copyWith(
                      refundedDays: {...b.refundedDays, day},
                      refund: b.refund + Rules.dayRefund(b),
                    )
                  : b,
          ];
        }
      }
      _replace(
        id,
        (s) => s.copyWith(
          blockedDays: blocked
              ? {...s.blockedDays, day}
              : s.blockedDays.where((d) => d != day).toSet(),
        ),
      );
    });
  }
}

class MockBookingRepository implements BookingRepository {
  MockBookingRepository(this.store, this.spaces);
  final MockStore store;
  final MockSpaceRepository spaces;

  Booking _find(String id) =>
      store.bookings.where((b) => b.id == id).firstOrNull ??
      (throw const AppException(Failure.notAllowed));

  void _replace(Booking next) => store.bookings = [
    for (final b in store.bookings) b.id == next.id ? next : b,
  ];

  /// Reads work without internet, so entry codes are always available.
  @override
  Future<List<Booking>> asDriver() async =>
      store.bookings.where((b) => b.mineAsDriver).toList();

  @override
  Future<List<Booking>> asOwner() async {
    final mine = store.spaces.map((s) => s.id).toSet();
    return store.bookings.where((b) => mine.contains(b.spaceId)).toList();
  }

  @override
  Future<Booking> byId(String id) async => _find(id);

  @override
  Future<Booking> create({
    required Space space,
    required Vehicle vehicle,
    required PassType pass,
    required List<String> days,
    required int startMinute,
    required int endMinute,
    required PaymentMethod method,
  }) async {
    await store.request(weight: 3);
    final fresh = await spaces.byId(space.id);
    if (fresh.mine || days.isEmpty || endMinute > fresh.endMinute) {
      throw const AppException(Failure.notAllowed);
    }
    if (!days.every((d) => Rules.isFree(fresh, d, store.bookings))) {
      throw const AppException(Failure.spaceTaken);
    }
    final outcome = store.nextPayment;
    if (outcome != null) {
      store.nextPayment = null;
      store.notify();
      throw AppException(outcome);
    }
    final credit = math.min(
      store.user!.credit,
      fresh.pricePerDay * days.length,
    );
    final booking = Booking(
      id: 'KS${DateTime.now().millisecondsSinceEpoch.toRadixString(36).toUpperCase()}',
      spaceId: fresh.id,
      driverName: store.user!.name,
      vehicleNumber: vehicle.number,
      vehicleSize: vehicle.size,
      pass: pass,
      days: days,
      startMinute: startMinute,
      endMinute: endMinute,
      pricePerDay: fresh.pricePerDay,
      creditUsed: credit,
      method: method,
      createdAt: store.now(),
    );
    await store.commit(() {
      store.bookings = [booking, ...store.bookings];
      store.user = store.user!.copyWith(credit: store.user!.credit - credit);
    });
    return booking;
  }

  @override
  Future<int> cancel(String id) async {
    await store.request();
    final b = _find(id);
    final status = Rules.status(b, store.now());
    if (status != BookingStatus.confirmed && status != BookingStatus.disputed) {
      throw const AppException(Failure.notAllowed);
    }
    final refund = Rules.cancellationRefund(b, store.now());
    await store.commit(
      () => _replace(
        b.copyWith(cancelledAt: store.now(), refund: b.refund + refund),
      ),
    );
    return refund;
  }

  @override
  Future<void> checkIn(String id, List<String> photos) async {
    await store.request();
    final b = _find(id);
    if (!Rules.canCheckIn(b, store.now())) {
      throw const AppException(Failure.notAllowed);
    }
    final day = Rules.currentDay(b, store.now())!;
    await store.commit(
      () => _replace(
        b.copyWith(
          visits: {
            ...b.visits,
            day: DayVisit(checkIn: store.now(), photos: photos),
          },
        ),
      ),
    );
  }

  @override
  Future<int> checkOut(String id, List<String> photos) async {
    await store.request();
    final b = _find(id);
    final now = store.now();
    final day = Rules.currentDay(b, now);
    final visit = b.visits[day];
    if (day == null || visit == null) {
      throw const AppException(Failure.notAllowed);
    }
    final fee = Rules.lateFee(now.difference(atMinute(day, b.endOn(day))));
    await store.commit(
      () => _replace(
        b.copyWith(
          visits: {
            ...b.visits,
            day: DayVisit(
              checkIn: visit.checkIn,
              checkOut: now,
              lateFee: fee,
              photos: [...visit.photos, ...photos],
            ),
          },
        ),
      ),
    );
    return fee;
  }

  @override
  Future<void> extend(String id, int minutes) async {
    await store.request();
    final b = _find(id);
    final day = Rules.currentDay(b, store.now());
    if (day == null ||
        Rules.status(b, store.now()) != BookingStatus.checkedIn) {
      throw const AppException(Failure.notAllowed);
    }
    final space = await spaces.byId(b.spaceIdOn(day));
    final end = b.endOn(day) + minutes;
    if (end > space.endMinute || b.earlyReturns.containsKey(day)) {
      throw const AppException(Failure.spaceTaken);
    }
    await store.commit(
      () => _replace(
        b.copyWith(
          extensions: {
            ...b.extensions,
            day: (b.extensions[day] ?? 0) + minutes,
          },
        ),
      ),
    );
  }

  @override
  Future<List<SpaceResult>> backups(String id, String day) async {
    await store.request();
    final b = _find(id);
    final from = await spaces.byId(b.spaceIdOn(day));
    return spaces
        .matches(
          SpaceQuery(
            place: Place('', '', from.lat, from.lng),
            day: parseDay(day),
            startMinute: b.startMinute,
            endMinute: b.endMinute,
            size: b.vehicleSize,
            maxPrice: 100000,
            maxWalkMinutes: 25,
          ),
          onlyDay: day,
        )
        .where((r) => r.space.id != from.id && !r.space.mine)
        .take(3)
        .toList();
  }

  void _requireOpenDay(Booking b, String day) {
    if (b.cancelledAt != null ||
        !b.activeDays.contains(day) ||
        b.visits.containsKey(day)) {
      throw const AppException(Failure.notAllowed);
    }
  }

  @override
  Future<void> moveDay(String id, String day, String spaceId) async {
    await store.request();
    final b = _find(id);
    _requireOpenDay(b, day);
    final space = await spaces.byId(spaceId);
    if (!Rules.isFree(space, day, store.bookings)) {
      throw const AppException(Failure.spaceTaken);
    }
    await store.commit(
      () => _replace(
        b.copyWith(
          movedDays: {...b.movedDays, day: spaceId},
          earlyReturns: {...b.earlyReturns}..remove(day),
        ),
      ),
    );
  }

  @override
  Future<int> refundDay(String id, String day, {required bool credit}) async {
    await store.request();
    final b = _find(id);
    _requireOpenDay(b, day);
    final refund = Rules.dayRefund(b);
    await store.commit(() {
      _replace(
        b.copyWith(
          refundedDays: {...b.refundedDays, day},
          refund: b.refund + refund,
          earlyReturns: {...b.earlyReturns}..remove(day),
        ),
      );
      if (credit) {
        store.user = store.user!.copyWith(
          credit: store.user!.credit + Rules.blockedCredit,
        );
      }
    });
    return refund;
  }

  @override
  Future<void> report(String id, Issue issue) async {
    await store.request();
    final b = _find(id);
    await store.commit(
      () => _replace(b.copyWith(issues: [...b.issues, issue])),
    );
  }

  @override
  Future<void> resolveIssues(String id) async {
    await store.request();
    final b = _find(id);
    await store.commit(
      () => _replace(
        b.copyWith(issues: b.issues.map((i) => i.resolved()).toList()),
      ),
    );
  }

  @override
  Future<void> rate(String id, int stars) async {
    await store.request();
    await store.commit(() => _replace(_find(id).copyWith(rating: stars)));
  }

  @override
  Future<void> returnEarly(String id, String day, int minute) async {
    await store.request();
    final b = _find(id);
    if (!b.activeDays.contains(day) || b.visits[day]?.checkOut != null) {
      throw const AppException(Failure.notAllowed);
    }
    await store.commit(
      () =>
          _replace(b.copyWith(earlyReturns: {...b.earlyReturns, day: minute})),
    );
  }

  /// Preview tool: another driver books the user's space.
  Future<void> addSampleBooking(String spaceId) async {
    final space = await spaces.byId(spaceId);
    final days = Rules.passDays(
      space: space,
      pass: PassType.week,
      from: store.now(),
      now: store.now(),
      endMinute: space.endMinute,
      bookings: store.bookings,
    );
    if (days.isEmpty) throw const AppException(Failure.spaceTaken);
    await store.commit(
      () => store.bookings = [
        Booking(
          id: 'KS${DateTime.now().millisecondsSinceEpoch.toRadixString(36).toUpperCase()}',
          spaceId: space.id,
          driverName: 'Sample driver',
          vehicleNumber: 'MH00XX0000',
          vehicleSize: space.maxSize,
          pass: PassType.week,
          days: days,
          startMinute: space.startMinute,
          endMinute: space.endMinute,
          pricePerDay: space.pricePerDay,
          creditUsed: 0,
          method: PaymentMethod.upi,
          createdAt: store.now(),
          mineAsDriver: false,
        ),
        ...store.bookings,
      ],
    );
  }
}
