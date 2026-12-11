import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

String getTimeAgo(DateTime dateTime, {String locale = 'ar'}) {
  final now = DateTime.now();
  final difference = now.difference(dateTime);

  if (locale == 'ar') {
    if (difference.inSeconds < 60) {
      return 'منذ لحظات';
    } else if (difference.inMinutes < 60) {
      return 'منذ ${difference.inMinutes} ${difference.inMinutes == 1||difference.inMinutes > 10 ? 'دقيقة' : 'دقائق'}';
    } else if (difference.inHours < 24) {
      return 'منذ ${difference.inHours} ${difference.inHours == 1 || difference.inHours > 10 ? 'ساعة' : 'ساعات'}';
    } else if (difference.inDays < 30) {
      return 'منذ ${difference.inDays} ${difference.inDays == 1 || difference.inDays > 10 ? 'يوم' : 'أيام'}';
    } else if (difference.inDays < 365) {
      final months = (difference.inDays / 30).floor();
      return 'منذ $months ${months == 1 ? 'شهر' : 'أشهر'}';
    } else {
      final years = (difference.inDays / 365).floor();
      return 'منذ $years ${years == 1 ? 'سنة' : 'سنوات'}';
    }
  }

  return DateFormat('dd/MM/yyyy').format(dateTime);
}

DateTime responseDateFormat(String incomingServerDate) {
  initializeDateFormatting();
  var dateTime =
      DateFormat("yyyy-MM-ddThh:mm:ss", "en").parse(incomingServerDate, true);
  var dateLocal = dateTime.toLocal();
  return dateLocal;
}

String responseDateAsString(String incomingServerDate,
    {String pattern = "yyyy-MM-dd HH:mm a", String locale = "en"}) {
  initializeDateFormatting();
  var localTime = DateFormat("yyyy-MM-ddThh:mm:ss", "en")
      .parse(incomingServerDate, true)
      .toLocal();
  var formattedDate = DateFormat(pattern, locale).format(localTime);
  return formattedDate;
}

DateTime responseDateFormatWithoutUtc(String incomingServerDate) {
  initializeDateFormatting();
  var dateTime = DateFormat("yyyy-MM-dd HH:mm").parse(incomingServerDate, true);
  return dateTime;
}

String requestDateFormat(DateTime date) {
  initializeDateFormatting();
  var utcDate = date.toUtc();
  var formattedDate = DateFormat('yyyy-MM-dd HH:mm').format(utcDate);
  return formattedDate;
}

String amPm(DateTime date) {
  initializeDateFormatting();
  var formattedDate = DateFormat('dd-MM-yyyy hh:mm a').format(date);
  return formattedDate;
}

String requestDateFormatWithoutUtc(DateTime date) {
  initializeDateFormatting();
  var formattedDate = DateFormat('yyyy-MM-dd').format(date);
  return formattedDate;
}

String convertSimpleFormat(DateTime date) {
  return '${date.year}-${date.month}-${date.day}';
}

// Define a function that takes a UTC date and time string as input
// and returns a local date and time string as output
String convertUTCToLocal(String utcString, String pattern) {
  // Parse the input string as a UTC DateTime object
  DateTime utcDate = DateTime.parse(utcString).toUtc();

// Convert the UTC DateTime object to a local DateTime object
  DateTime localDate = utcDate.toLocal();

// Format the local DateTime object as a string
// You can customize the format according to your preference
  // String localString = DateFormat('EEEE d MMMM yyyy - hh:mm a').format(localDate);
  String localString = DateFormat(pattern).format(localDate);

// Return the local date and time string
  return localString;
}
///////////////////////////////////////////////////

/// Laravel sends times as UTC without a zone (`2026-11-06 18:20:03`).
/// Reads them as UTC so "time ago" is right in any timezone; a value that
/// carries a zone is kept as is.
DateTime? parseServerUtc(String? raw) {
  if (raw == null || raw.trim().isEmpty) return null;
  var text = raw.trim().replaceFirst(' ', 'T');
  final hasZone = text.endsWith('Z') ||
      (text.length > 10 &&
          RegExp(r'[+-]\d\d:?\d\d$').hasMatch(text.substring(10)));
  if (!hasZone) text = '${text}Z';
  return DateTime.tryParse(text);
}
