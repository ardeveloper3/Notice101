import 'package:easy_localization/easy_localization.dart';

String formatNoticeTime({
  required DateTime publishedAt,
  required DateTime serverTime,
  required String languageCode,
}) {
  final difference = serverTime.difference(publishedAt);
  final days = DateTime.utc(serverTime.year, serverTime.month, serverTime.day)
      .difference(
        DateTime.utc(publishedAt.year, publishedAt.month, publishedAt.day),
      )
      .inDays;

  if (difference.isNegative || difference.inMinutes == 0) {
    return 'just_now'.tr();
  }
  if (days == 0 && difference.inHours == 0) {
    final minutes = difference.inMinutes;
    final number = localizeNoticeDigits(minutes, languageCode);
    return minutes == 1
        ? 'minute_ago'.tr(args: [number])
        : 'minutes_ago'.tr(args: [number]);
  }
  if (days == 0) {
    final hours = difference.inHours;
    final number = localizeNoticeDigits(hours, languageCode);
    return hours == 1
        ? 'hour_ago'.tr(args: [number])
        : 'hours_ago'.tr(args: [number]);
  }
  if (days == 1) return 'yesterday'.tr();
  if (days <= 6) return _weekday(publishedAt.weekday).tr();

  final day = localizeNoticeDigits(publishedAt.day, languageCode);
  final month = _month(publishedAt.month).tr();
  return languageCode == 'bn' ? '$day $month' : '$month $day';
}

String localizeNoticeDigits(int value, String languageCode) {
  final digits = value.toString();
  if (languageCode != 'bn') return digits;
  const banglaDigits = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];
  return digits.split('').map((digit) => banglaDigits[int.parse(digit)]).join();
}

String _weekday(int weekday) => switch (weekday) {
  DateTime.monday => 'monday',
  DateTime.tuesday => 'tuesday',
  DateTime.wednesday => 'wednesday',
  DateTime.thursday => 'thursday',
  DateTime.friday => 'friday',
  DateTime.saturday => 'saturday',
  _ => 'sunday',
};

String _month(int month) => switch (month) {
  DateTime.january => 'january',
  DateTime.february => 'february',
  DateTime.march => 'march',
  DateTime.april => 'april',
  DateTime.may => 'may',
  DateTime.june => 'june',
  DateTime.july => 'july',
  DateTime.august => 'august',
  DateTime.september => 'september',
  DateTime.october => 'october',
  DateTime.november => 'november',
  _ => 'december',
};
