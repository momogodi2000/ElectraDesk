import 'dart:io';

final _uiPath = RegExp(r'^lib/(features/.+/presentation/.+|shared/widgets/.+)\.dart$');
final _hardcodedPattern = RegExp(
  r"(?:Text\(\s*'[^']*[A-Za-z][^']*'|labelText:\s*'[^']*[A-Za-z][^']*'|hintText:\s*'[^']*[A-Za-z][^']*'|title:\s*Text\(\s*'[^']*[A-Za-z][^']*'|subtitle:\s*Text\(\s*'[^']*[A-Za-z][^']*')",
);

Future<void> main() async {
  final result = await Process.run(
    'git',
    ['diff', '--unified=0', '--', 'lib'],
    runInShell: true,
  );

  if (result.exitCode != 0) {
    stderr.writeln(result.stderr);
    exit(result.exitCode);
  }

  final lines = (result.stdout as String).split('\n');
  var currentFile = '';
  final violations = <String>[];

  for (final rawLine in lines) {
    final line = rawLine.trimRight();

    if (line.startsWith('+++ b/')) {
      currentFile = line.replaceFirst('+++ b/', '');
      continue;
    }

    if (!_uiPath.hasMatch(currentFile)) continue;
    if (!line.startsWith('+') || line.startsWith('+++')) continue;

    final added = line.substring(1);
    if (added.contains('// l10n-exempt')) continue;
    if (added.contains('AppLocalizations.of(') || added.contains('l10n.')) continue;

    if (_hardcodedPattern.hasMatch(added)) {
      violations.add('$currentFile: $added');
    }
  }

  if (violations.isNotEmpty) {
    stderr.writeln('Hardcoded UI strings detected in added lines:');
    for (final v in violations) {
      stderr.writeln(' - $v');
    }
    stderr.writeln('Use localization keys (l10n.*) instead.');
    exit(1);
  }

  stdout.writeln('No hardcoded UI strings detected in added lines.');
}
