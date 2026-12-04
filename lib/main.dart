import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'screens/home.dart';
import 'store.dart';
import 'ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Store.init();
  runApp(const ArefniApp());
}

class ArefniApp extends StatelessWidget {
  const ArefniApp({super.key});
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
          builder: (c, child) => GlassBg(child: child!),
          home: Home(key: ValueKey(Store.settings.lang)),
        ),
      );
}
