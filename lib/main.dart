import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'screens/home.dart';
import 'screens/incall.dart';
import 'store.dart';
import 'ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final incall = ui.PlatformDispatcher.instance.defaultRouteName == '/incall';
  await Store.init(light: incall);
  runApp(ArefniApp(incall: incall));
}

class ArefniApp extends StatelessWidget {
  final bool incall;
  const ArefniApp({super.key, this.incall = false});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Store.settings,
        builder: (context, _) => MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Arefni',
          locale: Locale(Store.settings.lang),
          supportedLocales: const [Locale('ar'), Locale('en')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: buildTheme(),
          builder: (c, child) => MediaQuery(
            data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(Store.settings.i('textScale') / 100)),
            child: GlassBg(child: child!),
          ),
          home: incall ? const InCallPage() : Home(key: ValueKey(Store.settings.uiSig)),
        ),
      );
}
