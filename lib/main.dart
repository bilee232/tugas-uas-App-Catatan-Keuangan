import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'login.dart';
import 'mainPage.dart';

final navigatorKey = GlobalKey<NavigatorState>();
const Duration sesiTimeout = Duration(minutes: 2);

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: 'https://wqcnprbdnffccuepnxjz.supabase.co',
    anonKey:
        'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6IndxY25wcmJkbmZmY2N1ZXBueGp6Iiwicm9sZSI6ImFub24iLCJpYXQiOjE3ODE0NDIzMDUsImV4cCI6MjA5NzAxODMwNX0.0YqSh-T4gAIYrhs2i6KPe-ZTwWEFmBRxpFP1FAo1lv8',
  );

  final prefs = await SharedPreferences.getInstance();

  // Cek apakah sesi sudah lewat batas waktu sejak terakhir ditutup
  final lastPaused = prefs.getInt('last_paused');
  if (lastPaused != null) {
    final selisih = DateTime.now().millisecondsSinceEpoch - lastPaused;
    if (selisih > sesiTimeout.inMilliseconds) {
      await prefs.remove('logged_in_user');
    }
  }

  final loggedInUser = prefs.getString('logged_in_user');

  runApp(MyApp(startLoggedIn: loggedInUser != null));
}

class MyApp extends StatefulWidget {
  final bool startLoggedIn;
  const MyApp({super.key, required this.startLoggedIn});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) async {
    final prefs = await SharedPreferences.getInstance();

    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      await prefs.setInt('last_paused', DateTime.now().millisecondsSinceEpoch);
    }

    if (state == AppLifecycleState.resumed) {
      final lastPaused = prefs.getInt('last_paused');
      if (lastPaused != null) {
        final selisih = DateTime.now().millisecondsSinceEpoch - lastPaused;
        if (selisih > sesiTimeout.inMilliseconds) {
          await prefs.remove('logged_in_user');
          navigatorKey.currentState?.pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => const Login()),
            (route) => false,
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      home: widget.startLoggedIn ? const MainPage() : const Login(),
    );
  }
}
