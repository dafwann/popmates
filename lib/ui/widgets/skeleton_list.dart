import 'package:flutter/material.dart';
import 'package:skeletonizer/skeletonizer.dart';

/// Displays a skeleton placeholder list while data is loading.
/// Wrap the content you want to skeleton-ise with [SkeletonList].
class SkeletonList extends StatelessWidget {
  const SkeletonList({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
  });

  final int itemCount;
  final Widget Function(BuildContext, int) itemBuilder;

  @override
  Widget build(BuildContext context) {
    return Skeletonizer(
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: itemCount,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: itemBuilder,
      ),
    );
  }
}
