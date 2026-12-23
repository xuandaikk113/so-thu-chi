import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'theme.dart';

/// Đen hoặc trắng, màu nào rõ hơn trên [background].
Color readableOn(Color background) => background.computeLuminance() > 0.179 ? Colors.black : Colors.white;

/// Nút khối dày: giữ thì mặt nút lún xuống hết cạnh dưới, thả ra thì nảy lên.
class Block extends StatefulWidget {
  const Block({super.key, required this.child, this.onTap, this.brand = false, this.edge, this.radius = 14});

  final Widget child;
  final VoidCallback? onTap;
  final bool brand;
  final Color? edge; // màu cạnh dưới, mặc định theo loại nút
  final double radius;

  @override
  State<Block> createState() => _BlockState();
}

class _BlockState extends State<Block> with SingleTickerProviderStateMixin {
  static const _depth = 4.0;
  late final AnimationController _press = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 80), reverseDuration: const Duration(milliseconds: 420))
    // Chạm rất nhanh vẫn thấy nút lún hết rồi mới nảy lên.
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed && !_held) _press.reverse();
    });
  late final _curve = CurvedAnimation(parent: _press, curve: Curves.easeOut, reverseCurve: const ElasticInCurve(0.5));
  bool _held = false;

  void _down() {
    _held = true;
    HapticFeedback.lightImpact();
    _press.forward();
  }

  void _up() {
    _held = false;
    if (_press.isCompleted) _press.reverse();
  }

  @override
  void dispose() {
    _curve.dispose();
    _press.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final radius = BorderRadius.circular(widget.radius);
    return Stack(
      children: [
        Positioned.fill(
          top: _depth,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: widget.edge ?? (widget.brand ? c.brandEdge : c.edge),
              borderRadius: radius,
              boxShadow: [BoxShadow(color: c.shadow, blurRadius: 6, offset: const Offset(0, 3))],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.only(bottom: _depth),
          child: AnimatedBuilder(
            animation: _curve,
            builder: (_, child) => Transform.translate(offset: Offset(0, _depth * _curve.value), child: child),
            child: DecoratedBox(
              decoration: BoxDecoration(
                  color: widget.brand ? null : c.card,
                  gradient: widget.brand ? brandGradient : null,
                  // Mép sáng mảnh để mặt phẳng tách khỏi cạnh dưới.
                  border: widget.brand ? Border.all(color: const Color(0x66FFFFFF), width: 1.5) : null,
                  borderRadius: radius),
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(
                  borderRadius: radius,
                  onTap: widget.onTap,
                  onTapDown: widget.onTap == null ? null : (_) => _down(),
                  onTapUp: widget.onTap == null ? null : (_) => _up(),
                  onTapCancel: widget.onTap == null ? null : _up,
                  child: widget.brand
                      ? OnBrand(child: widget.child)
                      : IconTheme.merge(
                          data: IconThemeData(color: context.scheme.onSurface),
                          child: DefaultTextStyle.merge(
                              style: TextStyle(color: context.scheme.onSurface), child: widget.child)),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Chữ và icon bên trong dùng màu đọc được trên gradient.
class OnBrand extends StatelessWidget {
  const OnBrand({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => IconTheme.merge(
        data: const IconThemeData(color: onBrand),
        child: DefaultTextStyle.merge(style: const TextStyle(color: onBrand), child: child),
      );
}

BoxDecoration cardDecoration(BuildContext context, {bool brand = false}) => BoxDecoration(
      color: brand ? null : context.colors.card,
      gradient: brand ? brandGradient : null,
      borderRadius: BorderRadius.circular(20),
      boxShadow: [BoxShadow(color: context.colors.shadow, blurRadius: 14, offset: const Offset(0, 5))],
    );

class SoftCard extends StatelessWidget {
  const SoftCard({
    super.key,
    required this.child,
    this.brand = false,
    this.order = 0,
    this.padding = EdgeInsets.zero,
    this.margin = const EdgeInsets.fromLTRB(16, 0, 16, 14),
  });

  final Widget child;
  final bool brand;
  final int order; // thứ tự nổi lên trong trang
  final EdgeInsets padding;
  final EdgeInsets margin;

  @override
  Widget build(BuildContext context) => Rise(
        order: order,
        child: Container(
          margin: margin,
          decoration: cardDecoration(context, brand: brand),
          child: Material(
            type: MaterialType.transparency,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Padding(padding: padding, child: brand ? OnBrand(child: child) : child),
            ),
          ),
        ),
      );
}

/// Thanh đầu trang gradient, bo hai góc dưới.
class GradientBar extends AppBar {
  GradientBar({super.key, super.title, super.toolbarHeight, super.leading, super.leadingWidth, super.actions, PreferredSizeWidget? bottom})
      : super(
          bottom: bottom == null
              ? null
              : PreferredSize(preferredSize: bottom.preferredSize, child: OnBrand(child: bottom)),
          flexibleSpace: const ClipRRect(
            borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
            child: DecoratedBox(
                decoration: BoxDecoration(gradient: brandGradient), child: SizedBox.expand(child: _Sheen())),
          ),
        );
}

/// Điều khiển hiệu ứng vào của một trang: các [Rise] nổi lên lần lượt, [Grow] lớn dần, đầu trang có vệt sáng lướt qua.
/// Chạy lại khi [active] bật lên hoặc khi gọi [replay]. Con không bị dựng lại nên giữ vị trí cuộn và chữ đang gõ.
class Cascade extends StatefulWidget {
  const Cascade({super.key, required this.active, this.onOpened, required this.child});
  final bool active;
  final VoidCallback? onOpened; // hiệu ứng lúc mở app đã xong hoặc bị ngắt
  final Widget child;

  /// [way] là hướng trượt vào: 1 từ phải, -1 từ trái, 0 từ dưới.
  static void replay(BuildContext context, [int way = 0]) => _of(context)?._play(way);

  static _CascadeState? _of(BuildContext context) => context.findAncestorStateOfType<_CascadeState>();

  @override
  State<Cascade> createState() => _CascadeState();
}

class _CascadeState extends State<Cascade> with SingleTickerProviderStateMixin {
  late final AnimationController _run;
  int _way = 0;

  void _play(int way) {
    _way = way;
    _run.forward(from: 0);
  }

  @override
  void initState() {
    super.initState();
    _run = AnimationController(vsync: this, duration: const Duration(milliseconds: 800));
    if (!widget.active) return;
    // Đứng yên 400ms đầu: màn chờ của Android còn che, và máy còn bận mở app nên chạy ngay sẽ bị khựng.
    _run
        .animateTo(1, duration: const Duration(milliseconds: 1200), curve: const Interval(1 / 3, 1))
        .whenCompleteOrCancel(() {
      if (mounted) widget.onOpened?.call();
    });
  }

  @override
  void didUpdateWidget(Cascade old) {
    super.didUpdateWidget(old);
    if (widget.active && !old.active) _play(0);
  }

  @override
  void dispose() {
    _run.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Phần tử thứ [order] trong chuỗi nổi lên. Ngoài [Cascade] thì đứng yên.
class Rise extends StatelessWidget {
  const Rise({super.key, required this.order, required this.child});
  final int order;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final cascade = Cascade._of(context);
    if (cascade == null) return child;
    final start = (order * 0.09).clamp(0.0, 0.45);
    final curve = Interval(start, start + 0.55, curve: Curves.easeOutCubic);
    return AnimatedBuilder(
      animation: cascade._run,
      child: child,
      builder: (_, child) {
        final v = curve.transform(cascade._run.value), left = 1 - v, way = cascade._way;
        return Opacity(
          opacity: v,
          child: Transform.translate(
            offset: way == 0 ? Offset(0, 48 * left) : Offset(way * 90 * left, 0),
            child: Transform.scale(scale: 1 - 0.06 * left, child: child),
          ),
        );
      },
    );
  }
}

/// Dựng con với tỉ lệ 0 → 1, để biểu đồ mọc lên cùng trang.
class Grow extends StatelessWidget {
  const Grow({super.key, required this.builder});
  final Widget Function(BuildContext context, double t) builder;

  @override
  Widget build(BuildContext context) {
    final cascade = Cascade._of(context);
    if (cascade == null) return builder(context, 1);
    const curve = Interval(0.2, 1, curve: Curves.easeOutCubic);
    return AnimatedBuilder(
        animation: cascade._run, builder: (context, _) => builder(context, curve.transform(cascade._run.value)));
  }
}

/// Vệt sáng lướt qua một lần.
class _Sheen extends StatelessWidget {
  const _Sheen();

  @override
  Widget build(BuildContext context) {
    final cascade = Cascade._of(context);
    if (cascade == null) return const SizedBox();
    return AnimatedBuilder(
      animation: cascade._run,
      child: Transform(
        transform: Matrix4.skewX(-0.35),
        child: Container(
          width: 120,
          decoration: const BoxDecoration(
              gradient: LinearGradient(colors: [Color(0x00FFFFFF), Color(0x8CFFFFFF), Color(0x00FFFFFF)])),
        ),
      ),
      builder: (_, child) =>
          Align(alignment: Alignment(-2.5 + 5 * Curves.easeInOut.transform(cascade._run.value), 0), child: child),
    );
  }
}
