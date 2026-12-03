import 'package:intl/intl.dart';

/// "abhi abhi", "5 minute pehle", "2 ghante pehle", "kal", "3 din pehle", then "2 Dec".
String romanRelativeTime(DateTime time, {DateTime? now}) {
  final n = (now ?? DateTime.now()).toUtc();
  final d = n.difference(time.toUtc());
  if (d.inMinutes < 1) return 'abhi abhi';
  if (d.inMinutes < 60) return '${d.inMinutes} minute pehle';
  if (d.inHours < 24) return d.inHours == 1 ? '1 ghanta pehle' : '${d.inHours} ghante pehle';
  if (d.inDays == 1) return 'kal';
  if (d.inDays < 7) return '${d.inDays} din pehle';
  final local = time.toLocal();
  return local.year == n.toLocal().year ? DateFormat('d MMM').format(local) : DateFormat('d MMM yyyy').format(local);
}
