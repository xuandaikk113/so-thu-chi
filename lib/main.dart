import 'package:flutter/material.dart';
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
    runApp(themedApp(Scaffold(body: EmptyState('Không mở được dữ liệu:\n$e'))));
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

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _resume);
    WidgetsBinding.instance.addPostFrameCallback((_) => _backup());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _resume() {
    // Sang ngày mới thì Trang chủ và Thống kê dựng lại ở kỳ hiện tại.
    if (_today != isoDate(clock())) setState(() => _today = isoDate(clock()));
    _backup();
  }

  Future<void> _backup() async {
    await autoBackup(widget.store);
    final error = widget.store.setting('backup_error') ?? '';
    if (error.isNotEmpty && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Tự động sao lưu bị lỗi: $error')));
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
              setState(() => _tab = i);
            },
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedScale(
                  scale: on ? 1.18 : 1,
                  duration: const Duration(milliseconds: 600),
                  curve: on ? Curves.elasticOut : Curves.easeOut,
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
        for (final (i, screen) in [
          HomeScreen(key: ValueKey('home$_today'), store: store),
          StatsScreen(key: ValueKey('stats$_today'), store: store),
          SearchScreen(store: store),
          SettingsScreen(store: store),
        ].indexed)
          Cascade(active: _tab == i, child: screen),
      ]),
      // Nhường chỗ cho kết quả tìm kiếm khi bàn phím mở.
      bottomNavigationBar: MediaQuery.viewInsetsOf(context).bottom > 0
          ? null
          : DecoratedBox(
              decoration: BoxDecoration(
                color: c.card,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                boxShadow: [BoxShadow(color: c.shadow, blurRadius: 16, offset: const Offset(0, -4))],
              ),
              child: Material(
                type: MaterialType.transparency,
                child: SafeArea(
                  child: SizedBox(
                    height: 68,
                    child: Stack(children: [
                      // Vạch sáng trượt tới tab đang mở; ô giữa là nút (+).
                      AnimatedAlign(
                        duration: const Duration(milliseconds: 450),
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
                        item(0, 'Trang chủ', PhosphorIconsRegular.house, PhosphorIconsFill.house),
                        item(1, 'Thống kê', PhosphorIconsRegular.chartPieSlice, PhosphorIconsFill.chartPieSlice),
                        Expanded(
                          child: Center(
                            child: Tooltip(
                              message: 'Thêm khoản',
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
                        item(2, 'Tìm kiếm', PhosphorIconsRegular.magnifyingGlass, PhosphorIconsFill.magnifyingGlass),
                        item(3, 'Cài đặt', PhosphorIconsRegular.gearSix, PhosphorIconsFill.gearSix),
                      ]),
                    ]),
                  ),
                ),
              ),
            ),
    );
  }
}

Widget themedApp(Widget home, [AppStore? store]) => ListenableBuilder(
      listenable: Listenable.merge([store]),
      builder: (_, _) => MaterialApp(
        title: 'Sổ Thu Chi',
        debugShowCheckedModeBanner: false,
        locale: const Locale('vi'),
        supportedLocales: const [Locale('vi')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: _light,
        darkTheme: _dark,
        themeMode: themeModeOf(store),
        builder: (context, child) => AnnotatedRegion(value: overlayOf(context), child: child!),
        home: home,
      ),
    );

final _light = appTheme(Brightness.light);
final _dark = appTheme(Brightness.dark);
