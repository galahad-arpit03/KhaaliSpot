import 'package:khaalispot/data/mock_store.dart';
import 'package:khaalispot/models/models.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A Monday morning, months away from the real clock.
final monday = DateTime(2030, 1, 7, 9);

Future<MockStore> makeStore({Map<String, Object> saved = const {}}) async {
  SharedPreferences.setMockInitialValues(saved);
  final prefs = await SharedPreferences.getInstance();
  return MockStore(prefs, latency: Duration.zero)
    ..user = const AppUser(phone: '9876543210', name: 'Test')
    ..clockOffset = monday.difference(DateTime.now());
}

void goTo(MockStore store, DateTime time) =>
    store.clockOffset = time.difference(DateTime.now());

Space space({
  String id = 's1',
  bool mine = false,
  Controller controller = Controller.owner,
  ListingStatus status = ListingStatus.live,
  Set<String> blocked = const {},
}) => Space(
  id: id,
  title: 'Test bay',
  area: 'Area',
  bay: 'A-1',
  access: '',
  lat: 19.1,
  lng: 72.8,
  type: SpaceType.house,
  controller: controller,
  maxSize: VehicleSize.sedan,
  covered: false,
  pricePerDay: 150,
  weekdays: const {1, 2, 3, 4, 5},
  startMinute: 9 * 60,
  returnMinute: 18 * 60 + 30,
  status: status,
  blockedDays: blocked,
  mine: mine,
);

Booking booking({
  List<String> days = const ['2030-01-07', '2030-01-08'],
  Map<String, DayVisit> visits = const {},
}) => Booking(
  id: 'KS1',
  spaceId: 's1',
  driverName: 'Test',
  vehicleNumber: 'MH02AB1234',
  vehicleSize: VehicleSize.hatchback,
  pass: PassType.week,
  days: days,
  startMinute: 11 * 60,
  endMinute: 17 * 60,
  pricePerDay: 150,
  creditUsed: 0,
  method: PaymentMethod.upi,
  createdAt: DateTime(2030),
  visits: visits,
);
