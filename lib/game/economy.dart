// Pure Dart: coin rules in one place so they are easy to tune and test.

/// Coins every new player starts with (enough for a first hint).
const int kStartingCoins = 30;

/// Price of one hint.
const int kHintCost = 20;

/// Coins granted for watching a rewarded video in the shop.
const int kVideoCoins = 25;

/// Coins earned when a level is finished.
///
/// You are paid for each star you gain over your previous best, so replaying a
/// level you already three-starred pays nothing (no farming), while improving
/// from 1 to 3 stars pays the difference. The first completion adds a bonus and
/// boss levels pay double.
int coinsForWin({
  required int prevStars,
  required int newStars,
  required bool boss,
}) {
  final gain = newStars - prevStars;
  if (gain <= 0) return 0;
  final coins = gain * 10 + (prevStars == 0 ? 5 : 0);
  return boss ? coins * 2 : coins;
}
