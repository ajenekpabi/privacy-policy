import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Flip to false and fill in your real AdMob unit IDs before release.
class AdIds {
  static const bool useTestAds = true;

  static const String banner =
      useTestAds ? 'ca-app-pub-3940256099942544/6300978111' : 'YOUR_REAL_BANNER_UNIT_ID';
  static const String rewarded =
      useTestAds ? 'ca-app-pub-3940256099942544/5224354917' : 'YOUR_REAL_REWARDED_UNIT_ID';
  static const String interstitial =
      useTestAds ? 'ca-app-pub-3940256099942544/1033173712' : 'YOUR_REAL_INTERSTITIAL_UNIT_ID';
}

class AdManager {
  AdManager._();
  static final AdManager instance = AdManager._();

  /// Show an interstitial after every N completed levels...
  static const int levelsPerInterstitial = 3;
  /// ...but never more often than this.
  static const Duration minGap = Duration(seconds: 60);

  InterstitialAd? _ad;
  bool _loading = false;
  int _levelsCompleted = 0;
  DateTime _lastShown = DateTime.fromMillisecondsSinceEpoch(0);

  void loadInterstitial() {
    if (_ad != null || _loading) return;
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
          // Retry later; avoids hammering the ad server.
          Future.delayed(const Duration(seconds: 30), loadInterstitial);
        },
      ),
    );
  }

  // ---- Rewarded (hints) ----
  RewardedAd? _rewarded;
  bool _loadingRewarded = false;

  void loadRewarded() {
    if (_rewarded != null || _loadingRewarded) return;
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
  /// reward; [onUnavailable] runs if no ad is ready (e.g. offline).
  void showRewarded({required VoidCallback onReward, required VoidCallback onUnavailable}) {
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
        if (earned) onReward();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        loadRewarded();
        onUnavailable();
      },
    );
    ad.show(onUserEarnedReward: (_, __) => earned = true);
  }

  /// Call when a level is finished. Runs [onDone] after the ad closes,
  /// or immediately if no ad is due/ready. The game never blocks on ads.
  void onLevelCompleted(VoidCallback onDone) {
    _levelsCompleted++;
    final due = _levelsCompleted % levelsPerInterstitial == 0 &&
        DateTime.now().difference(_lastShown) >= minGap;
    final ad = _ad;
    if (!due || ad == null) {
      onDone();
      loadInterstitial();
      return;
    }
    _ad = null;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        _lastShown = DateTime.now();
        ad.dispose();
        loadInterstitial();
        onDone();
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        loadInterstitial();
        onDone();
      },
    );
    ad.show();
  }
}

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
    _banner = BannerAd(
      adUnitId: AdIds.banner,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) => setState(() => _loaded = true),
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          if (mounted) setState(() => _banner = null);
        },
      ),
    )..load();
  }

  @override
  void dispose() {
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
          ? Center(child: SizedBox(
              width: AdSize.banner.width.toDouble(),
              height: AdSize.banner.height.toDouble(),
              child: AdWidget(ad: _banner!)))
          : const SizedBox.shrink(),
    );
  }
}
