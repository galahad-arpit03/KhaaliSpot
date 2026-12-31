import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../data/repositories.dart';
import '../models/models.dart';

/// Both languages sit side by side, so a missing translation cannot compile.
extension Tr on BuildContext {
  bool get isHindi => Localizations.localeOf(this).languageCode == 'hi';
  String tr(String en, String hi) => isHindi ? hi : en;

  String money(int rupees) =>
      '₹${NumberFormat.decimalPattern('en_IN').format(rupees)}';

  String time(int minute) {
    final h = minute ~/ 60 % 24, m = minute % 60;
    final hour = h % 12 == 0 ? 12 : h % 12;
    final mm = m == 0 ? '' : ':${m.toString().padLeft(2, '0')}';
    return '$hour$mm ${h < 12 ? 'am' : 'pm'}';
  }

  String hours(int start, int end) => '${time(start)} – ${time(end)}';

  String date(DateTime d) =>
      DateFormat('EEE, d MMM', isHindi ? 'hi' : 'en').format(d);
  String day(String key) => date(parseDay(key));

  String clock(DateTime d) => time(d.hour * 60 + d.minute);

  String span(Duration d) {
    final m = d.inMinutes.abs();
    final h = m ~/ 60, r = m % 60;
    if (h >= 48) return tr('${h ~/ 24} days', '${h ~/ 24} दिन');
    if (h == 0) return tr('$r min', '$r मिनट');
    return r == 0
        ? tr('$h h', '$h घंटे')
        : tr('$h h $r min', '$h घंटे $r मिनट');
  }

  List<String> get weekdayLetters => isHindi
      ? const ['सो', 'मं', 'बु', 'गु', 'शु', 'श', 'र']
      : const ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'];

  String pass(PassType p) => switch (p) {
    PassType.day => tr('One day', 'एक दिन'),
    PassType.week => tr('5-day pass', '5 दिन का पास'),
    PassType.month => tr('Monthly pass', 'मासिक पास'),
  };

  String vehicleSize(VehicleSize s) => switch (s) {
    VehicleSize.bike => tr('Bike or scooter', 'बाइक या स्कूटर'),
    VehicleSize.hatchback => tr('Hatchback', 'हैचबैक'),
    VehicleSize.sedan => tr('Sedan', 'सेडान'),
    VehicleSize.suv => 'SUV',
  };

  String spaceType(SpaceType t) => switch (t) {
    SpaceType.house => tr('House', 'मकान'),
    SpaceType.society => tr('Housing society', 'हाउसिंग सोसाइटी'),
    SpaceType.office => tr('Office or shop', 'ऑफ़िस या दुकान'),
  };

  String listing(ListingStatus s) => switch (s) {
    ListingStatus.inReview => tr('In review', 'जाँच में'),
    ListingStatus.live => tr('Live', 'चालू'),
    ListingStatus.paused => tr('Paused', 'रुका हुआ'),
    ListingStatus.rejected => tr('Not approved', 'मंज़ूर नहीं'),
  };

  String status(BookingStatus s) => switch (s) {
    BookingStatus.confirmed => tr('Confirmed', 'पक्की'),
    BookingStatus.checkedIn => tr('Parked', 'पार्क है'),
    BookingStatus.overstayed => tr('Time over', 'समय पूरा'),
    BookingStatus.completed => tr('Completed', 'पूरी हुई'),
    BookingStatus.noShow => tr('Not used', 'इस्तेमाल नहीं'),
    BookingStatus.cancelled => tr('Cancelled', 'रद्द'),
    BookingStatus.disputed => tr('Under review', 'जाँच में'),
  };

  String issue(IssueType t) => switch (t) {
    IssueType.blocked => tr('Someone is in my space', 'मेरी जगह पर कोई और है'),
    IssueType.damage => tr('Damage or theft', 'नुकसान या चोरी'),
    IssueType.access => tr('Cannot get in', 'अंदर नहीं जा पा रहे'),
    IssueType.other => tr('Something else', 'कुछ और'),
  };

  String failure(Object error) => switch (error) {
    AppException(:final failure) => switch (failure) {
      Failure.offline => tr(
        'No internet. Check your connection and try again.',
        'इंटरनेट नहीं है। कनेक्शन देखकर फिर कोशिश करें।',
      ),
      Failure.wrongCode => tr(
        'That code is not right. Use 123456 in this preview.',
        'कोड सही नहीं है। इस प्रीव्यू में 123456 डालें।',
      ),
      Failure.spaceTaken => tr(
        'This space is no longer free for that time. Choose another.',
        'यह जगह अब उस समय खाली नहीं है। दूसरी चुनें।',
      ),
      Failure.paymentFailed => tr(
        'Payment did not go through. Nothing was charged.',
        'भुगतान नहीं हुआ। कोई पैसा नहीं कटा।',
      ),
      Failure.paymentPending => tr(
        'Your bank has not confirmed the payment yet.',
        'बैंक ने अभी भुगतान की पुष्टि नहीं की है।',
      ),
      Failure.dayBooked => tr(
        'A driver has booked this day.',
        'इस दिन की बुकिंग हो चुकी है।',
      ),
      Failure.notAllowed => tr(
        'This cannot be done right now.',
        'यह अभी नहीं हो सकता।',
      ),
      Failure.storageFull => tr(
        'Could not save on this device. Free some storage and try again.',
        'इस डिवाइस पर सेव नहीं हुआ। थोड़ी जगह खाली करके फिर कोशिश करें।',
      ),
    },
    _ => tr(
      'Something went wrong. Try again.',
      'कुछ गड़बड़ हुई। फिर कोशिश करें।',
    ),
  };
}
