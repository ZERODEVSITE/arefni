import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'phone_info.dart';

const permNames = <String, List<String>>{
  'perm_contacts': ['android.permission.READ_CONTACTS', 'android.permission.WRITE_CONTACTS'],
  'perm_calllog': ['android.permission.READ_CALL_LOG', 'android.permission.WRITE_CALL_LOG'],
  'perm_phone': ['android.permission.READ_PHONE_STATE', 'android.permission.READ_PHONE_NUMBERS', 'android.permission.CALL_PHONE', 'android.permission.ANSWER_PHONE_CALLS'],
  'perm_mic': ['android.permission.RECORD_AUDIO'],
  'perm_sms': ['android.permission.READ_SMS', 'android.permission.SEND_SMS', 'android.permission.RECEIVE_SMS'],
  'perm_notif': ['android.permission.POST_NOTIFICATIONS'],
  'perm_bt': ['android.permission.BLUETOOTH_CONNECT'],
};
final allPerms = permNames.values.expand((e) => e).toList();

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

  static void listen(Future<dynamic> Function(MethodCall) h) => _c.setMethodCallHandler(h);
}

class Settings extends ChangeNotifier {
  late SharedPreferences _p;
  static const defs = <String, Object>{
    'lang': 'ar', 'onboarded': false,
    // protection
    'hidden': false, 'notContacts': false, 'foreign': false, 'spamBlock': true, 'service': false, 'notifyBlocked': true,
    // do not disturb
    'dnd': false, 'dndContacts': true, 'dndStarred': true, 'dndRepeat': true, 'dndMode': 'reject',
    'dndStart': 1380, 'dndEnd': 420, 'dndDays': 127, 'dndUntil': 0,
    // recording
    'record': false, 'recordMode': 'all', 'recordSource': 'comm',
    // look & behaviour
    'glass': 50, 'blur': 14, 'iconStyle': 1, 'textScale': 100, 'haptics': true, 'keyTone': true,
    'showChips': true, 'compact': false,
    'tabs': 'home,dialer,recents,messages,shield',
    'tilesOrder': 'dialer,recents,messages,contacts,shield,emergency,recordings,stats,backup,perms,customize,settings,privacy,iconLib',
    'tilesHidden': '',
  };
  Future<void> init() async => _p = await SharedPreferences.getInstance();
  T get<T>(String k) => (_p.get(k) ?? defs[k]) as T;
  bool b(String k) => get<bool>(k);
  int i(String k) => get<int>(k);
  String s(String k) => get<String>(k);
  String get lang => s('lang');
  List<String> list(String k) => s(k).split(',').where((e) => e.isNotEmpty).toList();
  String get uiSig => '$lang|${i('glass')}|${i('blur')}|${i('iconStyle')}|${i('textScale')}|${b('compact')}|${s('tabs')}|${b('showChips')}';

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

  Future<void> reset(Iterable<String> keys) async {
    for (final k in keys) {
      await _p.remove(k);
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
  static final ValueNotifier<Map<String, dynamic>> roles = ValueNotifier({});
  static final ValueNotifier<Map<String, String>?> intent = ValueNotifier(null);
  static final ValueNotifier<String> dialNumber = ValueNotifier('');

  static Future<void> init({bool light = false}) async {
    await settings.init();
    if (light) return;
    final dir = await getDatabasesPath();
    db = await openDatabase('$dir/arefni.db', version: 1, onCreate: (d, v) async {
      await d.execute('CREATE TABLE e(id INTEGER PRIMARY KEY AUTOINCREMENT, kind TEXT, number TEXT, label TEXT, ts INTEGER, UNIQUE(kind,number))');
    });
    Native.listen((c) async {
      if (c.method == 'intent') {
        intent.value = Map<String, String>.from(c.arguments as Map);
      }
      return null;
    });
    await sync();
  }

  static String smsKey(String a) => RegExp(r'[A-Za-z\u0600-\u06FF]').hasMatch(a) ? a.trim().toLowerCase() : norm(a);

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

  static Future<Set<String>> keys(String kind) async => (await entries(kind)).map((e) => e['number'] as String).toSet();

  static Future<void> loadContacts() async {
    final l = await Native.list('contacts');
    names.clear();
    for (final c in l) {
      final n = norm(c['number'] as String?);
      if (n.isNotEmpty) names[n] = c['name'] as String? ?? '';
    }
    rev.value++;
  }

  static Future<void> refreshRoles() async {
    final r = await Native.call<Map<dynamic, dynamic>>('roleStatus');
    if (r != null) roles.value = Map<String, dynamic>.from(r);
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
      'service': s.b('service'), 'notifyBlocked': s.b('notifyBlocked'),
      'dnd': s.b('dnd'), 'dndContacts': s.b('dndContacts'), 'dndStarred': s.b('dndStarred'), 'dndRepeat': s.b('dndRepeat'),
      'dndMode': s.s('dndMode'), 'dndStart': s.i('dndStart'), 'dndEnd': s.i('dndEnd'), 'dndDays': s.i('dndDays'), 'dndUntil': s.i('dndUntil'),
      'record': s.b('record'), 'recordMode': s.s('recordMode'), 'recordSource': s.s('recordSource'), 'lang': s.lang,
    };
    await Native.call('syncRules', jsonEncode(m));
  }

  static Future<String> exportJson() async {
    final all = await db.query('e');
    final s = <String, Object>{};
    for (final k in Settings.defs.keys) {
      if (k != 'onboarded' && k != 'dndUntil') s[k] = settings.get<Object>(k);
    }
    return jsonEncode({'app': 'arefni', 'v': 2, 'entries': all.map((e) => {'kind': e['kind'], 'number': e['number'], 'label': e['label']}).toList(), 'settings': s});
  }

  static Future<bool> importJson(String text) async {
    try {
      final j = jsonDecode(text) as Map<String, dynamic>;
      if (j['app'] != 'arefni') return false;
      for (final e in (j['entries'] as List)) {
        await db.insert('e', {'kind': e['kind'], 'number': e['number'], 'label': e['label'] ?? '', 'ts': DateTime.now().millisecondsSinceEpoch},
            conflictAlgorithm: ConflictAlgorithm.replace);
      }
      final st = j['settings'];
      if (st is Map) {
        for (final en in st.entries) {
          if (Settings.defs.containsKey(en.key) && en.value != null) await settings.set(en.key as String, en.value as Object);
        }
      }
      rev.value++;
      await sync();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Bulk add numbers (one per line or separated by comma/space) to a list kind.
  static Future<int> bulkAdd(String kind, String text) async {
    var n = 0;
    for (final part in text.split(RegExp(r'[\s,;]+'))) {
      final d = kind == 'prefix' ? digits(part) : norm(part);
      if (d.length >= (kind == 'prefix' ? 2 : 3)) {
        await db.insert('e', {'kind': kind, 'number': d, 'label': '', 'ts': DateTime.now().millisecondsSinceEpoch}, conflictAlgorithm: ConflictAlgorithm.replace);
        n++;
      }
    }
    rev.value++;
    await sync();
    return n;
  }
}

Future<String> clipText() async => (await Clipboard.getData('text/plain'))?.text ?? '';
