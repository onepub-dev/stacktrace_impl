import 'package:stacktrace_impl/stacktrace_impl.dart';
import 'package:test/test.dart';

void main() {
  test('package and dart frames have a line, column and package name', () {
    final frames = StackTraceImpl.fromStackTrace(
      StackTrace.fromString(
        '#0      f (package:foo/src/bar.dart:10:5)\n'
        '#1      g (dart:async/zone.dart:7:3)',
      ),
    ).frames;

    expect(frames[0].packageName, 'foo');
    expect([frames[0].lineNo, frames[0].column], [10, 5]);
    expect([frames[1].lineNo, frames[1].column], [7, 3]);
  });
}
