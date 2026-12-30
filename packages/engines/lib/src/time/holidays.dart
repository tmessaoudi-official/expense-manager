import 'package:engines/src/time/day.dart';

/// Easter Sunday in the Gregorian calendar, by the computus of Meeus, Jones
/// and Butcher.
Day easter(int year) {
  final golden = year % 19;
  final century = year ~/ 100; // not money: a calendar
  final ofCentury = year % 100; // not money: a calendar
  final shift = (century - (century + 8) ~/ 25 + 1) ~/ 3;
  final moon = (19 * golden + century - century ~/ 4 - shift + 15) % 30;
  final week =
      (32 + 2 * (century % 4) + 2 * (ofCentury ~/ 4) - moon - ofCentury % 4) %
      7;
  final late = (golden + 11 * moon + 22 * week) ~/ 451;
  final sum = moon + week - 7 * late + 114;
  return Day(year, sum ~/ 31, sum % 31 + 1);
}

/// The countries whose public holidays the app works out.
const holidayCountries = {'FR'};

/// Those of France, by the code of work (art. L3133-1).
const _french = {
  (1, 1), (5, 1), (5, 8), (7, 14), (8, 15), (11, 1), (11, 11), (12, 25), //
};

/// Easter Monday, Ascension Day and Whit Monday, in days after Easter.
const _afterEaster = {1, 39, 50};

/// Whether [day] is a public holiday of [country] (`ENG-033` rule 5). Never one
/// of a country that is not among [holidayCountries].
bool isHoliday(Day day, String country) =>
    country == 'FR' &&
    (_french.contains((day.month, day.day)) ||
        _afterEaster.contains(day.daysSince(easter(day.year))));
