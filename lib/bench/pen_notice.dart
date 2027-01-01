/// What to tell a writer whose pen does not arrive whole.
library;

/// [device]: of `describeDevice`; [input]: of `PenWatch.take`. Null: the pen
/// arrives with everything, or a finger wrote.
String? penNotice(Map<String, Object?> device, Map<String, Object?> input) {
  final types = (input['pointerTypes'] as List?) ?? const [];
  if (types.isEmpty) return null;
  final windows = '${device['userAgent']}'.contains('Windows');
  final pressure = input['pressure'] as List?;
  final flat = pressure == null || (pressure[1] as num) - (pressure[0] as num) < 0.02;
  final fix = windows
      ? 'In Wacom Tablet Properties turn on "Use Windows Ink" (under Mapping), then load this page again.'
      : 'Unplug the tablet and plug it in again, and load this page again; or try the other browser.';
  if (types.contains('mouse') && !types.contains('pen')) return 'This arrived as a mouse, without pressure. If you wrote with the pen: $fix';
  if (types.contains('pen') && flat) return 'The pen arrives without pressure. $fix';
  if (device['secure'] == false) return 'This address is not secure (https): the browser leaves out part of the pen\'s points.';
  return null;
}
