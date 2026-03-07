import 'package:flutter/material.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';

/// Shimmer animation for skeleton loading states.
/// Wraps child widgets with a pulsing gradient effect.
class ShimmerLoading extends StatefulWidget {
  final Widget child;

  const ShimmerLoading({super.key, required this.child});

  @override
  State<ShimmerLoading> createState() => _ShimmerLoadingState();
}

class _ShimmerLoadingState extends State<ShimmerLoading>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
    _animation = Tween<double>(begin: -2, end: 2).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOutSine),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _animation,
        builder: (context, child) {
          return ShaderMask(
            shaderCallback: (bounds) {
              return LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: const [
                  Color(0xFFE0E0E0),
                  Color(0xFFF5F5F5),
                  Color(0xFFE0E0E0),
                ],
                stops: [
                  (_animation.value - 1).clamp(0.0, 1.0),
                  _animation.value.clamp(0.0, 1.0),
                  (_animation.value + 1).clamp(0.0, 1.0),
                ],
                transform: _SlidingGradientTransform(_animation.value),
              ).createShader(bounds);
            },
            blendMode: BlendMode.srcATop,
            child: widget.child,
          );
        },
        child: widget.child,
      ),
    );
  }
}

class _SlidingGradientTransform extends GradientTransform {
  final double slidePercent;
  const _SlidingGradientTransform(this.slidePercent);

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) {
    return Matrix4.translationValues(bounds.width * slidePercent, 0, 0);
  }
}

/// A single skeleton bone — a rounded rectangle placeholder.
class SkeletonBone extends StatelessWidget {
  final double width;
  final double height;
  final double borderRadius;

  const SkeletonBone({
    super.key,
    this.width = double.infinity,
    this.height = 16,
    this.borderRadius = 4,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.outline.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(borderRadius),
      ),
    );
  }
}

/// Skeleton loader for KPI stat cards on dashboards.
class SkeletonStatBar extends StatelessWidget {
  final int itemCount;

  const SkeletonStatBar({super.key, this.itemCount = 4});

  @override
  Widget build(BuildContext context) {
    return ShimmerLoading(
      child: Container(
        color: AppColors.surface,
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: List.generate(
            itemCount,
            (_) => const Column(
              children: [
                SkeletonBone(width: 40, height: 24),
                SizedBox(height: 4),
                SkeletonBone(width: 60, height: 10),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Skeleton loader for list item cards.
class SkeletonCard extends StatelessWidget {
  const SkeletonCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(child: SkeletonBone(height: 18)),
                const SizedBox(width: AppSpacing.lg),
                SkeletonBone(width: 60, height: 18, borderRadius: AppRadius.sm),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            const SkeletonBone(height: 12),
            const SizedBox(height: AppSpacing.xs),
            const SkeletonBone(width: 200, height: 12),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                SkeletonBone(width: 14, height: 14, borderRadius: AppRadius.sm),
                const SizedBox(width: AppSpacing.xs),
                const SkeletonBone(width: 100, height: 12),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Skeleton for a full list screen (stat bar + card list).
class SkeletonListScreen extends StatelessWidget {
  final int cardCount;
  final int statCount;

  const SkeletonListScreen({super.key, this.cardCount = 4, this.statCount = 4});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SkeletonStatBar(itemCount: statCount),
        Expanded(
          child: ShimmerLoading(
            child: ListView.builder(
              padding: const EdgeInsets.all(AppSpacing.md),
              physics: const NeverScrollableScrollPhysics(),
              itemCount: cardCount,
              itemBuilder: (context, index) => const SkeletonCard(),
            ),
          ),
        ),
      ],
    );
  }
}

/// Skeleton for a grid layout (e.g. facilities, amenities).
class SkeletonGrid extends StatelessWidget {
  final int itemCount;

  const SkeletonGrid({super.key, this.itemCount = 4});

  @override
  Widget build(BuildContext context) {
    return ShimmerLoading(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: GridView.count(
          crossAxisCount: 2,
          crossAxisSpacing: AppSpacing.md,
          mainAxisSpacing: AppSpacing.md,
          physics: const NeverScrollableScrollPhysics(),
          shrinkWrap: true,
          children: List.generate(
            itemCount,
            (_) => Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SkeletonBone(
                      width: 64,
                      height: 64,
                      borderRadius: AppRadius.lg,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    const SkeletonBone(width: 80, height: 16),
                    const SizedBox(height: AppSpacing.xxs),
                    const SkeletonBone(width: 60, height: 12),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Skeleton for KPI dashboard cards.
class SkeletonKpiRow extends StatelessWidget {
  final int count;

  const SkeletonKpiRow({super.key, this.count = 4});

  @override
  Widget build(BuildContext context) {
    return ShimmerLoading(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: List.generate(
            count,
            (_) => SizedBox(
              width: (MediaQuery.of(context).size.width - 48) / 2,
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SkeletonBone(width: 80, height: 12),
                      SizedBox(height: AppSpacing.sm),
                      SkeletonBone(width: 60, height: 28),
                      SizedBox(height: AppSpacing.xs),
                      SkeletonBone(width: 100, height: 10),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
