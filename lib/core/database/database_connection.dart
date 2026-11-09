// Migrado a Hive. Ver lib/core/database/isar_database.dart
/*import 'package:drift/drift.dart';
import 'package:drift/web.dart';

/// Database name for IndexedDB storage
const String databaseName = 'veteproyecto_db';

/// Development mode flag
const bool isDevelopment = bool.fromEnvironment('DEVELOPMENT', defaultValue: true);

/// Creates a database connection for Flutter Web using IndexedDB.
LazyDatabase createDatabaseConnection() {
  return LazyDatabase(() async {
    if (isDevelopment) {
      print('[DatabaseConnection] Connecting to IndexedDB: $databaseName');
    }
    
    // Use WebDatabase with explicit sql.js setup
    final db = WebDatabase(
      databaseName,
      logStatements: isDevelopment,
      initializer: () async {
        // This will download sql.js from CDN on first use
        return Uint8List(0);
      },
    );
    
    if (isDevelopment) {
      print('[DatabaseConnection] Connected successfully');
    }
    
    return db;
  });
}

/// Creates a database connection for testing.
DatabaseConnection createTestDatabaseConnection() {
  return DatabaseConnection(
    WebDatabase.withStorage(
      DriftWebStorage.volatile(),
      logStatements: false,
    ),
  );
}
*/

/*
import 'package:drift/drift.dart';
import 'package:drift/web.dart';

/// Database name for IndexedDB storage
const String databaseName = 'veteproyecto_db';

/// Development mode flag
/// Set to true during development for debug logging
const bool isDevelopment = bool.fromEnvironment('DEVELOPMENT', defaultValue: true);

/// Creates a database connection for Flutter Web using IndexedDB.
///
/// Returns a [LazyDatabase] that defers connection until first query.
/// This improves app startup time.
///
/// **Note:** IndexedDB is persistent storage in the browser.
/// Data survives across browser sessions until explicitly cleared.
LazyDatabase createDatabaseConnection() {
  return LazyDatabase(() async {
    // Use WebDatabase for Flutter Web (IndexedDB backend)
    final db = WebDatabase(
      databaseName,
      logStatements: isDevelopment, // Log SQL queries in development
    );
    
    if (isDevelopment) {
      print('[DatabaseConnection] Connected to IndexedDB: $databaseName');
    }
    
    return db;
  });
}

/// Creates a database connection for testing.
///
/// Uses an in-memory database that doesn't persist data.
/// Useful for unit tests and integration tests.
DatabaseConnection createTestDatabaseConnection() {
  return DatabaseConnection(
    WebDatabase.withStorage(
      DriftWebStorage.volatile(),
      logStatements: false,
    ),
  );
}
*/