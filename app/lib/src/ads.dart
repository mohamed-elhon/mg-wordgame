import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// AdMob settings.
///
/// Debug builds use Google's official test ad units so trying the app in
/// development never creates real clicks; release builds use the real units.
class AdConfig {
  AdConfig._();

  /// AdMob App ID — kept in sync with AndroidManifest.xml.
  static const String appId = 'ca-app-pub-7550268432874417~7218607786';

  static const String _testBanner = 'ca-app-pub-3940256099942544/6300978111';
  static const String _testInterstitial = 'ca-app-pub-3940256099942544/1033173712';

  static const String _realBanner = 'ca-app-pub-7550268432874417/5164812590';
  static const String _realInterstitial = 'ca-app-pub-7550268432874417/8645726752';

  static String get bannerUnitId => kDebugMode ? _testBanner : _realBanner;

  static String get interstitialUnitId =>
      kDebugMode ? _testInterstitial : _realInterstitial;
}

Future<void>? _adsReady;

/// Starts the Mobile Ads SDK once. Never throws: the game works without ads.
Future<void> initAds() {
  final existing = _adsReady;
  if (existing != null) return existing;
  final future = _initializeAds();
  _adsReady = future;
  return future;
}

Future<void> _initializeAds() async {
  try {
    await MobileAds.instance.initialize();
  } catch (_) {
    // Ads are optional: the game keeps working without them.
  }
}

/// A 320x50 banner pinned to the bottom of the play screen.
class GameBannerAd extends StatefulWidget {
  const GameBannerAd({super.key});

  @override
  State<GameBannerAd> createState() => _GameBannerAdState();
}

class _GameBannerAdState extends State<GameBannerAd> {
  BannerAd? _banner;
  int _attempts = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (_banner != null || _attempts >= 3) return;
    _attempts++;
    await initAds();
    if (!mounted) return;
    final ad = BannerAd(
      adUnitId: AdConfig.bannerUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (!mounted) {
            ad.dispose();
            return;
          }
          setState(() => _banner = ad as BannerAd);
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          // Retry a little later, a couple of times at most.
          Future<void>.delayed(const Duration(seconds: 20), () {
            if (mounted) _load();
          });
        },
      ),
    );
    ad.load();
  }

  @override
  void dispose() {
    _banner?.dispose();
    _banner = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final banner = _banner;
    if (banner == null) return const SizedBox.shrink();
    return SizedBox(
      width: double.infinity,
      child: Center(
        child: SizedBox(
          width: banner.size.width.toDouble(),
          height: banner.size.height.toDouble(),
          child: AdWidget(ad: banner),
        ),
      ),
    );
  }
}

/// Interstitial after a finished round, capped at most once every two rounds
/// and never more often than once every 40 seconds.
class InterstitialAdManager {
  InterstitialAdManager._();

  static final InterstitialAdManager instance = InterstitialAdManager._();

  static const int minRoundsBetween = 2;
  static const Duration minInterval = Duration(seconds: 40);

  InterstitialAd? _ad;
  bool _loading = false;
  int _roundsSinceLastShow = 0;
  DateTime? _lastShownAt;

  /// Call once for every round that just ended (win or lose).
  void onRoundFinished() {
    _roundsSinceLastShow++;
    unawaited(preload());
  }

  /// Loads the next interstitial in the background if none is ready.
  Future<void> preload() async {
    if (_ad != null || _loading) return;
    _loading = true;
    await initAds();
    InterstitialAd.load(
      adUnitId: AdConfig.interstitialUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _ad = ad;
          _loading = false;
        },
        onAdFailedToLoad: (error) {
          _ad = null;
          _loading = false;
        },
      ),
    );
  }

  bool get canShow {
    if (_ad == null) return false;
    if (_roundsSinceLastShow < minRoundsBetween) return false;
    final last = _lastShownAt;
    if (last != null && DateTime.now().difference(last) < minInterval) {
      return false;
    }
    return true;
  }

  /// Shows the interstitial only when the cap allows it.
  Future<void> showIfAllowed() async {
    if (!canShow) {
      unawaited(preload());
      return;
    }
    final ad = _ad!;
    _ad = null;
    _roundsSinceLastShow = 0;
    _lastShownAt = DateTime.now();

    var finished = false;
    void finish() {
      if (finished) return;
      finished = true;
      ad.dispose();
      unawaited(preload());
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) => finish(),
      onAdFailedToShowFullScreenContent: (ad, error) => finish(),
    );
    try {
      await ad.show();
    } catch (_) {
      finish();
    }
  }
}
