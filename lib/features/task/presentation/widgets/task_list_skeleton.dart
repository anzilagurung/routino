import 'package:flutter/material.dart';

import '../../../../core/presentation/resources/colors.dart';
import '../../../../core/presentation/theme/app_theme.dart';
import '../../../../core/presentation/widgets/shimmer_box.dart';

/// Skeleton list shown while the very first payload of tasks/completions
/// is loading. Prevents the misleading flash of the empty-state UI on cold
/// start and hot restart.
///
/// Layout mirrors `TaskCard`: left accent stripe, icon puck, title bar,
/// metadata bar, trailing checkbox area — so the transition to the real
/// list has no visual jump.
class TaskListSkeleton extends StatelessWidget {
  const TaskListSkeleton({
    super.key,
    this.itemCount = 4,
    this.padding = const EdgeInsets.fromLTRB(20, 0, 20, 120),
  });

  final int itemCount;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Column(
        children: List.generate(itemCount, (i) {
          return Padding(
            padding: EdgeInsets.only(bottom: i == itemCount - 1 ? 0 : 12),
            child: const _SkeletonCard(),
          );
        }),
      ),
    );
  }
}

class _SkeletonCard extends StatelessWidget {
  const _SkeletonCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(AppTheme.radiusLg),
        boxShadow: shadowSm,
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 4,
              margin: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: subtleFill,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            const Expanded(
              child: Padding(
                padding: EdgeInsets.fromLTRB(14, 16, 14, 16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    ShimmerBox(height: 36, width: 36, radius: 10),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ShimmerBox(height: 14, width: 160),
                          SizedBox(height: 10),
                          Row(
                            children: [
                              ShimmerBox(height: 10, width: 60),
                              SizedBox(width: 8),
                              ShimmerBox(height: 10, width: 40),
                              SizedBox(width: 8),
                              ShimmerBox(height: 10, width: 70),
                            ],
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: 12),
                    ShimmerBox(height: 28, width: 28, radius: 999),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
