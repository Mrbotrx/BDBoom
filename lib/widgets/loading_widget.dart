import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';

class BdbShimmerBox extends StatefulWidget {
  const BdbShimmerBox({
    super.key,
    required this.width,
    required this.height,
    this.borderRadius = 12,
  });

  final double width;
  final double height;
  final double borderRadius;

  @override
  State<BdbShimmerBox> createState() => _BdbShimmerBoxState();
}

class _BdbShimmerBoxState extends State<BdbShimmerBox>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final color = Color.lerp(
          AppTheme.secondaryBackground,
          AppTheme.cardBackground,
          _controller.value,
        );
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(widget.borderRadius),
          ),
        );
      },
    );
  }
}

class BdbHorizontalSkeleton extends StatelessWidget {
  const BdbHorizontalSkeleton({super.key, this.isSquare = false});

  final bool isSquare;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: isSquare ? 120 : 195,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: 5,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (_, _) => BdbShimmerBox(
          width: isSquare ? 120 : 130,
          height: isSquare ? 120 : 195,
        ),
      ),
    );
  }
}

class BdbLoadingView extends StatelessWidget {
  const BdbLoadingView({super.key, this.message = 'Loading entertainment...'});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(color: AppTheme.accentRed),
          const SizedBox(height: 16),
          Text(
            message,
            style: const TextStyle(color: AppTheme.secondaryText, fontSize: 14),
          ),
        ],
      ),
    );
  }
}
