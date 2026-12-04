import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'phone_info.dart';

const allPerms = <String>[
  'android.permission.READ_CONTACTS',
  'android.permission.WRITE_CONTACTS',
  'android.permission.READ_CALL_LOG',
  'android.permission.WRITE_CALL_LOG',
  'android.permission.READ_PHONE_STATE',
  'android.permission.READ_PHONE_NUMBERS',
  'android.permission.CALL_PHONE',
  'android.permission.ANSWER_PHONE_CALLS',
  'android.permission.RECORD_AUDIO',
  'android.permission.READ_SMS',
  'android.permission.RECEIVE_SMS',
  'android.permission.BLUETOOTH_CONNECT',
  'android.permission.POST_NOTIFICATIONS',
];

class Native {
  static const _c = MethodChannel('site.zerodev.arefni/native');
  static Future<T?> call<T>(String m, [dynamic a]) async {
    try {
      return await _c.invokeMethod<T>(m, a);
    } catch (e) {
      debugPrint('native $m: $e');
      return null;
    }
  }

  static Future<List<Map<String, dynamic>>> list(String m, [dynamic a]) async {
    final r = await call<List<dynamic>>(m, a);
    return (r ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  static Future<bool> perms(List<String> p) async => (await call<bool>('requestPermissions', {'perms': p})) ?? false;
  static Future<void> dial(String n) async {
    await perms(['android.permission.CALL_PHONE']);
    await call('placeCall', n);
  }
}

class Settings extends ChangeNotifier {
  late SharedPreferences _p;
  static const defs = <String, Object>{
    'lang': 'ar', 'hidden': false, 'notContacts': false, 'foreign': false, 'spamBlock': true,
    'dnd': false, 'dndContacts': true, 'record': false, 'dndStart': 1380, 'dndEnd': 420, 'onboarded': false,
  };
  Future<void> init() async => _p = await SharedPreferences.getInstance();
  T get<T>(String k) => (_p.get(k) ?? defs[k]) as T;
  bool b(String k) => get<bool>(k);
  int i(String k) => get<int>(k);
  String get lang => get<String>('lang');
  Future<void> set(String k, Object v) async {
    if (v is bool) {
      await _p.setBool(k, v);
    } else if (v is int) {
      await _p.setInt(k, v);
    } else {
      await _p.setString(k, v as String);
    }
    notifyListeners();
    Store.sync();
  }
}

class Store {
  static final settings = Settings();
  static late Database db;
  static final Map<String, String> names = {}; // normalized number -> contact name
  static final ValueNotifier<int> rev = ValueNotifier(0); // bumps when lists change

  static Future<void> init() async {
    await settings.init();
    final dir = await getDatabasesPath();
    db = await openDatabase('$dir/arefni.db', version: 1, onCreate: (d, v) async {
      await d.execute('CREATE TABLE e(id INTEGER PRIMARY KEY AUTOINCREMENT, kind TEXT, number TEXT, label TEXT, ts INTEGER, UNIQUE(kind,number))');
    });
    await sync();
  }

  static Future<List<Map<String, dynamic>>> entries(String kind) =>
      db.query('e', where: 'kind=?', whereArgs: [kind], orderBy: 'ts DESC');

  static Future<void> put(String kind, String number, [String label = '']) async {
    await db.insert('e', {'kind': kind, 'number': number, 'label': label, 'ts': DateTime.now().millisecondsSinceEpoch},
        conflictAlgorithm: ConflictAlgorithm.replace);
    rev.value++;
    await sync();
  }

  static Future<void> del(String kind, String number) async {
    await db.delete('e', where: 'kind=? AND number=?', whereArgs: [kind, number]);
    rev.value++;
    await sync();
  }

  static Future<String?> label(String kind, String number) async {
    final r = await db.query('e', where: 'kind=? AND number=?', whereArgs: [kind, number], limit: 1);
    return r.isEmpty ? null : r.first['label'] as String?;
  }

  static Future<bool> has(String kind, String number) async => (await label(kind, number)) != null;

  static Future<void> loadContacts() async {
    final l = await Native.list('contacts');
    names.clear();
    for (final c in l) {
      final n = norm(c['number'] as String?);
      if (n.isNotEmpty) names[n] = c['name'] as String? ?? '';
    }
    rev.value++;
  }

  static String? nameOf(String number) => names[norm(number)];

  static Future<void> sync() async {
    final all = await db.query('e');
    List<String> of(String k) => all.where((e) => e['kind'] == k).map((e) => e['number'] as String).toList();
    final notes = <String, String>{};
    for (final e in all.where((e) => e['kind'] == 'note')) {
      notes[e['number'] as String] = e['label'] as String? ?? '';
    }
    final s = settings;
    final m = {
      'block': of('block'), 'prefix': of('prefix'), 'spam': of('spam'), 'white': of('white'), 'notes': notes,
      'hidden': s.b('hidden'), 'notContacts': s.b('notContacts'), 'foreign': s.b('foreign'), 'spamBlock': s.b('spamBlock'),
      'dnd': s.b('dnd'), 'dndContacts': s.b('dndContacts'), 'dndStart': s.i('dndStart'), 'dndEnd': s.i('dndEnd'),
      'record': s.b('record'), 'lang': s.lang,
    };
    await Native.call('syncRules', jsonEncode(m));
  }

  static Future<String> exportJson() async {
    final all = await db.query('e');
    final s = <String, Object>{};
    for (final k in Settings.defs.keys) {
      if (k != 'onboarded') s[k] = settings.get<Object>(k);
    }
    return jsonEncode({'app': 'arefni', 'v': 1, 'entries': all.map((e) => {'kind': e['kind'], 'number': e['number'], 'label': e['label']}).toList(), 'settings': s});
  }

  static Future<bool> importJson(String text) async {
    try {
      final j = jsonDecode(text) as Map<String, dynamic>;
      if (j['app'] != 'arefni') return false;
      for (final e in (j['entries'] as List)) {
        await db.insert('e', {'kind': e['kind'], 'number': e['number'], 'label': e['label'] ?? '', 'ts': DateTime.now().millisecondsSinceEpoch},
            conflictAlgorithm: ConflictAlgorithm.replace);
      }
      rev.value++;
      await sync();
      return true;
    } catch (_) {
      return false;
    }
  }
}

Future<String> clipText() async => (await Clipboard.getData('text/plain'))?.text ?? '';
