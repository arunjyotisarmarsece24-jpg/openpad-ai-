import 'package:flutter/material.dart';

/// Ethical, non-intrusive AdMob wrapper so the app remains 100% free for all users.
///
/// Replace this placeholder widget with `BannerAd` + `AdWidget` from
/// `google_mobile_ads` once you add your AdMob App IDs.
class AdService {
  // Official Google AdMob test unit IDs (safe during development).
  static const String androidBannerTestId =
      'ca-app-pub-3940256099942544/6300978111';
  static const String iosBannerTestId =
      'ca-app-pub-3940256099942544/2934735716';
  static const String androidRewardedTestId =
      'ca-app-pub-3940256099942544/5224354917';
  static const String iosRewardedTestId =
      'ca-app-pub-3940256099942544/1712485313';
}

/// A compact, dismissible banner slot placed away from the active writing area.
class AdBannerSlot extends StatelessWidget {
  const AdBannerSlot({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 50,
      width: double.infinity,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        border: Border(
          top: BorderSide(color: Theme.of(context).dividerColor),
        ),
      ),
      alignment: Alignment.center,
      child: Text(
        'AdMob Banner Slot (100% Free App • No Paywalls)',
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
      ),
    );
  }
}
