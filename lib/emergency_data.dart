/// Egyptian emergency and public-service hotlines. Each item: [nameAr, nameEn, number, icon].
/// Numbers can change: verify important ones, and add your own from the Emergency screen.
class EGroup {
  final String id;
  final List<String> title;
  final String icon;
  final List<List<String>> items;
  const EGroup(this.id, this.title, this.icon, this.items);
}

const kEmergency = <EGroup>[
  EGroup('general', ['طوارئ عامة', 'General emergency'], 'siren', [
    ['الشرطة / النجدة', 'Police', '122', 'police'],
    ['الإسعاف', 'Ambulance', '123', 'ambulance'],
    ['الحماية المدنية / المطافي', 'Fire department', '180', 'fireTruck'],
    ['النجدة السياحية', 'Tourist police', '126', 'flag'],
    ['شرطة المرور', 'Traffic police', '128', 'car'],
    ['الخط الساخن لوزارة الصحة', 'Ministry of Health hotline', '105', 'cross'],
  ]),
  EGroup('utilities', ['المرافق', 'Utilities'], 'zap', [
    ['طوارئ الكهرباء', 'Electricity emergency', '121', 'zap'],
    ['طوارئ مياه الشرب', 'Water emergency', '125', 'droplet'],
    ['طوارئ الغاز الطبيعي', 'Natural gas emergency', '129', 'flame'],
  ]),
  EGroup('protect', ['حماية ومساعدة', 'Protection & support'], 'heart', [
    ['نجدة الطفل', 'Child helpline', '16000', 'baby'],
    ['المجلس القومي للمرأة', 'National Council for Women', '15115', 'users'],
    ['مكافحة الإدمان والتعاطي', 'Addiction hotline', '16023', 'pill'],
    ['شكاوى مجلس الوزراء', 'Cabinet complaints', '16528', 'megaphone'],
  ]),
  EGroup('transport', ['نقل وسفر', 'Transport & travel'], 'train', [
    ['السكة الحديد', 'Egyptian National Railways', '140', 'train'],
    ['مصر للطيران', 'EgyptAir', '19713', 'plane'],
  ]),
  EGroup('telecom', ['خدمة عملاء الاتصالات', 'Telecom support'], 'smartphone', [
    ['فودافون', 'Vodafone', '888', 'smartphone'],
    ['اتصالات', 'Etisalat', '333', 'smartphone'],
    ['أورنج', 'Orange', '110', 'smartphone'],
    ['وي', 'WE', '19777', 'smartphone'],
  ]),
  EGroup('banks', ['بنوك', 'Banks'], 'bank', [
    ['البنك الأهلي المصري', 'National Bank of Egypt', '19623', 'bank'],
    ['بنك مصر', 'Banque Misr', '19888', 'bank'],
    ['البنك التجاري الدولي CIB', 'CIB', '19666', 'bank'],
    ['QNB الأهلي', 'QNB Alahli', '19700', 'bank'],
  ]),
];
