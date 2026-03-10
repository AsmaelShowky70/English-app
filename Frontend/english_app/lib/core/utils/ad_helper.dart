import 'package:flutter/material.dart';
import 'package:startapp_sdk/startapp.dart';

class AdHelper {
  final StartAppSdk _startAppSdk = StartAppSdk();

  static bool _isInitialized = false;

  StartAppRewardedVideoAd? _rewardedAd;
  StartAppBannerAd? _roomsBannerAd;

  bool _isLoadingRewarded = false;
  bool _isLoadingRoomsBanner = false;

  Future<void> Function()? _onRewardEarned;
  VoidCallback? _onRewardAdDismissed;

  Future<void> initialize({bool enableTestAds = false}) async {
    if (_isInitialized) return;
    if (enableTestAds) {
      await _startAppSdk.setTestAdsEnabled(true);
    }
    _isInitialized = true;
  }

  void createRewardedAd(Function onAdLoaded) {
    if (_isLoadingRewarded || _rewardedAd != null) return;

    _isLoadingRewarded = true;
    _startAppSdk
        .loadRewardedVideoAd(
          prefs: const StartAppAdPreferences(adTag: 'store_rewarded_video'),
          onAdNotDisplayed: () {
            _rewardedAd?.dispose();
            _rewardedAd = null;
            _onRewardAdDismissed?.call();
          },
          onAdHidden: () {
            _rewardedAd?.dispose();
            _rewardedAd = null;
            _onRewardAdDismissed?.call();
          },
          onVideoCompleted: () async {
            if (_onRewardEarned != null) {
              await _onRewardEarned!.call();
            }
          },
        )
        .then((ad) {
          _rewardedAd = ad;
          onAdLoaded();
        })
        .onError((error, stackTrace) {
          _rewardedAd = null;
        })
        .whenComplete(() {
          _isLoadingRewarded = false;
        });
  }

  void showRewardedAd({
    required Future<void> Function() onUserEarnedReward,
    required VoidCallback onAdDismissed,
  }) {
    final ad = _rewardedAd;
    if (ad == null) {
      onAdDismissed();
      return;
    }

    _onRewardEarned = onUserEarnedReward;
    _onRewardAdDismissed = () {
      _onRewardEarned = null;
      _onRewardAdDismissed = null;
      onAdDismissed();
    };

    ad
        .show()
        .then((shown) {
          if (!shown) {
            onAdDismissed();
          }
        })
        .onError((error, stackTrace) {
          onAdDismissed();
        });

    _rewardedAd = null;
  }

  void loadRoomsBannerAd({required VoidCallback onAdLoaded}) {
    if (_isLoadingRoomsBanner || _roomsBannerAd != null) return;

    _isLoadingRoomsBanner = true;
    _startAppSdk
        .loadBannerAd(
          StartAppBannerType.BANNER,
          prefs: const StartAppAdPreferences(adTag: 'rooms_bottom_banner'),
        )
        .then((bannerAd) {
          _roomsBannerAd = bannerAd;
          onAdLoaded();
        })
        .onError((error, stackTrace) {
          _roomsBannerAd = null;
        })
        .whenComplete(() {
          _isLoadingRoomsBanner = false;
        });
  }

  Widget buildRoomsBanner() {
    if (_roomsBannerAd == null) {
      return const SizedBox.shrink();
    }

    return StartAppBanner(_roomsBannerAd!);
  }
}
