import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'screens/home_screen.dart';
import 'services/collection_service.dart';
import 'services/localization_service.dart';
import 'theme/luxury_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: LuxuryColors.darkBg,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  runApp(const HwtListerApp());
}

class HwtListerApp extends StatefulWidget {
  const HwtListerApp({super.key});

  @override
  State<HwtListerApp> createState() => _HwtListerAppState();
}

class _HwtListerAppState extends State<HwtListerApp> {
  final AppLocale _appLocale = AppLocale();
  final ThemeController _themeController = ThemeController();
  final CollectionService _collectionService = CollectionService();

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([_appLocale, _themeController]),
      builder: (context, _) {
        final palette = _themeController.palette;
        final themeData = _themeController.buildThemeData();

        return MaterialApp(
          title: 'HWT Lister',
          debugShowCheckedModeBanner: false,
          theme: themeData,
          darkTheme: themeData,
          themeMode: palette.isDark ? ThemeMode.dark : ThemeMode.light,
          locale: _appLocale.locale,
          supportedLocales: AppLocale.supportedMaterialLocales,
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          home: HomeScreen(
            appLocale: _appLocale,
            themeController: _themeController,
            collectionService: _collectionService,
          ),
        );
      },
    );
  }
}
