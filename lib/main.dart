import 'package:flutter/material.dart';
import 'services/stripe_service.dart';
import 'screens/product_list_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Stripe with publishable key from app config.
  // Keep the secret key only in backend/.env.
  await StripeService.instance.initialize(
    publishableKey: 'pk_test_51TUiXL06StN3VpsFj18j6CpdxOgLcsZgZkf1bpy84GqfSdJEMY0JR0wWdFcUCYXfuLs1d1XEmYTDeveR8tBBGMPS00AIreiSSI',
    merchantDisplayName: 'Tech Store', // shown on Apple Pay sheet
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Stripe POC',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF6750A4)),
        useMaterial3: true,
      ),
      home: const ProductListScreen(),
    );
  }
}