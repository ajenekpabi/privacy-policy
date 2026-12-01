import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../log.dart';
import 'consent_manager.dart';

/// Ad unit IDs.
///
/// Debug builds ALWAYS use Google's test ads, so you can never click your own
/// live ads while developing. Release builds use the real IDs below once you
/// have pasted them in; until then they fall back to test ads (which earn
/// nothing), so a half-configured build can't misbehave.
class AdIds {
  // TODO(release): paste your real AdMob ad unit IDs (ca-app-pub-XXXX/YYYY).
  static const String _realBanner = 'YOUR_REAL_BANNER_UNIT_ID';
  static const String _realInterstitial = 'YOUR_REAL_INTERSTITIAL_UNIT_ID';
  static const String _realRewarded = 'YOUR_REAL_REWARDED_UNIT_ID';

  static const String _testBanner = 'ca-app-pub-3940256099942544/6300978111';
  static const String _testInterstitial =
      'ca-app-pub-3940256099942544/1033173712';
  static const String _testRewarded = 'ca-app-pub-3940256099942544/5224354917';

  static String _pick(String real, String test) {
    if (!kReleaseMode) return test;
    if (real.startsWith('ca-app-pub-')) return real;
    log('[ads] real ad unit ID not set, using a test ad');
    return test;
  }

  static String get banner => _pick(_realBanner, _testBanner);
  static String get interstitial => _pick(_realInterstitial, _testInterstitial);
  static String get rewarded => _pick(_realRewarded, _testRewarded);
}

class AdManager {
  AdManager._() {
    // Ads are only requested once consent has been dealt with.
    ConsentManager.instance.adsReady.addListener(() {
      if (_ready) {
        loadInterstitial();
        loadRewarded();
      }
    });
  }
  static final AdManager instance = AdManager._();

  bool get _ready => ConsentManager.instance.adsReady.value;

  /// The first levels are ad-free: let people fall in love with the game first.
  static const int firstAdLevel = 4;

  /// Show an interstitial after every N completed levels...
  static const int levelsPerInterstitial = 3;

  /// ...but never more often than this.
  static const Duration minGap = Duration(seconds: 90);

  InterstitialAd? _ad;
  bool _loading = false;
  int _levelsCompleted = 0;
  DateTime _lastShown = DateTime.fromMillisecondsSinceEpoch(0);

  void loadInterstitial() {
    if (!_ready || _ad != null || _loading) return;
    _loading = true;
    InterstitialAd.load(
      adUnitId: AdIds.interstitial,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _ad = ad;
          _loading = false;
        },
        onAdFailedToLoad: (error) {
          _ad = null;
          _loading = false;
          // Retry later; avoids hammering the ad server (and works offline).
          Future.delayed(const Duration(seconds: 30), loadInterstitial);
        },
      ),
    );
  }

  // ---- Rewarded videos (extra bottle, free hint, double coins, shop coins) ----
  RewardedAd? _rewarded;
  bool _loadingRewarded = false;

  void loadRewarded() {
    if (!_ready || _rewarded != null || _loadingRewarded) return;
    _loadingRewarded = true;
    RewardedAd.load(
      adUnitId: AdIds.rewarded,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewarded = ad;
          _loadingRewarded = false;
        },
        onAdFailedToLoad: (error) {
          _rewarded = null;
          _loadingRewarded = false;
          Future.delayed(const Duration(seconds: 30), loadRewarded);
        },
      ),
    );
  }

  /// Shows a rewarded video. [onReward] runs only if the user earned the
  /// reward; [onUnavailable] runs if no ad is ready (e.g. offline);
  /// [onSkipped] runs if it was closed early.
  void showRewarded({
    required VoidCallback onReward,
    required VoidCallback onUnavailable,
    VoidCallback? onSkipped,
  }) {
    final ad = _rewarded;
    if (ad == null) {
      onUnavailable();
      loadRewarded();
      return;
    }
    _rewarded = null;
    var earned = false;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        _lastShown = DateTime.now(); // avoid an interstitial right after
        ad.dispose();
        loadRewarded();
        if (earned) {
          onReward();
        } else {
          onSkipped?.call();
        }
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        loadRewarded();
        onUnavailable();
      },
    );
    ad.show(onUserEarnedReward: (_, __) => earned = true);
  }

  /// Call when a normal level is finished. Runs [onDone] after the ad closes,
  /// or immediately if no ad is due or ready. The game never waits on ads:
  /// if an ad fails to appear within a few seconds, play simply continues.
  void onLevelCompleted({required int level, required VoidCallback onDone}) {
    _levelsCompleted++;
    final due =
        level >= firstAdLevel &&
        _levelsCompleted % levelsPerInterstitial == 0 &&
        DateTime.now().difference(_lastShown) >= minGap;
    final ad = _ad;
    if (!due || ad == null) {
      onDone();
      loadInterstitial();
      return;
    }
    _ad = null;

    var finished = false;
    var showed = false;
    void finish() {
      if (finished) return;
      finished = true;
      onDone();
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (_) => showed = true,
      onAdDismissedFullScreenContent: (ad) {
        _lastShown = DateTime.now();
        ad.dispose();
        loadInterstitial();
        finish();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        loadInterstitial();
        finish();
      },
    );
    // Safety net: never leave the player waiting on an ad that didn't start.
    Timer(const Duration(seconds: 4), () {
      if (!showed) finish();
    });
    ad.show();
  }
}

/// The banner at the bottom of the game screen. It stays an empty strip until
/// ads are allowed and loaded, so the layout never jumps and offline play
/// looks normal.
class BannerAdWidget extends StatefulWidget {
  const BannerAdWidget({super.key});
  @override
  State<BannerAdWidget> createState() => _BannerAdWidgetState();
}

class _BannerAdWidgetState extends State<BannerAdWidget> {
  BannerAd? _banner;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    final ready = ConsentManager.instance.adsReady;
    if (ready.value) {
      _load();
    } else {
      ready.addListener(_onReady);
    }
  }

  void _onReady() {
    if (!ConsentManager.instance.adsReady.value || _banner != null) return;
    ConsentManager.instance.adsReady.removeListener(_onReady);
    if (mounted) _load();
  }

  void _load() {
    _banner = BannerAd(
      adUnitId: AdIds.banner,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          if (mounted) setState(() => _banner = null);
        },
      ),
    )..load();
  }

  @override
  void dispose() {
    ConsentManager.instance.adsReady.removeListener(_onReady);
    _banner?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Reserve the space so the layout doesn't jump when the ad loads.
    return SizedBox(
      height: AdSize.banner.height.toDouble(),
      width: double.infinity,
      child: (_loaded && _banner != null)
          ? Center(
              child: SizedBox(
                width: AdSize.banner.width.toDouble(),
                height: AdSize.banner.height.toDouble(),
                child: AdWidget(ad: _banner!),
              ),
            )
          : const SizedBox.shrink(),
    );
  }
}
