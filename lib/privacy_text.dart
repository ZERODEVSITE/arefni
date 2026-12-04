/// Privacy policy text (also published as PRIVACY_POLICY.md and docs/privacy-policy.html).
class Sec {
  final String ar, en;
  const Sec(this.ar, this.en);
}

const kPrivacyTitle = Sec('سياسة الخصوصية', 'Privacy Policy');
const kPrivacyUpdated = Sec('آخر تحديث: ديسمبر 2026 - الإصدار 2.0.0', 'Last updated: December 2026 - Version 2.0.0');

const kPrivacy = <List<Sec>>[
  [Sec('ملخص سريع', 'Quick summary'),
   Sec('عرّفني يعمل بالكامل على جهازك ولا يرسل أي بيانات إلى أي مكان. التطبيق لا يطلب إذن الإنترنت أصلاً، ولا يحتوي على إعلانات أو أدوات تتبع أو تحليلات أو مكتبات طرف ثالث لجمع البيانات.',
       'Arefni works entirely on your device and sends no data anywhere. The app does not even request the Internet permission, and contains no ads, trackers, analytics or third-party data-collection libraries.')],
  [Sec('البيانات التي يتعامل معها التطبيق', 'Data the app handles'),
   Sec('جهات الاتصال وسجل المكالمات والرسائل النصية: تُقرأ محلياً فقط لعرض اسم المتصل وتصنيف الأرقام والرسائل. لا تُرفع ولا تُشارك.\nقوائم الحظر والسبام والقائمة البيضاء والملاحظات وأرقام الطوارئ المضافة: تُخزَّن في قاعدة بيانات محلية على جهازك.\nتسجيلات المكالمات: تُحفظ في مجلد خاص بالتطبيق على جهازك فقط، وتحذفها أنت متى شئت.\nالإعدادات والتخصيصات: تُحفظ محلياً.',
       'Contacts, call log and SMS: read locally only to show caller names and classify numbers and messages. They are never uploaded or shared.\nBlock / spam / allow lists, notes and custom emergency numbers: stored in a local database on your device.\nCall recordings: saved in an app-private folder on your device only, and you can delete them at any time.\nSettings and customizations: stored locally.')],
  [Sec('الأذونات ولماذا نطلبها', 'Permissions and why'),
   Sec('جهات الاتصال: لعرض أسماء المتصلين. سجل المكالمات: لعرض السجل والإحصائيات. الهاتف والرد على المكالمات: لإجراء المكالمات واستقبالها وإدارتها. الميكروفون: لتسجيل المكالمات إذا فعّلت الميزة. الرسائل: لقراءة وإرسال واستقبال الرسائل النصية وتصنيفها. الإشعارات وشاشة المكالمة الكاملة: لإظهار المكالمة الواردة. تجاهل تحسين البطارية: لضمان عمل الحظر في الخلفية. كل إذن يمكنك سحبه في أي وقت من إعدادات أندرويد.',
       'Contacts: to show caller names. Call log: for history and statistics. Phone / answer calls: to place, receive and manage calls. Microphone: to record calls if you enable it. SMS: to read, send, receive and classify messages. Notifications and full-screen intent: to show incoming calls. Battery optimization exemption: so blocking keeps working in the background. You can revoke any permission at any time in Android settings.')],
  [Sec('تسجيل المكالمات والمسؤولية القانونية', 'Call recording and legal responsibility'),
   Sec('قوانين تسجيل المكالمات تختلف من بلد لآخر. أنت المسؤول عن الحصول على موافقة الطرف الآخر متى كان ذلك مطلوباً قانوناً. قد يمنع أندرويد أو الشركة المصنّعة تسجيل صوت الطرف الآخر على بعض الأجهزة.',
       'Call-recording laws differ between countries. You are responsible for obtaining the other party\'s consent where required by law. Android or the device maker may prevent recording the other side of the call on some devices.')],
  [Sec('التطبيق الافتراضي للهاتف والرسائل', 'Default phone and SMS app'),
   Sec('عند تعيين عرّفني كتطبيق الهاتف أو الرسائل الافتراضي، يتعامل مع المكالمات والرسائل بدلاً من التطبيق الأصلي، وتبقى كل البيانات على جهازك. يمكنك العودة للتطبيق الأصلي من إعدادات التطبيقات الافتراضية في أندرويد.',
       'When you set Arefni as your default phone or SMS app, it handles calls and messages instead of the stock app, and all data stays on your device. You can switch back from Android\'s default apps settings.')],
  [Sec('النسخ الاحتياطي والمشاركة', 'Backup and sharing'),
   Sec('النسخ الاحتياطي يدوي بالكامل: تصدير ملف أو نسخ نص للحافظة. لا يوجد رفع تلقائي. أي مشاركة تقوم بها بنفسك.',
       'Backups are fully manual: export a file or copy text to the clipboard. There is no automatic upload. Any sharing is done by you.')],
  [Sec('الأطفال', 'Children'),
   Sec('التطبيق لا يجمع بيانات من أي شخص، بما في ذلك الأطفال.', 'The app does not collect data from anyone, including children.')],
  [Sec('حذف البيانات', 'Deleting your data'),
   Sec('يمكنك حذف كل بياناتك بمسح بيانات التطبيق من إعدادات أندرويد أو بإلغاء تثبيته. تسجيلات المكالمات تُحذف من شاشة التسجيلات.',
       'You can delete all your data by clearing the app data in Android settings or uninstalling the app. Call recordings can be deleted from the Recordings screen.')],
  [Sec('التغييرات على هذه السياسة', 'Changes to this policy'),
   Sec('إذا تغيّرت هذه السياسة سنحدّث هذه الصفحة وتاريخ آخر تحديث مع إصدار جديد من التطبيق.',
       'If this policy changes, we will update this page and the date above with a new app release.')],
  [Sec('تواصل معنا', 'Contact'),
   Sec('المطوّر: Zero Dev - zerodev.site', 'Developer: Zero Dev - zerodev.site')],
];
