/// Shared INR paise and compact timestamp formatting helpers.
String formatInrFromPaise(int paise) {
  final isNegative = paise < 0;
  final absPaise = paise.abs();
  final rupees = absPaise ~/ 100;
  final rem = absPaise % 100;
  final prefix = isNegative ? '-₹' : '₹';
  if (rem == 0) {
    return '$prefix$rupees';
  }
  return '$prefix$rupees.${rem.toString().padLeft(2, '0')}';
}

/// Formats an ISO-8601 timestamp into e.g. `28 Nov, 2:15 PM`.
String formatShortTimestamp(String? raw) {
  if (raw == null || raw.trim().isEmpty) return '—';
  final parsed = DateTime.tryParse(raw.trim());
  if (parsed == null) return raw.trim();
  final local = parsed.toLocal();

  const months = <String>[
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final day = local.day;
  final month = months[local.month - 1];
  final hour24 = local.hour;
  final period = hour24 >= 12 ? 'PM' : 'AM';
  final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
  final minute = local.minute.toString().padLeft(2, '0');
  return '$day $month, $hour12:$minute $period';
}
