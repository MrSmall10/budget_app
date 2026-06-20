import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/transaction_provider.dart';
import 'providers/settings_provider.dart';
import 'screens/home_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => TransactionProvider()..loadTransactions(),
        ),
        ChangeNotifierProvider(create: (_) => SettingsProvider()),
      ],
      child: Consumer2<SettingsProvider, TransactionProvider>(
        builder: (context, settings, transactions, child) {
          return MaterialApp(
            title: 'MoneyTalks',
            debugShowCheckedModeBanner: false,
            theme: _buildTheme(settings.accentColor, brightness: Brightness.light),
            darkTheme: _buildTheme(settings.accentColor, brightness: Brightness.dark),
            themeMode: settings.themeMode,
            home: const HomeScreen(),
            localizationsDelegates: const [
              DefaultMaterialLocalizations.delegate,
              DefaultWidgetsLocalizations.delegate,
            ],
            supportedLocales: const [Locale('ru', 'RU'), Locale('en', 'US')],
          );
        },
      ),
    );
  }

  ThemeData _buildTheme(Color accentColor, {required Brightness brightness}) {
    return ThemeData(
      brightness: brightness,
      colorScheme: ColorScheme.fromSeed(
        seedColor: accentColor,
        brightness: brightness,
      ),
      useMaterial3: true,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        titleTextStyle: TextStyle(
          color: brightness == Brightness.light ? Colors.black87 : Colors.white,
          fontSize: 20,
          fontWeight: FontWeight.w600,
        ),
        iconTheme: IconThemeData(
          color: brightness == Brightness.light ? Colors.black87 : Colors.white,
        ),
      ),
      // ✅ Исправлено: CardThemeData вместо CardTheme
      cardTheme: CardThemeData(
        color: brightness == Brightness.light ? Colors.white : Colors.grey[850],
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: InputBorder.none,
        filled: true,
        fillColor: brightness == Brightness.light ? Colors.grey[100] : Colors.grey[800],
      ),
    );
  }
}