import 'package:stacktrace_impl/stacktrace_impl.dart';
import 'package:test/test.dart';

void main() {
  test('merge leaves the original trace unchanged', () {
    final original = StackTraceImpl.fromStackTrace(
      StackTrace.fromString('#0      f (file:///tmp/f.dart:1:1)'),
    );
    final merged = original.merge(
      StackTrace.fromString('#0      m (file:///tmp/m.dart:2:1)'),
    );

    expect(merged.frames.map((f) => f.sourceFilename), ['m.dart', 'f.dart']);
    expect(original.frames.map((f) => f.sourceFilename), ['f.dart']);
  });
}
