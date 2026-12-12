import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'utils/constants.dart';
import 'services/ad_service.dart';
import 'services/notification_service.dart';
import 'services/messaging_service.dart';
import 'services/locale_service.dart';
import 'services/analytics_service.dart';
import 'services/remote_config_service.dart';
import 'services/settings_service.dart';
import 'services/japa_store.dart';
import 'services/usage_reminder_service.dart';
import 'screens/splash_screen.dart';
import 'widgets/global_loader.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  // Boot order matters: crash reporting first so any later failure is captured.
  await AppLog.init();
  AppLog.event('app_opened');

  // These four don't depend on each other's results, so run them
  // concurrently instead of one-by-one — RemoteConfigService.init() alone
  // can take up to its 10s fetch timeout (see remote_config_service.dart),
  // and there's no reason the other three should wait behind it.
  await Future.wait([
    LocaleService.load(),
    SettingsService.load(),
    JapaStore.init(),
    RemoteConfigService.init(),
  ]);
  AppLog.setKey('language', LocaleService.locale.value);

  // Daily local notification (optional — wire scheduleDailyMorning() from
  // your home screen once the user opts in).
  NotificationService.init();

  // FCM broadcast subscription. Fire-and-forget — failures don't block startup.
  MessagingService.init();

  // AdMob: banner only. Japa Counter intentionally does NOT show
  // interstitials — fullscreen takeovers would break the meditative
  // flow of chanting. Monetisation is the bottom banner on every screen.
  AdService.init();

  // Idle re-engagement nudge — resets its own clock/count on every open.
  // initialize() must complete before onAppOpened() can schedule anything.
  await UsageReminderService.initialize();
  UsageReminderService.onAppOpened();

  runApp(const JapaCounterApp());
}

class JapaCounterApp extends StatelessWidget {
  const JapaCounterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: LocaleService.locale,
      builder: (context, lang, _) => MaterialApp(
        title: 'Japa Counter',
        navigatorKey: Loader.navigatorKey,
        debugShowCheckedModeBanner: false,
        locale: LocaleService.materialLocale,
        supportedLocales:
            LocaleService.supported.map((c) => Locale(c)).toList(),
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(
            seedColor: AppColors.primary,
            secondary: AppColors.secondary,
          ),
          scaffoldBackgroundColor: AppColors.background,
          fontFamily: 'Poppins',
          fontFamilyFallback: const ['NotoSans'],
          // One AppBar look across every screen: soft light background,
          // brand-primary title + icons. Screens should NOT override these
          // — keep the chrome consistent so users feel they're in the same
          // app at every step.
          appBarTheme: const AppBarTheme(
            backgroundColor: AppColors.background,
            foregroundColor: AppColors.primary,
            iconTheme: IconThemeData(color: AppColors.primary),
            actionsIconTheme: IconThemeData(color: AppColors.primary),
            elevation: 0,
            centerTitle: false,
            titleTextStyle: TextStyle(
              fontFamily: 'Poppins',
              fontFamilyFallback: ['NotoSans'],
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
              letterSpacing: 0.2,
            ),
          ),
          elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
          ),
        ),
        home: const SplashScreen(),
      ),
    );
  }
}
