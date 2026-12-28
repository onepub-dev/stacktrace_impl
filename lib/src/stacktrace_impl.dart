/* Copyright (C) S. Brett Sutton - All Rights Reserved
 * Unauthorized copying of this file, via any medium is strictly prohibited
 * Proprietary and confidential
 * Written by Brett Sutton <bsutton@onepub.dev>, Jan 2022
 */

import 'dart:core' as core show StackTrace;
import 'dart:core';
import 'dart:io';

import 'package:path/path.dart';

import '../stacktrace_impl.dart';

/// Provides dart stack frame handling.
class StackTraceImpl implements core.StackTrace {
  /// You can suppress call frames from showing
  /// by specifing a non-zero value for [skipFrames]
  /// If the [workingDirectory] is provided we will output
  /// a full file path to the dart library.
  StackTraceImpl({int skipFrames = 0, String? workingDirectory})
      : _stackTrace = core.StackTrace.current,
        _skipFrames = skipFrames + 1, // always skip ourselves.
        _workingDirectory = workingDirectory;

  ///
  StackTraceImpl.fromStackTrace(
    this._stackTrace, {
    String? workingDirectory,
    int skipFrames = 0,
  })  : _skipFrames = skipFrames,
        _workingDirectory = workingDirectory {
    if (_stackTrace is StackTraceImpl) {
      _frames = List.of((_stackTrace as StackTraceImpl).frames);
    }
  }

  static final _stackTraceRegex = RegExp(r'#[0-9]+[\s]+(.+) \(([^\s]+)\)');
  static final _sourcePositionRegex = RegExp(r':(\d+)(?::(\d+))?$');
  final core.StackTrace _stackTrace;

  /// The working directory of the project (if provided)
  final String? _workingDirectory;
  final int _skipFrames;

  List<Stackframe>? _frames;

  ///
  /// Returns the name of the sourceFile at the
  /// top of the stack.
  ///
  File get sourceFile => frames[0].sourceFile;

  ///
  /// Returns the Filename for the frame at the
  /// top of the stack.
  String get sourceFilename => frames[0].sourceFilename;

  ///
  /// returns the full path for the current stackframe file
  ///
  String get sourcePath => frames[0].sourcePath;

  ///
  /// Returns the filename for the current stackframe
  ///
  int get lineNo => frames[0].lineNo;

  @override
  String toString() => formatStackTrace()!;

  /// Outputs a formatted string of the current [StackTraceImpl]
  /// showing upto [methodCount] methods in the trace.
  /// [methodCount] defaults to 30.

  String? formatStackTrace({
    bool showPath = false,
    int methodCount = 30,
    int skipFrames = 0,
  }) {
    var _skipFrames = skipFrames;
    final formatted = <String>[];
    var count = 0;

    for (final stackFrame in frames) {
      if (_skipFrames > 0) {
        _skipFrames--;
        continue;
      }
      String sourceFile;
      if (showPath) {
        sourceFile =
            join(stackFrame.pathToSourceFile, stackFrame.sourceFilename);
      } else {
        sourceFile = basename(stackFrame.sourceFilename);
      }
      final newLine =
          '$sourceFile : ${stackFrame.details} : ${stackFrame.lineNo}';

      if (_workingDirectory != null) {
        formatted.add('file:///$_workingDirectory$newLine');
      } else {
        formatted.add(newLine);
      }
      if (++count == methodCount) {
        break;
      }
    }

    if (formatted.isEmpty) {
      return null;
    } else {
      return formatted.join('\n');
    }
  }

  ///
  List<Stackframe> get frames => _frames ??= _extractFrames();

  List<Stackframe> _extractFrames() {
    final lines = _stackTrace.toString().split('\n');

    // we don't want the call to StackTrace to be on the stack.
    var skipFrames = _skipFrames;

    final stackFrames = <Stackframe>[];
    for (final line in lines) {
      if (skipFrames > 0) {
        skipFrames--;
        continue;
      }
      final match = _stackTraceRegex.matchAsPrefix(line);
      if (match == null) {
        continue;
      }

      // Strip the position from the end first. A source URI may contain
      // other colons, for example a Windows drive letter or a filename.
      final source = match.group(2)!;
      final position = _sourcePositionRegex.firstMatch(source);
      final location =
          position == null ? source : source.substring(0, position.start);
      var sourcePath = location;
      var packageName = '';
      var sourceType = FrameSourceType.other;

      if (location.startsWith('package:')) {
        sourceType = FrameSourceType.package;
        sourcePath = location.substring('package:'.length);
        // Keep the existing package-relative sourcePath representation.
        packageName = sourcePath
            .split('/')
            .firstWhere((segment) => segment.isNotEmpty, orElse: () => '');
      } else if (location.startsWith('file:')) {
        sourceType = FrameSourceType.file;
        sourcePath = _filePath(location);
      } else if (location.startsWith('dart:')) {
        sourcePath = location.substring('dart:'.length);
      }

      // the actual contents of the line (sort of)
      final details = match.group(1);

      Stackframe frame;

      /// closures don't have a sourcePath.
      sourcePath = sourcePath.replaceAll('<anonymous closure>', '()');

      frame = Stackframe(
        sourceType: sourceType,
        packageName: packageName,
        pathToSourceFile: dirname(sourcePath),
        sourceFilename: basename(sourcePath),
        lineNo: int.tryParse(position?.group(1) ?? '') ?? 0,
        column: int.tryParse(position?.group(2) ?? '') ?? 0,
        details: details,
      );
      stackFrames.add(frame);
    }
    return stackFrames;
  }

  String _filePath(String location) {
    try {
      // Handles URI escaping, Windows drives and UNC paths on Windows.
      return Uri.parse(location).toFilePath(windows: Platform.isWindows);
    } on FormatException {
      // Preserve the location for diagnostics even if it is malformed.
      return location;
      // Uri.toFilePath documents UnsupportedError for unrepresentable paths.
      // ignore: avoid_catching_errors
    } on UnsupportedError {
      return location;
    }
  }

  /// merges two stack traces. Used when handling futures and you want
  /// combine a futures stack exception with the original calls stack
  StackTraceImpl merge(core.StackTrace microTask) {
    final _microImpl = StackTraceImpl.fromStackTrace(microTask);

    final merged = StackTraceImpl.fromStackTrace(this);

    // Insert the retained frames once, preserving their order. Repeated
    // front insertion shifts the remaining trace on every iteration.
    merged.frames.insertAll(0, [
      for (final frame in _microImpl.frames)
        if (!isExcludedSource(frame)) frame,
    ]);
    return merged;
  }
}

/// returns the root path.
/// On Linux and MacOS this will be '/'
/// On Windows this will be r'C:\'. The drive letter will depend on the
/// drive of your present working directory (pwd).
String get _rootPath => rootPrefix(Directory.current.path);

List<String> _excludedSource = [
  join(_rootPath, 'flutter'),
  join(_rootPath, 'ui'),
  join(_rootPath, 'async'),
  'isolate'
];

///
bool isExcludedSource(Stackframe frame) {
  var excludeSource = false;

  final path = absolute(frame.sourcePath);
  for (final exclude in _excludedSource) {
    if (path.startsWith(exclude)) {
      excludeSource = true;
      break;
    }
  }
  return excludeSource;
}
