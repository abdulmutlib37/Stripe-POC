// ─────────────────────────────────────────────────────────────
// StripeService — Portable Payment Service
//
// HOW TO TRANSFER TO YOUR REAL PRODUCT:
//   1. Copy this file into your product's lib/services/ folder.
//   2. Make sure flutter_stripe and http are in your pubspec.yaml.
//   3. Call StripeService.instance.initialize() once in main().
//   4. Replace _createPaymentIntentFromStripe() with a call to
//      YOUR backend endpoint that creates a PaymentIntent and
//      returns the client_secret. The rest of the file stays
//      exactly the same.
//
// ⚠️  POC vs PRODUCTION difference:
//     In this POC, _createPaymentIntentFromStripe() calls Stripe
//     directly using the secret key (fine for local testing).
//     In production, this call MUST go through your backend so
//     the secret key never leaves your server.
// ─────────────────────────────────────────────────────────────

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

// ── Result type ───────────────────────────────────────────────
enum PaymentStatus { success, cancelled, failed }

class PaymentResult {
  final PaymentStatus status;
  final String? errorMessage;

  const PaymentResult._({required this.status, this.errorMessage});

  factory PaymentResult.success() =>
      const PaymentResult._(status: PaymentStatus.success);

  factory PaymentResult.cancelled() =>
      const PaymentResult._(status: PaymentStatus.cancelled);

  factory PaymentResult.failed(String message) =>
      PaymentResult._(status: PaymentStatus.failed, errorMessage: message);

  bool get isSuccess => status == PaymentStatus.success;
  bool get isCancelled => status == PaymentStatus.cancelled;
  bool get isFailed => status == PaymentStatus.failed;

  @override
  String toString() => 'PaymentResult($status, error: $errorMessage)';
}

// ── StripeService ─────────────────────────────────────────────
class StripeService {
  StripeService._(); // private constructor — use instance
  static final StripeService instance = StripeService._();

  // ── Initialization ──────────────────────────────────────────
  // Call once in main() BEFORE runApp().
  //
  // In your real product:
  //   Pass publishableKey from your own config/env system.
  //   The merchantDisplayName appears on the payment sheet.
  Future<void> initialize({
    String? publishableKey,
    String merchantDisplayName = 'My Store',
  }) async {
    final key = publishableKey ??
        dotenv.env['STRIPE_PUBLISHABLE_KEY'] ??
        (throw Exception(
            'STRIPE_PUBLISHABLE_KEY not set. Pass it explicitly or add it to .env'));

    Stripe.publishableKey = key;
    Stripe.merchantIdentifier = 'merchant.com.yourapp'; // for Apple Pay
    await Stripe.instance.applySettings();

    debugPrint('[StripeService] Initialized ✓');
  }

  // ── Public entry point ──────────────────────────────────────
  // Call this from your UI. Pass amount in CENTS and the currency code.
  //
  // Example:
  //   final result = await StripeService.instance.processPayment(
  //     amountInCents: 2999,   // $29.99
  //     currency: 'usd',
  //     description: 'Wireless Charger',
  //   );
  Future<PaymentResult> processPayment({
    required int amountInCents,
    required String currency,
    String? description,
    Map<String, dynamic>? metadata, // optional: pass order ID, user ID, etc.
  }) async {
    try {
      // Step 1: Get client_secret from backend (or Stripe directly in POC)
      final clientSecret = await _createPaymentIntent(
        amountInCents: amountInCents,
        currency: currency,
        description: description,
        metadata: metadata,
      );

      // Step 2: Configure the Payment Sheet
      await _initPaymentSheet(
        clientSecret: clientSecret,
        currency: currency,
      );

      // Step 3: Present the Payment Sheet to the user
      await Stripe.instance.presentPaymentSheet();

      debugPrint('[StripeService] Payment succeeded ✓');
      return PaymentResult.success();
    } on StripeException catch (e) {
      // User cancelled or card was declined
      if (e.error.code == FailureCode.Canceled) {
        debugPrint('[StripeService] Payment cancelled by user');
        return PaymentResult.cancelled();
      }
      final msg = e.error.localizedMessage ?? 'Payment failed';
      debugPrint('[StripeService] StripeException: $msg');
      return PaymentResult.failed(msg);
    } catch (e) {
      debugPrint('[StripeService] Unexpected error: $e');
      return PaymentResult.failed('An unexpected error occurred');
    }
  }

  // ── Step 1: Create PaymentIntent ────────────────────────────
  // ┌─────────────────────────────────────────────────────────┐
  // │  POC VERSION: Calls Stripe API directly (uses secret    │
  // │  key in the app). Safe only for local testing.          │
  // │                                                         │
  // │  PRODUCTION: Replace the body of this method with an    │
  // │  HTTP POST to your own backend, e.g.:                   │
  // │                                                         │
  // │  final res = await http.post(                           │
  // │    Uri.parse('https://yourapi.com/create-intent'),      │
  // │    headers: {'Authorization': 'Bearer $userToken'},     │
  // │    body: jsonEncode({                                    │
  // │      'amount': amountInCents,                           │
  // │      'currency': currency,                              │
  // │    }),                                                   │
  // │  );                                                     │
  // │  return jsonDecode(res.body)['client_secret'];          │
  // └─────────────────────────────────────────────────────────┘
  Future<String> _createPaymentIntent({
    required int amountInCents,
    required String currency,
    String? description,
    Map<String, dynamic>? metadata,
  }) async {
    final secretKey = dotenv.env['STRIPE_SECRET_KEY'] ??
        (throw Exception('STRIPE_SECRET_KEY not set in .env'));

    final body = {
      'amount': amountInCents.toString(),
      'currency': currency.toLowerCase(),
      if (description != null) 'description': description,
      'payment_method_types[]': 'card',
      // Spread metadata as flat key-value pairs the way Stripe expects
      if (metadata != null)
        ...metadata.map((k, v) => MapEntry('metadata[$k]', v.toString())),
    };

    final response = await http.post(
      Uri.parse('https://api.stripe.com/v1/payment_intents'),
      headers: {
        'Authorization': 'Bearer $secretKey',
        'Content-Type': 'application/x-www-form-urlencoded',
      },
      body: body,
    );

    if (response.statusCode != 200) {
      final error = jsonDecode(response.body)['error'];
      throw Exception('[Stripe] ${error['message']}');
    }

    final data = jsonDecode(response.body);
    return data['client_secret'] as String;
  }

  // ── Step 2: Initialize Payment Sheet ───────────────────────
  Future<void> _initPaymentSheet({
    required String clientSecret,
    required String currency,
  }) async {
    await Stripe.instance.initPaymentSheet(
      paymentSheetParameters: SetupPaymentSheetParameters(
        paymentIntentClientSecret: clientSecret,
        merchantDisplayName: 'My Store', // shown on the payment sheet
        // Apple Pay / Google Pay — uncomment when you have them configured
        // googlePay: PaymentSheetGooglePay(
        //   merchantCountryCode: 'US',
        //   testEnv: true,
        //   currencyCode: currency,
        // ),
        // applePay: PaymentSheetApplePay(merchantCountryCode: 'US'),
        style: ThemeMode.system, // follows device theme
        appearance: const PaymentSheetAppearance(
          colors: PaymentSheetAppearanceColors(
            primary: Color(0xFF6750A4), // match your app's primary color
          ),
        ),
      ),
    );
  }
}