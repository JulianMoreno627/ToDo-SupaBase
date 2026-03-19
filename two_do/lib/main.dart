import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// ✅ Import con package name explícito — evita el error "not defined"
import 'package:two_do/presentation/screens/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await dotenv.load(fileName: '.env');

  await Supabase.initialize(
    url: dotenv.env['SUPABASE_URL']!,
    anonKey: dotenv.env['SUPABASE_ANON_KEY']!,
  );

  runApp(const TwoDoApp());
}

class TwoDoApp extends StatelessWidget {
  const TwoDoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TWO DO',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1DB88E),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF5F7FA),
      ),
      // ✅ const es válido porque HomeScreen extiende StatefulWidget correctamente
      home: const HomeScreen(),
    );
  }
}