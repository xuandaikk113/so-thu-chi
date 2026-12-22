import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:sqflite/sqflite.dart';

import 'store.dart';
import 'widgets.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = await AppStore.open('${await getDatabasesPath()}/so_thu_chi.db');
  runApp(themedApp(Text('$store')));
}

Widget themedApp(Widget home) => MaterialApp(
      title: 'Sổ Thu Chi',
      debugShowCheckedModeBanner: false,
      locale: const Locale('vi'),
      supportedLocales: const [Locale('vi')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
            seedColor: brand, primary: Colors.black, onPrimary: brand, surface: Colors.white),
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
