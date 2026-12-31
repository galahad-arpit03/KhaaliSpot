/// The only door between screens and data.
/// The preview uses the mock versions; the live API will implement the same
/// interfaces.
library;

import '../models/models.dart';

enum Failure {
  offline,
  wrongCode,
  spaceTaken,
  paymentFailed,
  paymentPending,
  dayBooked,
  notAllowed,
  storageFull,
}

class AppException implements Exception {
  const AppException(this.failure);
  final Failure failure;

  @override
  String toString() => 'AppException(${failure.name})';
}

abstract interface class AuthRepository {
  AppUser? get currentUser;
  List<Vehicle> get vehicles;
  Future<void> requestCode(String phone);
  Future<AppUser> verifyCode(String phone, String code);
  Future<void> updateProfile({String? name, bool? verified});
  Future<void> addVehicle(String number, VehicleSize size);
  Future<void> removeVehicle(String id);
  Future<void> signOut();
}

abstract interface class SpaceRepository {
  Future<List<SpaceResult>> search(SpaceQuery query);
  Future<Space> byId(String id);
  Future<List<Space>> mine();
  Future<Space> submit(Space draft);
  Future<void> setStatus(String id, ListingStatus status);
  Future<void> setPrice(String id, int pricePerDay);

  /// Throws [Failure.dayBooked] if a driver holds the day, unless
  /// [cancelBooking] is true, which refunds that driver in full for the day.
  Future<void> setBlocked(
    String id,
    String day, {
    required bool blocked,
    bool cancelBooking = false,
  });
}

abstract interface class BookingRepository {
  Future<List<Booking>> asDriver();
  Future<List<Booking>> asOwner();
  Future<Booking> byId(String id);
  Future<Booking> create({
    required Space space,
    required Vehicle vehicle,
    required PassType pass,
    required List<String> days,
    required int startMinute,
    required int endMinute,
    required PaymentMethod method,
  });
  Future<int> cancel(String id);
  Future<void> checkIn(String id, List<String> photos);
  Future<int> checkOut(String id, List<String> photos);
  Future<void> extend(String id, int minutes);
  Future<List<SpaceResult>> backups(String id, String day);
  Future<void> moveDay(String id, String day, String spaceId);
  Future<int> refundDay(String id, String day, {required bool credit});
  Future<void> report(String id, Issue issue);
  Future<void> resolveIssues(String id);
  Future<void> rate(String id, int stars);
  Future<void> returnEarly(String id, String day, int minute);
}
