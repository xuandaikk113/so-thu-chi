import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:sqflite/sqflite.dart';

import 'backup.dart';
import 'blocks.dart';
import 'screens/home.dart';
import 'screens/search.dart';
import 'screens/settings.dart';
import 'screens/stats.dart';
import 'store.dart';
import 'text.dart';
import 'theme.dart';
import 'widgets.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final store = await AppStore.open('${await getDatabasesPath()}/so_thu_chi.db');
    runApp(themedApp(AppShell(store: store), store));
  } catch (e) {
    runApp(themedApp(Scaffold(body: EmptyState(tr('Could not open your data:\n$e', 'Không mở được dữ liệu:\n$e')))));
  }
}

class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.store});
  final AppStore store;

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _tab = 0;
  String _today = isoDate(clock());
  late final AppLifecycleListener _lifecycle;
  late final Timer _rest;
  late List<Widget> _screens;
  Locale? _locale;
  final _built = {0}; // các tab đã dựng

  // Giữ nguyên các widget này giữa hai lần đổi tab: tạo mới là cả bốn màn hình dựng lại đúng lúc hiệu ứng bắt đầu.
  void _createScreens() => _screens = [
        HomeScreen(key: ValueKey('home$_today'), store: widget.store),
        StatsScreen(key: ValueKey('stats$_today'), store: widget.store),
        SearchScreen(store: widget.store),
        SettingsScreen(store: widget.store),
      ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Hàm này còn chạy khi focus đổi hay bàn phím trượt; chỉ đổi ngôn ngữ mới cần dựng lại cả bốn tab.
    final locale = Localizations.localeOf(context);
    if (locale == _locale) return;
    _locale = locale;
    _createScreens();
  }

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _resume);
    // Khung hình đầu cách màn chờ biến mất khoảng 650ms khi app mở nhanh.
    _rest = Timer.periodic(const Duration(milliseconds: 1000), (_) => _buildRest());
    WidgetsBinding.instance.addPostFrameCallback((_) => _backup());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _rest.cancel();
    super.dispose();
  }

  /// Dựng trước từng tab một lúc màn hình đứng yên, để lần đầu chuyển tab không phải chờ dựng.
  void _buildRest() {
    if (WidgetsBinding.instance.transientCallbackCount > 0) return;
    for (var i = 1; i < _screens.length; i++) {
      if (_built.add(i)) return setState(() {});
    }
    _rest.cancel();
  }

  void _resume() {
    // Sang ngày mới thì Trang chủ và Thống kê dựng lại ở kỳ hiện tại.
    if (_today != isoDate(clock())) {
      setState(() {
        _today = isoDate(clock());
        _createScreens();
      });
    }
    _backup();
  }

  Future<void> _backup() async {
    await autoBackup(widget.store);
    final error = widget.store.setting('backup_error') ?? '';
    if (error.isNotEmpty && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('Automatic backup failed: ${translate(error)}', 'Tự động sao lưu bị lỗi: $error'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final c = context.colors;
    Widget item(int i, String label, IconData icon, IconData active) {
      final on = _tab == i;
      return Expanded(
        child: Semantics(
          selected: on,
          button: true,
          child: InkResponse(
            radius: 34,
            highlightColor: Colors.transparent,
            splashColor: context.scheme.primary.withValues(alpha: 0.12),
            onTap: () {
              FocusScope.of(context).unfocus();
              HapticFeedback.selectionClick();
              setState(() => _built.add(_tab = i));
            },
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedScale(
                  scale: on ? 1.18 : 1,
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOut,
                  child: Icon(on ? active : icon, color: on ? context.scheme.primary : c.muted),
                ),
                const SizedBox(height: 2),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(label,
                        style: TextStyle(
                            fontSize: 12,
                            color: on ? context.scheme.primary : c.muted,
                            fontWeight: on ? FontWeight.w700 : null)),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: IndexedStack(index: _tab, children: [
        for (final (i, screen) in _screens.indexed)
          // Tab đang ẩn không chạy chuyển động nào, kể cả chữ chuyển màu khi đổi giao diện.
          TickerMode(
            enabled: _tab == i,
            child: Cascade(active: _tab == i, child: _built.contains(i) ? screen : const SizedBox()),
          ),
      ]),
      // Nhường chỗ cho kết quả tìm kiếm khi bàn phím mở.
      bottomNavigationBar: MediaQuery.viewInsetsOf(context).bottom > 0
          ? null
          : DecoratedBox(
              decoration: BoxDecoration(
                color: c.card,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                boxShadow: [BoxShadow(color: c.shadow, offset: const Offset(0, -2))],
              ),
              child: Material(
                type: MaterialType.transparency,
                child: SafeArea(
                  child: SizedBox(
                    height: 68,
                    child: Stack(children: [
                      // Vạch sáng trượt tới tab đang mở; ô giữa là nút (+).
                      AnimatedAlign(
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeOutQuart,
                        alignment: Alignment(-1 + (_tab < 2 ? _tab : _tab + 1) / 2, -1),
                        child: FractionallySizedBox(
                          widthFactor: 0.2,
                          child: Center(
                            heightFactor: 1,
                            child: Container(
                              width: 34,
                              height: 4,
                              decoration: BoxDecoration(
                                  gradient: brandGradient, borderRadius: BorderRadius.circular(2)),
                            ),
                          ),
                        ),
                      ),
                      Row(children: [
                        item(0, tr('Home', 'Trang chủ'), PhosphorIconsRegular.house, PhosphorIconsFill.house),
                        item(1, tr('Stats', 'Thống kê'), PhosphorIconsRegular.chartPieSlice, PhosphorIconsFill.chartPieSlice),
                        Expanded(
                          child: Center(
                            child: Tooltip(
                              message: tr('Add entry', 'Thêm khoản'),
                              child: Semantics(
                                button: true,
                                child: Block(
                                  brand: true,
                                  radius: 20,
                                  onTap: () => openEdit(context, store),
                                  child: const SizedBox.square(
                                      dimension: 54, child: Icon(PhosphorIconsBold.plus, size: 28)),
                                ),
                              ),
                            ),
                          ),
                        ),
                        item(2, tr('Search', 'Tìm kiếm'), PhosphorIconsRegular.magnifyingGlass, PhosphorIconsFill.magnifyingGlass),
                        item(3, tr('Settings', 'Cài đặt'), PhosphorIconsRegular.gearSix, PhosphorIconsFill.gearSix),
                      ]),
                    ]),
                  ),
                ),
              ),
            ),
    );
  }
}

Widget themedApp(Widget home, [AppStore? store]) => _ThemedApp(home: home, store: store);

/// Đổi sáng/tối: chụp màn hình cũ, đổi màu một lần bên dưới rồi làm mờ ảnh chụp.
/// Cách mặc định của MaterialApp trộn màu từng khung hình, bắt cả bốn tab dựng lại liên tục nên bị khựng.
class _ThemedApp extends StatefulWidget {
  const _ThemedApp({required this.home, this.store});
  final Widget home;
  final AppStore? store;

  @override
  State<_ThemedApp> createState() => _ThemedAppState();
}

class _ThemedAppState extends State<_ThemedApp> with SingleTickerProviderStateMixin {
  final _screen = GlobalKey();
  late final AnimationController _fade;
  late ThemeMode _mode = themeModeOf(widget.store);
  bool _english = english;
  ui.Image? _before;

  @override
  void initState() {
    super.initState();
    _fade = AnimationController(vsync: this, duration: const Duration(milliseconds: 300));
    widget.store?.addListener(_changed);
  }

  @override
  void didUpdateWidget(_ThemedApp old) {
    super.didUpdateWidget(old);
    if (old.store == widget.store) return;
    old.store?.removeListener(_changed);
    widget.store?.addListener(_changed);
    _mode = themeModeOf(widget.store);
  }

  @override
  void dispose() {
    widget.store?.removeListener(_changed);
    _fade.dispose();
    _before?.dispose();
    super.dispose();
  }

  Future<void> _changed() async {
    if (_english != english) setState(() => _english = english);
    if (themeModeOf(widget.store) == _mode) return;
    final frames = WidgetsBinding.instance;
    await frames.endOfFrame; // chỉ chụp được khi khung hình đã vẽ xong
    if (!mounted || themeModeOf(widget.store) == _mode) return;
    final screen = _screen.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final shot = screen.toImageSync(pixelRatio: View.of(context).devicePixelRatio);
    _before?.dispose();
    _fade.value = 0;
    setState(() {
      _before = shot;
      _mode = themeModeOf(widget.store);
    });
    // Chờ khung hình nặng dựng lại xong mới mờ dần, để không mất đoạn đầu.
    await frames.endOfFrame;
    if (!mounted || _before != shot) return;
    await _fade.forward();
    if (!mounted || _before != shot) return;
    setState(() => _before = null);
    shot.dispose();
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Sổ Thu Chi',
        debugShowCheckedModeBanner: false,
        // Anh-Anh: ngày/tháng/năm và tuần bắt đầu thứ Hai, giống phần còn lại của app.
        locale: _english ? const Locale('en', 'GB') : const Locale('vi'),
        supportedLocales: const [Locale('en', 'GB'), Locale('vi')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: _light,
        darkTheme: _dark,
        themeMode: _mode,
        themeAnimationStyle: AnimationStyle.noAnimation,
        builder: (context, child) => AnnotatedRegion(
          value: overlayOf(context),
          child: Stack(fit: StackFit.expand, children: [
            RepaintBoundary(key: _screen, child: child),
            if (_before != null)
              IgnorePointer(
                child: FadeTransition(
                    opacity: ReverseAnimation(_fade), child: RawImage(image: _before, fit: BoxFit.fill)),
              ),
          ]),
        ),
        home: widget.home,
      );
}

final _light = appTheme(Brightness.light);
final _dark = appTheme(Brightness.dark);
