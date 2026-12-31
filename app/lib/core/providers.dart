import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/mock_store.dart';
import '../data/repositories.dart';
import '../models/models.dart';
import 'places.dart';

/// Set in main() before the app starts.
final prefsProvider = Provider<SharedPreferences>(
  (_) => throw UnimplementedError('prefsProvider must be overridden'),
);

final storeProvider = Provider<MockStore>(
  (ref) => MockStore(ref.watch(prefsProvider)),
);

// Swap these three for API versions when the backend is ready.
final authRepoProvider = Provider<AuthRepository>(
  (ref) => MockAuthRepository(ref.watch(storeProvider)),
);
final spaceRepoProvider = Provider<SpaceRepository>(
  (ref) => MockSpaceRepository(ref.watch(storeProvider)),
);
final bookingRepoProvider = Provider<BookingRepository>(
  (ref) => MockBookingRepository(
    ref.watch(storeProvider),
    MockSpaceRepository(ref.watch(storeProvider)),
  ),
);

/// Goes up by one whenever saved data changes.
final revisionProvider = NotifierProvider<Revision, int>(Revision.new);

class Revision extends Notifier<int> {
  @override
  int build() {
    final sub = ref.watch(storeProvider).changes.listen((_) => state++);
    ref.onDispose(sub.cancel);
    return 0;
  }
}

final userProvider = Provider<AppUser?>((ref) {
  ref.watch(revisionProvider);
  return ref.watch(authRepoProvider).currentUser;
});

final vehiclesProvider = Provider<List<Vehicle>>((ref) {
  ref.watch(revisionProvider);
  return ref.watch(authRepoProvider).vehicles;
});

final driverBookingsProvider = FutureProvider<List<Booking>>((ref) {
  ref.watch(revisionProvider);
  return ref.watch(bookingRepoProvider).asDriver();
});

final ownerBookingsProvider = FutureProvider<List<Booking>>((ref) {
  ref.watch(revisionProvider);
  return ref.watch(bookingRepoProvider).asOwner();
});

final mySpacesProvider = FutureProvider<List<Space>>((ref) {
  ref.watch(revisionProvider);
  return ref.watch(spaceRepoProvider).mine();
});

final bookingProvider = FutureProvider.family<Booking, String>((ref, id) {
  ref.watch(revisionProvider);
  return ref.watch(bookingRepoProvider).byId(id);
});

final spaceProvider = FutureProvider.family<Space, String>((ref, id) {
  ref.watch(revisionProvider);
  return ref.watch(spaceRepoProvider).byId(id);
});

/// Current time, including the preview clock. Refreshes every five seconds.
final nowProvider = NotifierProvider.autoDispose<Now, DateTime>(Now.new);

class Now extends AutoDisposeNotifier<DateTime> {
  @override
  DateTime build() {
    ref.watch(revisionProvider);
    final store = ref.watch(storeProvider);
    final timer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => state = store.now(),
    );
    ref.onDispose(timer.cancel);
    return store.now();
  }
}

final queryProvider = NotifierProvider<Query, SpaceQuery>(Query.new);

class Query extends Notifier<SpaceQuery> {
  @override
  SpaceQuery build() {
    var day = dateOnly(
      ref.read(storeProvider).now().add(const Duration(days: 1)),
    );
    while (day.weekday > 5) {
      day = DateTime(day.year, day.month, day.day + 1);
    }
    return SpaceQuery(
      place: places.first,
      day: day,
      startMinute: 11 * 60,
      endMinute: 17 * 60,
    );
  }

  void set(SpaceQuery query) => state = query;
}

final resultsProvider = FutureProvider.autoDispose<List<SpaceResult>>((ref) {
  ref.watch(revisionProvider);
  return ref.watch(spaceRepoProvider).search(ref.watch(queryProvider));
});

final localeProvider = NotifierProvider<AppLocale, Locale>(AppLocale.new);

class AppLocale extends Notifier<Locale> {
  static const _key = 'khaalispot.language';

  @override
  Locale build() =>
      Locale(ref.watch(prefsProvider).getString(_key) == 'hi' ? 'hi' : 'en');

  Future<void> set(String code) async {
    state = Locale(code);
    await ref.read(prefsProvider).setString(_key, code);
  }
}

final roleProvider = NotifierProvider<ActiveRole, Role>(ActiveRole.new);

class ActiveRole extends Notifier<Role> {
  static const _key = 'khaalispot.role';

  @override
  Role build() => ref.watch(prefsProvider).getString(_key) == Role.owner.name
      ? Role.owner
      : Role.driver;

  Future<void> set(Role role) async {
    state = role;
    ref.read(tabProvider.notifier).state = 0;
    await ref.read(prefsProvider).setString(_key, role.name);
  }
}

final tabProvider = StateProvider<int>((_) => 0);
