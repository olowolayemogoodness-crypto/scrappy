import 'dart:math' as math;

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

String when(int ms) {
  final d = DateTime.fromMillisecondsSinceEpoch(ms);
  return '${d.day} ${_months[d.month - 1]}, ${two(d.hour)}:${two(d.minute)}';
}

String two(int n) => n.toString().padLeft(2, '0');

String plural(int n, String word) => '$n $word${n == 1 ? '' : 's'}';

String newId() => '${DateTime.now().microsecondsSinceEpoch}${math.Random().nextInt(999)}';

String ago(int ms) {
  if (ms == 0) return 'never';
  final days = DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(ms)).inDays;
  if (days == 0) return 'today';
  if (days == 1) return 'yesterday';
  return '$days days ago';
}
