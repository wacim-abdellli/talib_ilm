import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import '../../app/theme/app_palette.dart';

class AppSkeleton extends StatelessWidget {
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;
  final BoxShape shape;
  final Widget? child;

  const AppSkeleton({
    super.key,
    this.width,
    this.height,
    this.borderRadius,
    this.shape = BoxShape.rectangle,
    this.child,
  });

  const AppSkeleton.circle({
    super.key,
    double? diameter,
    double? size,
  })  : width = diameter ?? size ?? AppSize.tap,
        height = diameter ?? size ?? AppSize.tap,
        borderRadius = null,
        shape = BoxShape.circle,
        child = null;

  const AppSkeleton.line({
    super.key,
    this.width = double.infinity,
    this.height = AppSpace.lg,
    this.borderRadius,
  })  : shape = BoxShape.rectangle,
        child = null;

  factory AppSkeleton.pill({
    Key? key,
    double? width,
    double height = AppSize.tagMinHeight,
  }) {
    return AppSkeleton(
      key: key,
      width: width,
      height: height,
      borderRadius: AppRadius.pillRadius,
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final direction = Directionality.of(context) == TextDirection.rtl
        ? ShimmerDirection.rtl
        : ShimmerDirection.ltr;

    final content = child ??
        Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            color: palette.shimmerBase,
            shape: shape,
            borderRadius: shape == BoxShape.circle
                ? null
                : (borderRadius ?? AppRadius.smRadius),
          ),
        );

    return Shimmer.fromColors(
      baseColor: palette.shimmerBase,
      highlightColor: palette.shimmerHighlight,
      period: AppMotion.splashTimeline,
      direction: direction,
      child: content,
    );
  }
}
