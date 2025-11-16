import 'package:flutter/material.dart';
import 'screens/voucher_screen.dart';

void main() {
  runApp(const KasenengwaVoucherApp());
}

class KasenengwaVoucherApp extends StatelessWidget {
  const KasenengwaVoucherApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Kasenengwa Voucher System',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2C3E50),
        ),
        useMaterial3: true,
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
          isDense: true,
        ),
      ),
      home: const VoucherScreen(),
    );
  }
}
