import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../log.dart';

/// Asks for ad consent where the law requires it (Google's UMP), and only then
/// starts the ads SDK.
///
/// Nothing here ever blocks the game. With no network the game works exactly
/// the same, just without ads until consent can be checked on a later launch.
class ConsentManager {
  ConsentManager._();
  static final ConsentManager instance = ConsentManager._();

  /// True once consent allows ads and the Mobile Ads SDK is running.
  final ValueNotifier<bool> adsReady = ValueNotifier<bool>(false);

  bool _started = false;
  bool _running = false;

  /// Call once at launch, without awaiting it from the UI.
  Future<void> start() async {
    if (_running) return;
    _running = true;
    final done = Completer<void>();
    void finish() {
      if (!done.isCompleted) done.complete();
    }

    try {
      // Refresh consent information on every launch (as Google recommends).
      ConsentInformation.instance.requestConsentInfoUpdate(
        ConsentRequestParameters(),
        () async {
          try {
            ConsentForm.loadAndShowConsentFormIfRequired((formError) async {
              if (formError != null) {
                log('[consent] form error: ${formError.errorCode}');
              }
              await _startAdsIfAllowed();
              finish();
            });
          } catch (e) {
            log('[consent] could not show form: $e');
            await _startAdsIfAllowed();
            finish();
          }
        },
        (error) async {
          // Offline or the service is unreachable. The SDK remembers the
          // previous session's choice, so ads may still be allowed.
          log('[consent] update failed: ${error.errorCode}');
          await _startAdsIfAllowed();
          finish();
        },
      );
      await done.future.timeout(const Duration(seconds: 30), onTimeout: () {});
    } catch (e) {
      log('[consent] unexpected error: $e');
      await _startAdsIfAllowed();
    } finally {
      _running = false;
    }
  }

  Future<void> _startAdsIfAllowed() async {
    if (_started) return;
    var allowed = false;
    try {
      allowed = await ConsentInformation.instance.canRequestAds();
    } catch (e) {
      log('[consent] canRequestAds failed: $e');
    }
    if (!allowed) return;
    _started = true;
    try {
      // Applied before initialising, as the plugin requires. Family-friendly
      // ads only (PG or milder).
      await MobileAds.instance.updateRequestConfiguration(
        RequestConfiguration(maxAdContentRating: MaxAdContentRating.pg),
      );
      await MobileAds.instance.initialize();
    } catch (e) {
      log('[ads] could not initialise: $e');
    }
    adsReady.value = true;
  }

  /// Whether the "Privacy options" entry must be shown in Settings.
  Future<bool> privacyOptionsRequired() async {
    try {
      return await ConsentInformation.instance
              .getPrivacyOptionsRequirementStatus() ==
          PrivacyOptionsRequirementStatus.required;
    } catch (_) {
      return false;
    }
  }

  void showPrivacyOptions() {
    ConsentForm.showPrivacyOptionsForm((formError) {
      if (formError != null) {
        log('[consent] privacy options error: ${formError.errorCode}');
      }
    });
  }
}
