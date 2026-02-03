import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'database_helper.dart';
import 'pages/login_page.dart';
import 'pages/signup_page.dart';
import 'pages/home_page.dart';
import 'pages/stats_page.dart';
import 'pages/profile_page.dart';
import 'pages/group_expense_page.dart';
import 'pages/transactions_page.dart';
import 'pages/loan_page.dart';

import 'package:flutter/foundation.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (!kIsWeb) {
    await DatabaseHelper().database; // ❌ skip on web
  }

  final prefs = await SharedPreferences.getInstance();
  final isDarkMode = prefs.getBool('isDarkMode') ?? false;

  runApp(
    FinanceManagerApp(
      initialThemeMode:
          isDarkMode ? ThemeMode.dark : ThemeMode.light,
    ),
  );
}


class FinanceManagerApp extends StatefulWidget {
  final ThemeMode initialThemeMode;

  const FinanceManagerApp({super.key, required this.initialThemeMode});

  @override
  State<FinanceManagerApp> createState() => _FinanceManagerAppState();
}

class _FinanceManagerAppState extends State<FinanceManagerApp> {
  late ThemeMode _themeMode;

  @override
  void initState() {
    super.initState();
    _themeMode = widget.initialThemeMode;
  }

  void _toggleTheme() async {
    setState(() {
      _themeMode = _themeMode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isDarkMode', _themeMode == ThemeMode.dark);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BudgetTer',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(primarySwatch: Colors.green),
      darkTheme: ThemeData.dark().copyWith(
        primaryColor: Colors.green,
        colorScheme: const ColorScheme.dark(primary: Colors.green),
      ),
      themeMode: _themeMode,
      initialRoute: '/home',
      routes: {
        '/login': (context) => LoginPage(),
        '/signup': (context) => SignupPage(),
        '/home': (context) => HomePage(onThemeToggle: _toggleTheme),
        '/stats': (context) => StatsPage(),
        '/profile': (context) => ProfilePage(),
        '/group-expense': (context) => GroupExpensePage(),
        '/transactions': (context) => TransactionsPage(),
        '/loans': (context) => LoanPage(),
      },
    );
  }
}
