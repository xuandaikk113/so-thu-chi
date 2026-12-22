import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:sqflite/sqflite.dart';

import 'backup.dart';
import 'screens/home.dart';
import 'screens/search.dart';
import 'screens/settings.dart';
import 'screens/stats.dart';
import 'store.dart';
import 'text.dart';
import 'widgets.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    runApp(themedApp(AppShell(store: await AppStore.open('${await getDatabasesPath()}/so_thu_chi.db'))));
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
    Widget item(int i, String label, IconData icon, IconData active) => Expanded(
          child: Semantics(
            selected: _tab == i,
            button: true,
            child: InkWell(
              onTap: () {
                FocusScope.of(context).unfocus();
                setState(() => _tab = i);
              },
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(_tab == i ? active : icon, color: _tab == i ? Colors.black : muted),
                  Text(label,
                      style: TextStyle(
                          fontSize: 12,
                          color: _tab == i ? Colors.black : muted,
                          fontWeight: _tab == i ? FontWeight.w700 : null)),
                ],
              ),
            ),
          ),
        );
    return Scaffold(
      resizeToAvoidBottomInset: false,
      body: IndexedStack(index: _tab, children: [
        HomeScreen(key: ValueKey('home$_today'), store: store),
        StatsScreen(key: ValueKey('stats$_today'), store: store),
        SearchScreen(store: store),
        SettingsScreen(store: store),
      ]),
      // Nhường chỗ cho kết quả tìm kiếm khi bàn phím mở.
      bottomNavigationBar: MediaQuery.viewInsetsOf(context).bottom > 0 ? null : Material(
        color: Colors.white,
        elevation: 8,
        child: SafeArea(
          child: SizedBox(
            height: 64,
            child: Row(children: [
              item(0, 'Trang chủ', PhosphorIconsRegular.house, PhosphorIconsFill.house),
              item(1, 'Thống kê', PhosphorIconsRegular.chartPieSlice, PhosphorIconsFill.chartPieSlice),
              Expanded(
                child: Center(
                  child: IconButton.filled(
                    tooltip: 'Thêm khoản',
                    iconSize: 28,
                    padding: const EdgeInsets.all(13),
                    style: IconButton.styleFrom(backgroundColor: brand, foregroundColor: Colors.black),
                    onPressed: () => openEdit(context, store),
                    icon: const Icon(PhosphorIconsBold.plus),
                  ),
                ),
              ),
              item(2, 'Tìm kiếm', PhosphorIconsRegular.magnifyingGlass, PhosphorIconsFill.magnifyingGlass),
              item(3, 'Cài đặt', PhosphorIconsRegular.gearSix, PhosphorIconsFill.gearSix),
            ]),
          ),
        ),
      ),
    );
  }
}

Widget themedApp(Widget home) => MaterialApp(
      title: 'Sổ Thu Chi',
      debugShowCheckedModeBanner: false,
      locale: const Locale('vi'),
      supportedLocales: const [Locale('vi')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
            seedColor: brand, primary: Colors.black, onPrimary: brand, surface: Colors.white,
            surfaceContainerLow: Colors.white, surfaceContainerHigh: Colors.white),
        scaffoldBackgroundColor: Colors.white,
        appBarTheme: const AppBarTheme(
          backgroundColor: brand,
          foregroundColor: Colors.black,
          centerTitle: true,
          scrolledUnderElevation: 0,
          titleTextStyle: TextStyle(color: Colors.black, fontSize: 19, fontWeight: FontWeight.w700),
        ),
      ),
      home: home,
    );
