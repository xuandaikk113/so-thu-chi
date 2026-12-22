import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'store.dart';

/// Chữ và icon đặt trên gradient, giống nhau ở cả hai chế độ.
const onBrand = Color(0xFF1F1300);
const brandGradient = LinearGradient(
    begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFFF9A3D), Color(0xFFFFD84A)]);

/// Những màu [ColorScheme] không có.
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.card,
    required this.soft,
    required this.muted,
    required this.income,
    required this.expense,
    required this.brandEdge,
    required this.edge,
    required this.shadow,
    required this.line,
  });

  final Color card;
  final Color soft; // nền phụ: bàn phím, rãnh, thanh chưa đầy
  final Color muted;
  final Color income;
  final Color expense; // cột và đường trong biểu đồ
  final Color brandEdge; // cạnh dưới của khối gradient
  final Color edge; // cạnh dưới của khối thường
  final Color shadow;
  final Color line;

  static const light = AppColors(
    card: Color(0xFFFFFFFF),
    soft: Color(0xFFF7EDDF),
    muted: Color(0xFF6B5D4F),
    income: Color(0xFF00796B),
    expense: Color(0xFFE8651A),
    brandEdge: Color(0xFFD9731A),
    edge: Color(0xFFDCCBB5),
    shadow: Color(0x268A5A20),
    line: Color(0xFFEBDFCF),
  );
  static const dark = AppColors(
    card: Color(0xFF29221D),
    soft: Color(0xFF231D19),
    muted: Color(0xFFBFB0A1),
    income: Color(0xFF4DD0B8),
    expense: Color(0xFFFF9A3D),
    brandEdge: Color(0xFFB85C10),
    edge: Color(0xFF110D0A),
    shadow: Color(0x66000000),
    line: Color(0xFF42372F),
  );

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(AppColors? o, double t) {
    if (o == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      card: mix(card, o.card),
      soft: mix(soft, o.soft),
      muted: mix(muted, o.muted),
      income: mix(income, o.income),
      expense: mix(expense, o.expense),
      brandEdge: mix(brandEdge, o.brandEdge),
      edge: mix(edge, o.edge),
      shadow: mix(shadow, o.shadow),
      line: mix(line, o.line),
    );
  }
}

extension ThemeColors on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
  ColorScheme get scheme => Theme.of(this).colorScheme;
}

ThemeMode themeModeOf(AppStore? s) => ThemeMode.values.asNameMap()[s?.setting('theme_mode')] ?? ThemeMode.system;

ThemeData appTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final c = dark ? AppColors.dark : AppColors.light;
  final page = dark ? const Color(0xFF1B1613) : const Color(0xFFFFF8EF);
  final text = dark ? const Color(0xFFF7EFE6) : const Color(0xFF241A10);
  final scheme = ColorScheme.fromSeed(seedColor: const Color(0xFFFF9A3D), brightness: brightness).copyWith(
    primary: dark ? const Color(0xFFFFB765) : const Color(0xFFA04600),
    onPrimary: dark ? onBrand : Colors.white,
    surface: page,
    onSurface: text,
    onSurfaceVariant: c.muted,
    surfaceContainerLow: c.card,
    surfaceContainerHigh: c.card,
    error: dark ? const Color(0xFFFF8A80) : const Color(0xFFC62828),
    onError: dark ? Colors.black : Colors.white,
  );
  final rounded = RoundedRectangleBorder(borderRadius: BorderRadius.circular(24));
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: page,
    extensions: [c],
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: onBrand,
      centerTitle: true,
      elevation: 0,
      scrolledUnderElevation: 0,
      systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.dark,
          statusBarBrightness: Brightness.light),
      titleTextStyle: TextStyle(color: onBrand, fontSize: 19, fontWeight: FontWeight.w700),
    ),
    dialogTheme: DialogThemeData(shape: rounded),
    menuTheme: MenuThemeData(
        style: MenuStyle(
            backgroundColor: WidgetStatePropertyAll(c.card),
            shape: WidgetStatePropertyAll(RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))))),
    dividerTheme: DividerThemeData(color: c.line),
    pageTransitionsTheme: PageTransitionsTheme(
        builders: {for (final p in TargetPlatform.values) p: const _SlideTransitions()}),
  );
}

/// Đầu trang luôn là gradient sáng nên icon thanh trạng thái luôn tối; thanh điều hướng theo chế độ.
SystemUiOverlayStyle overlayOf(BuildContext context) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  return SystemUiOverlayStyle.dark.copyWith(
    statusBarColor: Colors.transparent,
    systemNavigationBarColor: context.colors.card,
    systemNavigationBarIconBrightness: dark ? Brightness.light : Brightness.dark,
  );
}

/// Trang con trượt vào từ phải, trang cũ lùi theo. Màn Thêm lan ra thành vòng tròn từ nút (+).
class _SlideTransitions extends PageTransitionsBuilder {
  const _SlideTransitions();

  @override
  Duration get transitionDuration => const Duration(milliseconds: 450);
  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 320);

  @override
  Widget buildTransitions<T>(PageRoute<T> route, BuildContext context, Animation<double> animation,
      Animation<double> secondaryAnimation, Widget child) {
    Animation<double> eased(Animation<double> a) =>
        CurvedAnimation(parent: a, curve: Curves.easeOutQuart, reverseCurve: Curves.easeInCubic);
    if (route.fullscreenDialog) {
      final bottom = MediaQuery.paddingOf(context).bottom;
      return ClipPath(
        clipper: _CircleReveal(CurvedAnimation(parent: animation, curve: Curves.easeInOutCubic), bottom + 34),
        child: child,
      );
    }
    return SlideTransition(
      position: eased(secondaryAnimation).drive(Tween(begin: Offset.zero, end: const Offset(-0.3, 0))),
      child: SlideTransition(
          position: eased(animation).drive(Tween(begin: const Offset(1, 0), end: Offset.zero)), child: child),
    );
  }
}

class _CircleReveal extends CustomClipper<Path> {
  _CircleReveal(this.progress, this.fromBottom) : super(reclip: progress);
  final Animation<double> progress;
  final double fromBottom;

  @override
  Path getClip(Size size) {
    if (progress.value == 1) return Path()..addRect(Offset.zero & size);
    final center = Offset(size.width / 2, size.height - fromBottom);
    return Path()..addOval(Rect.fromCircle(center: center, radius: 27 + size.longestSide * 1.1 * progress.value));
  }

  @override
  bool shouldReclip(_CircleReveal old) => old.progress != progress || old.fromBottom != fromBottom;
}
