/// Egyptian emergency and public service hotlines. Each item: [nameAr, nameEn, number, icon].
/// Verify before relying on them in a real emergency; edit this file to update the list.
class EGroup {
  final List<String> title;
  final String icon;
  final List<List<String>> items;
  const EGroup(this.title, this.icon, this.items);
}

const kEmergency = <EGroup>[
  EGroup(['طوارئ عامة', 'General emergency'], 'alert', [
    ['الشرطة / النجدة', 'Police', '122', 'badge'],
    ['الإسعاف', 'Ambulance', '123', 'hospital'],
    ['الحماية المدنية / المطافي', 'Fire department', '180', 'flame'],
    ['النجدة السياحية', 'Tourist police', '126', 'flag'],
    ['شرطة المرور', 'Traffic police', '128', 'car'],
    ['الخط الساخن لوزارة الصحة', 'Ministry of Health hotline', '105', 'cross'],
  ]),
  EGroup(['المرافق', 'Utilities'], 'zap', [
    ['طوارئ الكهرباء', 'Electricity emergency', '121', 'zap'],
    ['طوارئ المياه', 'Water emergency', '125', 'droplet'],
    ['طوارئ الغاز الطبيعي', 'Natural gas emergency', '129', 'flame'],
  ]),
  EGroup(['حماية ومساعدة', 'Protection & support'], 'heart', [
    ['نجدة الطفل', 'Child helpline', '16000', 'heart'],
    ['المجلس القومي للمرأة', 'National Council for Women', '15115', 'users'],
    ['مكافحة الإدمان والتعاطي', 'Addiction hotline', '16023', 'pill'],
  ]),
  EGroup(['نقل', 'Transport'], 'train', [
    ['السكة الحديد', 'Egyptian National Railways', '140', 'train'],
  ]),
  EGroup(['خدمة عملاء الاتصالات', 'Telecom support'], 'smartphone', [
    ['فودافون', 'Vodafone', '888', 'smartphone'],
    ['اتصالات', 'Etisalat', '333', 'smartphone'],
    ['أورنج', 'Orange', '110', 'smartphone'],
    ['وي', 'WE', '19777', 'smartphone'],
  ]),
  EGroup(['بنوك', 'Banks'], 'bank', [
    ['البنك الأهلي المصري', 'National Bank of Egypt', '19623', 'bank'],
    ['بنك مصر', 'Banque Misr', '19888', 'bank'],
    ['البنك التجاري الدولي CIB', 'CIB', '19666', 'bank'],
  ]),
];
