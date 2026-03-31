import 'dart:io';

void main(List<String> args) {
  final threshold = args.isNotEmpty ? double.tryParse(args.first) ?? 0.65 : 0.65;
  final file = File('coverage/lcov.info');
  if (!file.existsSync()) {
    stderr.writeln('coverage/lcov.info not found.');
    exit(1);
  }

  var found = 0;
  var hit = 0;

  for (final line in file.readAsLinesSync()) {
    if (!line.startsWith('DA:')) continue;
    final parts = line.substring(3).split(',');
    if (parts.length != 2) continue;
    final count = int.tryParse(parts[1]) ?? 0;
    found++;
    if (count > 0) hit++;
  }

  if (found == 0) {
    stderr.writeln('No executable lines found in coverage report.');
    exit(1);
  }

  final ratio = hit / found;
  final percent = (ratio * 100).toStringAsFixed(2);
  final target = (threshold * 100).toStringAsFixed(2);

  stdout.writeln('Coverage: $percent% (target: $target%)');

  if (ratio < threshold) {
    stderr.writeln('Coverage threshold not met.');
    exit(1);
  }
}
