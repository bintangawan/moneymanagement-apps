import 'dart:ffi';
import 'dart:io';

import 'package:sqflite/sqflite.dart' as sqflite;
import 'package:sqflite_common_ffi/sqflite_ffi.dart' as ffi;
import 'package:sqlite3/open.dart';

Future<Directory> useTemporarySqlite() async {
  if (Platform.isLinux) {
    open.overrideFor(
      OperatingSystem.linux,
      () => DynamicLibrary.open('libsqlite3.so.0'),
    );
  }
  ffi.sqfliteFfiInit();
  sqflite.databaseFactory = ffi.createDatabaseFactoryFfi(noIsolate: true);
  final directory = await Directory.systemTemp.createTemp('kelola-sqlite-');
  await sqflite.databaseFactory.setDatabasesPath(directory.path);
  return directory;
}
