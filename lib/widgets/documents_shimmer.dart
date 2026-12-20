import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../theme.dart';
import '../theme/app_theme.dart';

/// Skeleton shimmer grid shown while documents are loading.
class DocumentsShimmer extends StatelessWidget {
  final int crossAxisCount;

  const DocumentsShimmer({super.key, this.crossAxisCount = 3});

  @override
  Widget build(BuildContext context) {
    final c = AppColors.of(context);
    return Shimmer.fromColors(
      baseColor: c.card,
      highlightColor: c.border,
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: crossAxisCount * 2,
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: crossAxisCount,
          crossAxisSpacing: AppTheme.spaceMd,
          mainAxisSpacing: AppTheme.spaceMd,
          childAspectRatio: 1.55,
        ),
        itemBuilder: (_, _) => Container(
          decoration: BoxDecoration(
            color: c.card,
            borderRadius: BorderRadius.circular(AppTheme.radiusLg),
          ),
        ),
      ),
    );
  }
}
