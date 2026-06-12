import 'package:drift/native.dart';
import 'package:slumber_cult/data/database.dart';

/// In-memory database for tests. sqlite3 3.x provisions its native library
/// through Dart native assets, so no per-platform setup is needed.
AppDatabase openTestDb() => AppDatabase.forTesting(NativeDatabase.memory());
