/// How long ago something happened, in a few words: `Just now`, `5m ago`, `2h
/// ago`, `3d ago`, `2w ago`, `4mo ago`, `1y ago`. [now] is the time to count
/// from. A time that is not known (`null`) gives an empty text, and a time in the
/// future (a clock that is a little wrong) is `Just now`.
String timeAgo(DateTime? time, {required DateTime now}) {
  if (time == null) return '';
  final minutes = now.difference(time).inMinutes;
  if (minutes < 1) return 'Just now';
  if (minutes < 60) return '${minutes}m ago';
  final hours = minutes ~/ 60;
  if (hours < 24) return '${hours}h ago';
  final days = hours ~/ 24;
  if (days < 7) return '${days}d ago';
  if (days < 30) return '${days ~/ 7}w ago';
  if (days < 365) return '${days ~/ 30}mo ago';
  return '${days ~/ 365}y ago';
}
