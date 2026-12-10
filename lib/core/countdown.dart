/// Numbers and durations as this app writes them.
///
/// The notification's countdown is drawn by Android's Chronometer, which
/// formats with the phone's own locale and so gives Arabic-Indic digits on an
/// Arabic phone. A screen cannot borrow that, so it borrows the rule instead:
/// the same digits, and the same shape - hours only when there is an hour to
/// show, which is what the system does and what the other app on his phone does.
class Countdown {
  Countdown._();

  static const List<String> _digits = <String>[
    '٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩',
  ];

  /// Arabic-Indic digits for a whole number.
  static String digits(int n) {
    final s = n.toString();
    final b = StringBuffer();
    for (final c in s.split('')) {
      final d = int.tryParse(c);
      b.write(d == null ? c : _digits[d]);
    }
    return b.toString();
  }

  /// How long until [at], in the shape the card uses: h:mm:ss, or mm:ss under
  /// an hour. Negative answers read as zero rather than counting backwards.
  static String remaining(DateTime at, {DateTime? now}) {
    final gap = at.difference(now ?? DateTime.now());
    final s = gap.isNegative ? 0 : gap.inSeconds;
    final hours = s ~/ 3600;
    final minutes = (s % 3600) ~/ 60;
    final seconds = s % 60;
    final mm = digits(minutes).padLeft(2, '٠');
    final ss = digits(seconds).padLeft(2, '٠');
    if (hours > 0) return '${digits(hours)}:$mm:$ss';
    return '$mm:$ss';
  }

  /// A 12-hour clock reading in Arabic-Indic digits, e.g. ٢:٥٠ م.
  static String clock(DateTime at) {
    final h = at.hour % 12 == 0 ? 12 : at.hour % 12;
    final m = digits(at.minute).padLeft(2, '٠');
    return '${digits(h)}:$m ${at.hour < 12 ? 'ص' : 'م'}';
  }
}
