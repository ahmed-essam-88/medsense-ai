import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Local SQLite database, one file per signed-in user.
class Db {
  final Database d;
  final String path;
  Db(this.d, this.path);

  static Future<Db> open(String uid) async {
    final dir = await getDatabasesPath();
    final path = p.join(dir, 'medsense_$uid.db');
    final d = await openDatabase(path, version: 1, onCreate: (db, v) async {
      await db.execute('''CREATE TABLE records(id INTEGER PRIMARY KEY AUTOINCREMENT, type TEXT NOT NULL,
        v1 REAL, v2 REAL, unit TEXT, at INTEGER NOT NULL, note TEXT, source TEXT, confirmed INTEGER DEFAULT 1)''');
      await db.execute('''CREATE TABLE meds(id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL,
        instructions TEXT, times TEXT, start INTEGER, end INTEGER, notes TEXT, remind INTEGER DEFAULT 1)''');
      await db.execute('''CREATE TABLE med_log(id INTEGER PRIMARY KEY AUTOINCREMENT, med_id INTEGER, day TEXT,
        time TEXT, status TEXT, at INTEGER)''');
      await db.execute('''CREATE TABLE appts(id INTEGER PRIMARY KEY AUTOINCREMENT, doctor TEXT, specialty TEXT,
        at INTEGER NOT NULL, location TEXT, notes TEXT, questions TEXT, remind_min INTEGER DEFAULT 60, done INTEGER DEFAULT 0)''');
      await db.execute('''CREATE TABLE reports(id INTEGER PRIMARY KEY AUTOINCREMENT, title TEXT, date INTEGER,
        source TEXT, created INTEGER, raw TEXT)''');
      await db.execute('''CREATE TABLE measures(id INTEGER PRIMARY KEY AUTOINCREMENT, report_id INTEGER, name TEXT,
        value REAL, unit TEXT, ref_low REAL, ref_high REAL, ref_text TEXT, confidence REAL, confirmed INTEGER DEFAULT 0)''');
      await db.execute('CREATE TABLE kv(k TEXT PRIMARY KEY, v TEXT)');
      await db.execute('CREATE TABLE chats(id INTEGER PRIMARY KEY AUTOINCREMENT, title TEXT, created INTEGER)');
      await db.execute('CREATE TABLE msgs(id INTEGER PRIMARY KEY AUTOINCREMENT, chat_id INTEGER, role TEXT, text TEXT, at INTEGER)');
    });
    return Db(d, path);
  }

  Future<int> insert(String t, Map<String, Object?> m) => d.insert(t, m);
  Future<int> update(String t, Map<String, Object?> m, int id) => d.update(t, m, where: 'id=?', whereArgs: [id]);
  Future<int> delete(String t, int id) => d.delete(t, where: 'id=?', whereArgs: [id]);
  Future<List<Map<String, Object?>>> all(String t, {String? where, List<Object?>? args, String? order, int? limit}) =>
      d.query(t, where: where, whereArgs: args, orderBy: order, limit: limit);

  Future<String?> getKv(String k) async {
    final r = await d.query('kv', where: 'k=?', whereArgs: [k]);
    return r.isEmpty ? null : r.first['v'] as String?;
  }

  Future<void> setKv(String k, String v) => d.insert('kv', {'k': k, 'v': v}, conflictAlgorithm: ConflictAlgorithm.replace);

  Future<Map<String, int>> counts() async {
    final out = <String, int>{};
    for (final t in ['records', 'meds', 'appts', 'reports', 'measures', 'chats']) {
      out[t] = Sqflite.firstIntValue(await d.rawQuery('SELECT COUNT(*) FROM $t')) ?? 0;
    }
    return out;
  }

  Future<String> exportJson() async {
    final out = <String, Object?>{'exported_at': DateTime.now().toIso8601String(), 'app': 'MedSense AI'};
    for (final t in ['records', 'meds', 'med_log', 'appts', 'reports', 'measures', 'kv']) {
      out[t] = await d.query(t);
    }
    return const JsonEncoder.withIndent('  ').convert(out);
  }

  Future<void> wipe() async {
    for (final t in ['records', 'meds', 'med_log', 'appts', 'reports', 'measures', 'kv', 'chats', 'msgs']) {
      await d.delete(t);
    }
  }

  Future<void> closeAndDelete() async {
    await d.close();
    await deleteDatabase(path);
  }
}

class DbHolder extends Notifier<Db?> {
  @override
  Db? build() => null;
  void set(Db? v) => state = v;
}

final dbProvider = NotifierProvider<DbHolder, Db?>(DbHolder.new);

/// Bumps when any data changes so screens reload.
class Tick extends Notifier<int> {
  @override
  int build() => 0;
  void bump() => state++;
}

final tickProvider = NotifierProvider<Tick, int>(Tick.new);
