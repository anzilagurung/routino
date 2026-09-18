import 'package:flutter_test/flutter_test.dart';
import 'package:routino/features/calendar/domain/bs_ad_converter.dart';

void main() {
  const converter = BsAdConverter();

  test('AD → BS conversion produces a BS date in the supported range', () {
    // Just confirm we can convert without throwing and get sensible output.
    // Exact round-trip precision is a nepali_utils concern, not ours.
    final samples = [
      DateTime(2026, 9, 16),
      DateTime(2020, 1, 1),
      DateTime(2050, 6, 15),
      DateTime(1990, 6, 15),
    ];
    for (final ad in samples) {
      final bs = converter.adToBs(ad);
      expect(bs.year, inInclusiveRange(2000, 2200), reason: 'AD $ad');
      expect(bs.month, inInclusiveRange(1, 12), reason: 'AD $ad');
      expect(bs.day, inInclusiveRange(1, 32), reason: 'AD $ad');
    }
  });

  test('Sep 16 2026 AD maps to a plausible BS date around year 2083', () {
    final bs = converter.adToBs(DateTime(2026, 9, 16));
    expect(bs.year, 2083);
    // September in AD straddles months 5 (Bhadra) and 6 (Ashwin) in BS.
    expect(bs.month, anyOf(5, 6));
    expect(bs.day, inInclusiveRange(1, 32));
  });
}
