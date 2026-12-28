Provides a implementation of the Dart StrackTrace.

StacktraceImpl allows you to allocate a stack trace from within your own code.

```
    /// create a stack trace from the current line.
    var stack = StackTraceImpl(skipFrames: 1);

    for (var frame in stack.frames) {
        print('${frame.sourceFile} ${frame.lineNo} ${frame.column}');
    }

    runZoned(() {
      print('hi');
    }, onError: (Object e, StackTrace st) {

      /// Create a StackTraceImpl from a StackTrace
      var sti = StackTraceImpl.fromStackTrace(st);

      for (var frame in sti.frames) {
        print('${frame.sourceFile} ${frame.lineNo} ${frame.column}');
      }
    });


    /// output a formatted stack trace
    /// Show the path to each source file.
    /// skip the first frame.
    /// Only show the next 10 frames.
    print(stack.formatStackTrace(showPath: true, methodCount: 10, skipFrames:1));


```




## Development and CI

Run `dart pub upgrade`, `dart test` and `dart analyze` with the Dart SDK
under test. CI runs those checks on Linux, macOS and Windows using the
minimum SDK (2.18.0) and Dart 3.13.5. The historical checked-in lockfile
contains development dependencies that cannot run on Dart 3; CI resolves
within the existing package constraints for each SDK and retains the
resulting lockfile as a build artifact. This does not change the library's
SDK or dependency constraints.
