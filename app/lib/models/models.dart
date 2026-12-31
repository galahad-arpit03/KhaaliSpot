/// Plain data models shared by every layer. All money is in whole rupees.
library;

enum Role { driver, owner }

enum VehicleSize { bike, hatchback, sedan, suv }

enum SpaceType { house, society, office }

enum Controller { owner, landlord, society }

enum ListingStatus { inReview, live, paused, rejected }

enum PassType { day, week, month }

enum BookingStatus {
  confirmed,
  checkedIn,
  overstayed,
  completed,
  noShow,
  cancelled,
  disputed,
}

enum PaymentMethod { upi, card }

enum IssueType { blocked, damage, access, other }

T _enum<T extends Enum>(List<T> values, Object? name) =>
    values.firstWhere((v) => v.name == name, orElse: () => values.first);

/// A calendar date encoded as `yyyy-mm-dd`, so it is safe as a map key.
String dayKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime parseDay(String key) => DateTime.parse(key);

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

DateTime atMinute(String day, int minute) {
  final d = parseDay(day);
  return DateTime(d.year, d.month, d.day, minute ~/ 60, minute % 60);
}

class AppUser {
  const AppUser({
    required this.phone,
    this.name = '',
    this.credit = 0,
    this.verified = false,
  });

  final String phone;
  final String name;

  /// Goodwill credit in rupees, used automatically at the next checkout.
  final int credit;
  final bool verified;

  AppUser copyWith({String? name, int? credit, bool? verified}) => AppUser(
    phone: phone,
    name: name ?? this.name,
    credit: credit ?? this.credit,
    verified: verified ?? this.verified,
  );

  Map<String, dynamic> toJson() => {
    'phone': phone,
    'name': name,
    'credit': credit,
    'verified': verified,
  };

  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
    phone: j['phone'] as String,
    name: j['name'] as String,
    credit: j['credit'] as int,
    verified: j['verified'] as bool,
  );
}

class Vehicle {
  const Vehicle({required this.id, required this.number, required this.size});

  final String id;
  final String number;
  final VehicleSize size;

  Map<String, dynamic> toJson() => {
    'id': id,
    'number': number,
    'size': size.name,
  };

  factory Vehicle.fromJson(Map<String, dynamic> j) => Vehicle(
    id: j['id'] as String,
    number: j['number'] as String,
    size: _enum(VehicleSize.values, j['size']),
  );
}

class Space {
  const Space({
    required this.id,
    required this.title,
    required this.area,
    required this.bay,
    required this.access,
    required this.lat,
    required this.lng,
    required this.type,
    required this.controller,
    required this.maxSize,
    required this.covered,
    required this.pricePerDay,
    required this.weekdays,
    required this.startMinute,
    required this.returnMinute,
    this.status = ListingStatus.live,
    this.blockedDays = const {},
    this.photos = const [],
    this.rating = 0,
    this.ratingCount = 0,
    this.mine = false,
  });

  final String id;
  final String title;
  final String area;

  /// Exact bay. Shown to a driver only after booking.
  final String bay;
  final String access;
  final double lat;
  final double lng;
  final SpaceType type;
  final Controller controller;
  final VehicleSize maxSize;
  final bool covered;
  final int pricePerDay;

  /// ISO weekdays, Monday = 1.
  final Set<int> weekdays;
  final int startMinute;

  /// When the owner needs the space back.
  final int returnMinute;
  final ListingStatus status;
  final Set<String> blockedDays;

  /// Compressed JPEG images as base64.
  final List<String> photos;
  final double rating;
  final int ratingCount;
  final bool mine;

  /// Drivers must leave this many minutes before the owner returns.
  static const returnBuffer = 30;
  int get endMinute => returnMinute - returnBuffer;
  bool get societyShare => controller == Controller.society;

  Space copyWith({
    int? pricePerDay,
    ListingStatus? status,
    Set<String>? blockedDays,
  }) => Space(
    id: id,
    title: title,
    area: area,
    bay: bay,
    access: access,
    lat: lat,
    lng: lng,
    type: type,
    controller: controller,
    maxSize: maxSize,
    covered: covered,
    pricePerDay: pricePerDay ?? this.pricePerDay,
    weekdays: weekdays,
    startMinute: startMinute,
    returnMinute: returnMinute,
    status: status ?? this.status,
    blockedDays: blockedDays ?? this.blockedDays,
    photos: photos,
    rating: rating,
    ratingCount: ratingCount,
    mine: mine,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'area': area,
    'bay': bay,
    'access': access,
    'lat': lat,
    'lng': lng,
    'type': type.name,
    'controller': controller.name,
    'maxSize': maxSize.name,
    'covered': covered,
    'pricePerDay': pricePerDay,
    'weekdays': weekdays.toList(),
    'startMinute': startMinute,
    'returnMinute': returnMinute,
    'status': status.name,
    'blockedDays': blockedDays.toList(),
    'photos': photos,
    'rating': rating,
    'ratingCount': ratingCount,
    'mine': mine,
  };

  factory Space.fromJson(Map<String, dynamic> j) => Space(
    id: j['id'] as String,
    title: j['title'] as String,
    area: j['area'] as String,
    bay: j['bay'] as String,
    access: j['access'] as String,
    lat: (j['lat'] as num).toDouble(),
    lng: (j['lng'] as num).toDouble(),
    type: _enum(SpaceType.values, j['type']),
    controller: _enum(Controller.values, j['controller']),
    maxSize: _enum(VehicleSize.values, j['maxSize']),
    covered: j['covered'] as bool,
    pricePerDay: j['pricePerDay'] as int,
    weekdays: (j['weekdays'] as List).cast<int>().toSet(),
    startMinute: j['startMinute'] as int,
    returnMinute: j['returnMinute'] as int,
    status: _enum(ListingStatus.values, j['status']),
    blockedDays: (j['blockedDays'] as List).cast<String>().toSet(),
    photos: (j['photos'] as List).cast<String>(),
    rating: (j['rating'] as num).toDouble(),
    ratingCount: j['ratingCount'] as int,
    mine: j['mine'] as bool,
  );
}

/// What happened at the gate on one day of a pass.
class DayVisit {
  const DayVisit({
    required this.checkIn,
    this.checkOut,
    this.lateFee = 0,
    this.photos = const [],
  });

  final DateTime checkIn;
  final DateTime? checkOut;
  final int lateFee;
  final List<String> photos;

  Map<String, dynamic> toJson() => {
    'checkIn': checkIn.toIso8601String(),
    'checkOut': checkOut?.toIso8601String(),
    'lateFee': lateFee,
    'photos': photos,
  };

  factory DayVisit.fromJson(Map<String, dynamic> j) => DayVisit(
    checkIn: DateTime.parse(j['checkIn'] as String),
    checkOut: j['checkOut'] == null
        ? null
        : DateTime.parse(j['checkOut'] as String),
    lateFee: j['lateFee'] as int,
    photos: (j['photos'] as List).cast<String>(),
  );
}

class Issue {
  const Issue({
    required this.type,
    required this.note,
    required this.createdAt,
    this.photos = const [],
    this.open = true,
  });

  final IssueType type;
  final String note;
  final DateTime createdAt;
  final List<String> photos;
  final bool open;

  Issue resolved() => Issue(
    type: type,
    note: note,
    createdAt: createdAt,
    photos: photos,
    open: false,
  );

  Map<String, dynamic> toJson() => {
    'type': type.name,
    'note': note,
    'createdAt': createdAt.toIso8601String(),
    'photos': photos,
    'open': open,
  };

  factory Issue.fromJson(Map<String, dynamic> j) => Issue(
    type: _enum(IssueType.values, j['type']),
    note: j['note'] as String,
    createdAt: DateTime.parse(j['createdAt'] as String),
    photos: (j['photos'] as List).cast<String>(),
    open: j['open'] as bool,
  );
}

class Booking {
  const Booking({
    required this.id,
    required this.spaceId,
    required this.driverName,
    required this.vehicleNumber,
    required this.vehicleSize,
    required this.pass,
    required this.days,
    required this.startMinute,
    required this.endMinute,
    required this.pricePerDay,
    required this.creditUsed,
    required this.method,
    required this.createdAt,
    this.mineAsDriver = true,
    this.visits = const {},
    this.movedDays = const {},
    this.refundedDays = const {},
    this.extensions = const {},
    this.earlyReturns = const {},
    this.issues = const [],
    this.cancelledAt,
    this.refund = 0,
    this.rating = 0,
  });

  final String id;
  final String spaceId;
  final String driverName;
  final String vehicleNumber;
  final VehicleSize vehicleSize;
  final PassType pass;

  /// Sorted day keys covered by this pass.
  final List<String> days;
  final int startMinute;
  final int endMinute;
  final int pricePerDay;
  final int creditUsed;
  final PaymentMethod method;
  final DateTime createdAt;

  /// False for sample bookings that other drivers made on the user's space.
  final bool mineAsDriver;
  final Map<String, DayVisit> visits;

  /// Day key to backup space ID.
  final Map<String, String> movedDays;
  final Set<String> refundedDays;

  /// Day key to extra minutes.
  final Map<String, int> extensions;

  /// Day key to the minute the owner needs the space back early.
  final Map<String, int> earlyReturns;
  final List<Issue> issues;
  final DateTime? cancelledAt;
  final int refund;
  final int rating;

  int get subtotal => pricePerDay * days.length;
  int get paid => subtotal - creditUsed;
  int get lateFees => visits.values.fold(0, (sum, v) => sum + v.lateFee);

  /// Days the driver can still use, or has used.
  List<String> get activeDays =>
      days.where((d) => !refundedDays.contains(d)).toList();

  String spaceIdOn(String day) => movedDays[day] ?? spaceId;
  int endOn(String day) => endMinute + (extensions[day] ?? 0);

  Booking copyWith({
    Map<String, DayVisit>? visits,
    Map<String, String>? movedDays,
    Set<String>? refundedDays,
    Map<String, int>? extensions,
    Map<String, int>? earlyReturns,
    List<Issue>? issues,
    DateTime? cancelledAt,
    int? refund,
    int? rating,
  }) => Booking(
    id: id,
    spaceId: spaceId,
    driverName: driverName,
    vehicleNumber: vehicleNumber,
    vehicleSize: vehicleSize,
    pass: pass,
    days: days,
    startMinute: startMinute,
    endMinute: endMinute,
    pricePerDay: pricePerDay,
    creditUsed: creditUsed,
    method: method,
    createdAt: createdAt,
    mineAsDriver: mineAsDriver,
    visits: visits ?? this.visits,
    movedDays: movedDays ?? this.movedDays,
    refundedDays: refundedDays ?? this.refundedDays,
    extensions: extensions ?? this.extensions,
    earlyReturns: earlyReturns ?? this.earlyReturns,
    issues: issues ?? this.issues,
    cancelledAt: cancelledAt ?? this.cancelledAt,
    refund: refund ?? this.refund,
    rating: rating ?? this.rating,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'spaceId': spaceId,
    'driverName': driverName,
    'vehicleNumber': vehicleNumber,
    'vehicleSize': vehicleSize.name,
    'pass': pass.name,
    'days': days,
    'startMinute': startMinute,
    'endMinute': endMinute,
    'pricePerDay': pricePerDay,
    'creditUsed': creditUsed,
    'method': method.name,
    'createdAt': createdAt.toIso8601String(),
    'mineAsDriver': mineAsDriver,
    'visits': visits.map((k, v) => MapEntry(k, v.toJson())),
    'movedDays': movedDays,
    'refundedDays': refundedDays.toList(),
    'extensions': extensions,
    'earlyReturns': earlyReturns,
    'issues': issues.map((i) => i.toJson()).toList(),
    'cancelledAt': cancelledAt?.toIso8601String(),
    'refund': refund,
    'rating': rating,
  };

  factory Booking.fromJson(Map<String, dynamic> j) => Booking(
    id: j['id'] as String,
    spaceId: j['spaceId'] as String,
    driverName: j['driverName'] as String,
    vehicleNumber: j['vehicleNumber'] as String,
    vehicleSize: _enum(VehicleSize.values, j['vehicleSize']),
    pass: _enum(PassType.values, j['pass']),
    days: (j['days'] as List).cast<String>(),
    startMinute: j['startMinute'] as int,
    endMinute: j['endMinute'] as int,
    pricePerDay: j['pricePerDay'] as int,
    creditUsed: j['creditUsed'] as int,
    method: _enum(PaymentMethod.values, j['method']),
    createdAt: DateTime.parse(j['createdAt'] as String),
    mineAsDriver: j['mineAsDriver'] as bool,
    visits: (j['visits'] as Map<String, dynamic>).map(
      (k, v) => MapEntry(k, DayVisit.fromJson(v as Map<String, dynamic>)),
    ),
    movedDays: (j['movedDays'] as Map).cast<String, String>(),
    refundedDays: (j['refundedDays'] as List).cast<String>().toSet(),
    extensions: (j['extensions'] as Map).cast<String, int>(),
    earlyReturns: (j['earlyReturns'] as Map).cast<String, int>(),
    issues: (j['issues'] as List)
        .map((i) => Issue.fromJson(i as Map<String, dynamic>))
        .toList(),
    cancelledAt: j['cancelledAt'] == null
        ? null
        : DateTime.parse(j['cancelledAt'] as String),
    refund: j['refund'] as int,
    rating: j['rating'] as int,
  );
}

class Place {
  const Place(this.name, this.city, this.lat, this.lng);

  final String name;
  final String city;
  final double lat;
  final double lng;
}

class SpaceQuery {
  const SpaceQuery({
    required this.place,
    required this.day,
    required this.startMinute,
    required this.endMinute,
    this.pass = PassType.month,
    this.size = VehicleSize.hatchback,
    this.maxPrice = 400,
    this.maxWalkMinutes = 20,
    this.coveredOnly = false,
  });

  final Place place;
  final DateTime day;
  final int startMinute;
  final int endMinute;
  final PassType pass;
  final VehicleSize size;
  final int maxPrice;
  final int maxWalkMinutes;
  final bool coveredOnly;

  SpaceQuery copyWith({
    Place? place,
    DateTime? day,
    int? startMinute,
    int? endMinute,
    PassType? pass,
    VehicleSize? size,
    int? maxPrice,
    int? maxWalkMinutes,
    bool? coveredOnly,
  }) => SpaceQuery(
    place: place ?? this.place,
    day: day ?? this.day,
    startMinute: startMinute ?? this.startMinute,
    endMinute: endMinute ?? this.endMinute,
    pass: pass ?? this.pass,
    size: size ?? this.size,
    maxPrice: maxPrice ?? this.maxPrice,
    maxWalkMinutes: maxWalkMinutes ?? this.maxWalkMinutes,
    coveredOnly: coveredOnly ?? this.coveredOnly,
  );
}

class SpaceResult {
  const SpaceResult(this.space, this.walkMinutes, this.days);

  final Space space;
  final int walkMinutes;

  /// The days a pass starting on the requested date would cover.
  final List<String> days;
}
