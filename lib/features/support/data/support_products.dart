import 'package:flutter/foundation.dart';

/// What "Support the developer" sells. None of it unlocks anything: the app
/// is free, and a supporter sees the same app as everyone else.
///
/// Prices are set per storefront in App Store Connect and Google Play and
/// read from the store at run time, so none is written here: a price quoted
/// beside a button that cannot sell is how a screen like this gets rejected.
///
/// Launch prices, in US dollars: weekly $1.99, monthly $7.99, lifetime
/// $38.99; tips $1.99, $4.99 and $8.99.
abstract final class SupportProducts {
  /// Whether "Support the developer" is offered on this platform. Off on
  /// Android until the Play products exist; the code stays, so turning it on
  /// is this one line.
  static bool get offered => defaultTargetPlatform != TargetPlatform.android;

  static const String _base = 'com.naamjapcounter.smaran';

  /// The ongoing tiers: two subscriptions and a one-time purchase.
  static const String weekly = '$_base.support.weekly';
  static const String monthly = '$_base.support.monthly';
  static const String lifetime = '$_base.support.lifetime';
  static const List<String> tiers = [weekly, monthly, lifetime];

  /// One-off tips, bought as often as the user likes.
  static const String tipCoffee = '$_base.tip.coffee';
  static const String tipGift = '$_base.tip.gift';
  static const String tipGenerous = '$_base.tip.generous';
  static const List<String> tips = [tipCoffee, tipGift, tipGenerous];

  static const List<String> all = [...tiers, ...tips];

  static bool isTier(String id) => tiers.contains(id);
  static bool isTip(String id) => tips.contains(id);
}
