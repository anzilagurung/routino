import 'package:nepali_utils/nepali_utils.dart';

/// Thin wrapper around `nepali_utils` so the rest of the app doesn't import
/// it directly. Canonical storage is always AD `DateTime`; BS is a display
/// concern.
class BsAdConverter {
  const BsAdConverter();

  /// Convert AD → BS. Both directions round-trip cleanly for the supported
  /// range (~1970 → 2100 AD).
  NepaliDateTime adToBs(DateTime ad) => ad.toNepaliDateTime();

  /// Convert BS → AD. Preserves hour/minute/second.
  DateTime bsToAd(NepaliDateTime bs) => bs.toDateTime();

  /// Convenience — round-trips an AD date through BS to catch pathological
  /// inputs. Returns `true` when the conversion is stable.
  bool isValidAd(DateTime ad) {
    try {
      final bs = adToBs(ad);
      final back = bsToAd(bs);
      return back.year == ad.year &&
          back.month == ad.month &&
          back.day == ad.day;
    } catch (_) {
      return false;
    }
  }
}
