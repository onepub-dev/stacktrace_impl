import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:stacktrace_impl/stacktrace_impl.dart';
import 'package:test/test.dart';

Stackframe _frame(String source) => StackTraceImpl.fromStackTrace(
      StackTrace.fromString('#0      call ($source)'),
    ).frames.single;

void main() {
  test('parse position from package, dart, and file with line-only suffix', () {
    final package = _frame('package:foo/src/bar.dart:10');
    expect(package.packageName, 'foo');
    // Package and dart locations are logical URI paths, not native file URIs.
    // On Windows path joining may retain mixed separators from the URI.
    expect(p.normalize(package.sourcePath), p.join('foo', 'src', 'bar.dart'));
    expect(package.lineNo, 10);
    expect(package.column, 0);
    final dart = _frame('dart:async/zone.dart:7');
    expect(p.normalize(dart.sourcePath), p.join('async', 'zone.dart'));
    expect(dart.lineNo, 7);
    expect(dart.column, 0);
    final path = Platform.isWindows
        ? r'C:\Work Space\main.dart'
        : '/tmp/Work Space/main.dart';
    final uri = Uri.file(path, windows: Platform.isWindows);
    final file = _frame('$uri:25');
    expect(file.sourcePath, path);
    expect(file.lineNo, 25);
    expect(file.column, 0);
  });

  test('package with colon in filename retains complete source path', () {
    final frame = _frame('package:foo/src/my:file.dart:10:5');
    expect(p.normalize(frame.sourcePath), p.join('foo', 'src', 'my:file.dart'));
    expect(frame.packageName, 'foo');
    expect([frame.lineNo, frame.column], [10, 5]);
  });

  test('scheme is classified only at start, not in the filename', () {
    final frame = _frame('package:foo/src/file:part.dart:3:2');
    expect(frame.sourceType, FrameSourceType.package);
    expect(frame.packageName, 'foo');
  });

  test('POSIX file URI decodes spaces and retains colons', () {
    final frame = _frame('file:///tmp/my%20folder/a:b.dart:23:5');
    expect(frame.sourcePath, p.join('/tmp', 'my folder', 'a:b.dart'));
    expect([frame.lineNo, frame.column], [23, 5]);
  }, skip: Platform.isWindows);

  test('Windows file URI decodes spaces in drive and UNC paths', () {
    for (final path in [
      r'C:\Work Space\main.dart',
      r'\\server\share\main.dart'
    ]) {
      final frame = _frame('${Uri.file(path, windows: true)}:12:3');
      expect(frame.sourcePath, path);
      expect([frame.lineNo, frame.column], [12, 3]);
    }
  }, skip: !Platform.isWindows);

  test('malformed position and an unrepresentable file URI do not throw', () {
    final malformed = _frame('package:foo/a.dart:bad:alsoBad');
    expect([malformed.lineNo, malformed.column], [0, 0]);
    final uri = _frame('file:///tmp/a%2Fb.dart:3:2');
    expect([uri.lineNo, uri.column], [3, 2]);
  });

  test('unknown source without scheme remains usable', () {
    final frame = _frame('<unknown>');
    expect(frame.sourceType, FrameSourceType.other);
    expect(frame.sourceFilename, '<unknown>');
    expect([frame.lineNo, frame.column], [0, 0]);
  });

  test('oversized position fields do not crash parsing', () {
    final frame = _frame('package:foo/a.dart:999999999999999999999999:4');
    expect(p.normalize(frame.sourcePath), p.join('foo', 'a.dart'));
    expect([frame.lineNo, frame.column], [0, 4]);
  });

  test('async gaps do not hide subsequent valid frames', () {
    final frames = StackTraceImpl.fromStackTrace(
      StackTrace.fromString(
        '#0      foo (package:foo/a.dart:3:2)\n'
        '<asynchronous suspension>\n'
        '#1      bar (dart:async/zone.dart:42:8)',
      ),
    ).frames;
    expect(frames.map((frame) => frame.lineNo), [3, 42]);
  });

  test('copy and merge do not touch either original list', () {
    final trace = StackTraceImpl.fromStackTrace(StackTrace.fromString(
      '#0      a (file:///tmp/a.dart:1:2)\n'
      '#1      b (file:///tmp/b.dart:2:3)',
    ));
    final other = StackTraceImpl.fromStackTrace(StackTrace.fromString(
      '#0      c (file:///tmp/c.dart:3:4)\n'
      '#1      d (file:///tmp/d.dart:4:5)',
    ));
    final merged = trace.merge(other);
    expect(merged.frames.map((f) => f.sourceFilename),
        ['c.dart', 'd.dart', 'a.dart', 'b.dart']);
    expect(trace.frames.map((f) => f.sourceFilename), ['a.dart', 'b.dart']);
    expect(other.frames.map((f) => f.sourceFilename), ['c.dart', 'd.dart']);
    merged.frames.clear();
    expect(trace.frames.length, 2);
    expect(other.frames.length, 2);
    final clone = StackTraceImpl.fromStackTrace(trace);
    clone.frames.clear();
    expect(trace.frames.length, 2);
    expect(trace.merge(trace).frames.map((f) => f.sourceFilename),
        ['a.dart', 'b.dart', 'a.dart', 'b.dart']);
    expect(trace.frames.length, 2);
  });
}
