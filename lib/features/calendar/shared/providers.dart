import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/bs_ad_converter.dart';

final bsAdConverterProvider =
    Provider<BsAdConverter>((ref) => const BsAdConverter());
