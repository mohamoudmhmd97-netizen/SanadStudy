// lib/app/widgets/sakina_transitions.dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// انتقال ناعم موحد بين شاشات تطبيق سكينة (Fade + gentle upward Slide + subtle Scale).
class SakinaPageRoute<T> extends PageRouteBuilder<T> {
  SakinaPageRoute({
    required WidgetBuilder builder,
    super.settings,
  }) : super(
          transitionDuration: const Duration(milliseconds: 300),
          reverseTransitionDuration: const Duration(milliseconds: 240),
          pageBuilder: (context, animation, secondaryAnimation) =>
              builder(context),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            final curved = CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
              reverseCurve: Curves.easeInCubic,
            );
            return FadeTransition(
              opacity: curved,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.04),
                  end: Offset.zero,
                ).animate(curved),
                child: ScaleTransition(
                  scale: Tween<double>(begin: 0.985, end: 1.0).animate(curved),
                  child: child,
                ),
              ),
            );
          },
        );
}

/// بطاقة تفاعلية تستجيب بالضغط الناعم والاهتزاز الخفيف.
class AnimatedSakinaCard extends StatefulWidget {
  const AnimatedSakinaCard({
    super.key,
    required this.child,
    this.onTap,
    this.borderRadius = 18,
  });

  final Widget child;
  final VoidCallback? onTap;
  final double borderRadius;

  @override
  State<AnimatedSakinaCard> createState() => _AnimatedSakinaCardState();
}

class _AnimatedSakinaCardState extends State<AnimatedSakinaCard> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: widget.onTap == null ? null : (_) => _setPressed(true),
      onTapCancel: widget.onTap == null ? null : () => _setPressed(false),
      onTapUp: widget.onTap == null
          ? null
          : (_) {
              _setPressed(false);
              HapticFeedback.lightImpact();
              widget.onTap?.call();
            },
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1.0,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutCubic,
        child: Material(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(widget.borderRadius),
          clipBehavior: Clip.antiAlias,
          child: widget.child,
        ),
      ),
    );
  }
}
