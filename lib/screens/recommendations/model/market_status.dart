/// Regular NSE cash session, in IST. Holidays are not known here, so a
/// weekday inside 9:15–15:30 is reported as open.
String marketStatusLabel(DateTime now) {
  final ist = now.toUtc().add(const Duration(hours: 5, minutes: 30));
  final minutes = ist.hour * 60 + ist.minute;
  final sessionDay =
      ist.weekday >= DateTime.monday && ist.weekday <= DateTime.friday;
  const open = 9 * 60 + 15;
  const close = 15 * 60 + 30;
  if (sessionDay && minutes >= open && minutes < close) {
    return 'Market open · until 3:30 PM IST';
  }
  if (sessionDay && minutes < open) {
    return 'Market closed · opens 9:15 AM IST';
  }
  return 'Market closed';
}
