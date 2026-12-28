# 2.4.0
- Requires Dart 2.18 or later; explicitly supports Dart 3.
- Parse package and Dart library frame positions and package names correctly (thanks to @Vermasaiyam, #1).
- Merge traces without modifying the original trace (thanks to @Vermasaiyam, #2).
- Preserve escaped file URIs, Windows and UNC paths, and source names containing colons. Handle malformed positions safely.
- Improve frame parsing and large-trace merge performance.
- Add CI on Linux, macOS and Windows using Dart 2.18.0 and 3.13.5.

# 2.3.0
- Changed default frames in format from 10 to 30

# 2.2.1
- removed rootPath from the public interface.

# 2.2.0
- upgraded dependencies.

# 2.1.0
 - upgraded to dart 2.12 and nnbd. 
 - added the file type to each stack frame.

# 2.0.2
- upgraded dependencies.

# Released 2.0.1
- frames now returns an empty list rather than null.

# Released 2.0.0
- migrated to nullsaftey

# 2.0.0
migrated to nullsaftey

# 1.0.0
release 1.0
