/// Normalizes Egyptian numbers: +20 / 0020 / 20 prefixes become a leading 0.
String norm(String? n) {
  if (n == null) return '';
  var d = n.replaceAll(RegExp(r'[^0-9]'), '');
  if (d.startsWith('0020')) {
    d = '0${d.substring(4)}';
  } else if (d.startsWith('20') && d.length == 12) {
    d = '0${d.substring(2)}';
  }
  return d;
}

String digits(String n) => n.replaceAll(RegExp(r'[^0-9]'), '');

String intlDigits(String n) {
  final d = norm(n);
  return d.startsWith('0') ? '20${d.substring(1)}' : d;
}

const _ops = {
  '010': ['فودافون', 'Vodafone'],
  '011': ['اتصالات', 'Etisalat'],
  '012': ['أورنج', 'Orange'],
  '015': ['وي', 'WE'],
};

const _areas = {
  '02': ['القاهرة والجيزة', 'Cairo & Giza'],
  '03': ['الإسكندرية', 'Alexandria'],
  '013': ['القليوبية', 'Qalyubia'],
  '040': ['الغربية', 'Gharbia'],
  '045': ['البحيرة', 'Beheira'],
  '046': ['مطروح', 'Matrouh'],
  '047': ['كفر الشيخ', 'Kafr El Sheikh'],
  '048': ['المنوفية', 'Menoufia'],
  '050': ['الدقهلية', 'Dakahlia'],
  '055': ['الشرقية', 'Sharqia'],
  '057': ['دمياط', 'Damietta'],
  '062': ['السويس', 'Suez'],
  '064': ['الإسماعيلية', 'Ismailia'],
  '065': ['البحر الأحمر', 'Red Sea'],
  '066': ['بورسعيد', 'Port Said'],
  '068': ['شمال سيناء', 'North Sinai'],
  '069': ['جنوب سيناء', 'South Sinai'],
  '082': ['بني سويف', 'Beni Suef'],
  '084': ['الفيوم', 'Fayoum'],
  '086': ['المنيا', 'Minya'],
  '088': ['أسيوط', 'Asyut'],
  '092': ['الوادي الجديد', 'New Valley'],
  '093': ['سوهاج', 'Sohag'],
  '095': ['الأقصر', 'Luxor'],
  '096': ['قنا', 'Qena'],
  '097': ['أسوان', 'Aswan'],
};

class Info {
  /// hidden | mobile | landline | service | emergency | intl | unknown
  final String kind;
  final List<String>? op;
  final List<String>? area;
  const Info(this.kind, {this.op, this.area});
}

Info describe(String raw) {
  final d = norm(raw);
  if (d.isEmpty) return const Info('hidden');
  if (d.length == 11 && _ops.containsKey(d.substring(0, 3))) {
    return Info('mobile', op: _ops[d.substring(0, 3)]);
  }
  if (d.startsWith('0') && d.length >= 9 && d.length <= 10) {
    final a = (d.startsWith('02') || d.startsWith('03')) ? _areas[d.substring(0, 2)] : _areas[d.substring(0, 3)];
    return Info('landline', area: a);
  }
  if (d.length == 3) return const Info('emergency');
  if (d.length >= 4 && d.length <= 5 && d.startsWith('1')) return const Info('service');
  if (!d.startsWith('0') && d.length >= 8) return const Info('intl');
  return const Info('unknown');
}
