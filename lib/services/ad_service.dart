import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'settings_service.dart';

/// AdMob configuration.
///
/// IDs are injected via --dart-define-from-file=secrets.json. When absent they
/// fall back to Google's official **test** ad units, so development never serves
/// real ads (which would violate AdMob policy and risk a ban). Ad unit IDs are
/// NOT secrets — they are public by design.
class AdConfig {
  // Google official test ad unit IDs.
  static const _testBanner = 'ca-app-pub-3940256099942544/6300978111';
  static const _testInterstitial = 'ca-app-pub-3940256099942544/1033173712';

  static const String bannerId = String.fromEnvironment(
    'ADMOB_BANNER_ANDROID',
    defaultValue: _testBanner,
  );

  static const String interstitialId = String.fromEnvironment(
    'ADMOB_INTERSTITIAL_ANDROID',
    defaultValue: _testInterstitial,
  );

  /// True when real (non-test) IDs are configured.
  static bool get usingTestAds =>
      bannerId == _testBanner || interstitialId == _testInterstitial;

  /// Ads are only supported on mobile in this app.
  static bool get supported => Platform.isAndroid || Platform.isIOS;

  /// Devices that always receive Google's "real-looking" *test* ads even
  /// when real ad unit IDs are configured. CRITICAL: tapping real ads from
  /// a non-test device is the fastest way to get the AdMob account
  /// flagged for invalid traffic.
  /// Add new device IDs from the logcat hint line
  /// `Use RequestConfiguration.Builder().setTestDeviceIds(...)`.
  static const List<String> testDeviceIds = [
    '0CF5987F044F7A840E0D1377A54E4166', // Owner's Xiaomi 23076RN4BI
  ];
}

/// Initialise the Mobile Ads SDK once at startup. Safe to call on any platform.
class AdService {
  static bool _initialized = false;

  static Future<void> init() async {
    if (_initialized || !AdConfig.supported) return;
    // Register test devices BEFORE initialize() so the very first ad
    // request is treated as test traffic.
    await MobileAds.instance.updateRequestConfiguration(
      RequestConfiguration(testDeviceIds: AdConfig.testDeviceIds),
    );
    await MobileAds.instance.initialize();
    _initialized = true;
  }
}

/// A self-contained banner ad. Renders nothing (zero height) until the ad loads
/// or if ads are unsupported, so it never leaves an empty gap or breaks layout.
class BannerAdWidget extends StatefulWidget {
  const BannerAdWidget({super.key});

  @override
  State<BannerAdWidget> createState() => _BannerAdWidgetState();
}

class _BannerAdWidgetState extends State<BannerAdWidget> {
  BannerAd? _ad;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    if (AdConfig.supported) _load();
  }

  void _load() {
    final ad = BannerAd(
      adUnitId: AdConfig.bannerId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, _) => ad.dispose(),
      ),
    );
    _ad = ad;
    ad.load();
  }

  @override
  void dispose() {
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: SettingsService.hideAds,
      builder: (_, hidden, __) {
        if (hidden || !_loaded || _ad == null) {
          return const SizedBox.shrink();
        }
        return SizedBox(
          width: _ad!.size.width.toDouble(),
          height: _ad!.size.height.toDouble(),
          child: AdWidget(ad: _ad!),
        );
      },
    );
  }
}

/// Frequency-capped interstitial shown on Share/Save.
///
/// Cap: shown at most once per [_minInterval], and only every [_everyN] eligible
/// actions — so older users aren't bombarded with full-screen ads. Preloads the
/// next ad after each show for instant display.
class InterstitialAdService {
  InterstitialAdService._();
  static final instance = InterstitialAdService._();

  static const _everyN = 2; // show on every 2nd qualifying action
  static const _minInterval = Duration(seconds: 60);

  InterstitialAd? _ad;
  bool _loading = false;
  int _actionCount = 0;
  DateTime? _lastShown;

  void preload() {
    if (!AdConfig.supported || _ad != null || _loading) return;
    _loading = true;
    InterstitialAd.load(
      adUnitId: AdConfig.interstitialId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _ad = ad;
          _loading = false;
        },
        onAdFailedToLoad: (_) {
          _ad = null;
          _loading = false;
        },
      ),
    );
  }

  bool get _capAllows {
    _actionCount++;
    if (_actionCount % _everyN != 0) return false;
    if (_lastShown != null &&
        DateTime.now().difference(_lastShown!) < _minInterval) {
      return false;
    }
    return true;
  }

  /// Shows an interstitial if one is ready and the frequency cap allows.
  /// Always calls [onDone] afterwards (whether or not an ad was shown), so the
  /// caller can proceed with its action (share/save) uninterrupted.
  Future<void> maybeShow({required VoidCallback onDone}) async {
    if (!AdConfig.supported || _ad == null || !_capAllows) {
      onDone();
      preload();
      return;
    }
    final ad = _ad!;
    _ad = null;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        _lastShown = DateTime.now();
        preload();
        onDone();
      },
      onAdFailedToShowFullScreenContent: (ad, _) {
        ad.dispose();
        preload();
        onDone();
      },
    );
    await ad.show();
  }
}
