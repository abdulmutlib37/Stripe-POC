import 'package:flutter/material.dart';
import '../models/product.dart';
import '../services/stripe_service.dart';
import '../widgets/product_card.dart';

class ProductListScreen extends StatelessWidget {
  const ProductListScreen({super.key});

  Future<void> _handlePurchase(BuildContext context, Product product) async {
    final result = await StripeService.instance.processPayment(
      amountInCents: product.priceInCents,
      currency: product.currency,
      description: product.name,
      // Optional: pass metadata useful for your backend / Stripe dashboard
      metadata: {
        'product_id': product.id,
        'product_name': product.name,
      },
    );

    if (!context.mounted) return;

    if (result.isSuccess) {
      _showSnackBar(context,
          '✅ Payment successful! You bought ${product.name}.', Colors.green);
    } else if (result.isCancelled) {
      _showSnackBar(context, '↩️ Payment cancelled.', Colors.orange);
    } else {
      _showSnackBar(
          context, '❌ ${result.errorMessage ?? "Payment failed."}', Colors.red);
    }
  }

  void _showSnackBar(BuildContext context, String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('🛒 Tech Store'),
        centerTitle: true,
        elevation: 0,
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header banner
          Container(
            width: double.infinity,
            color: Theme.of(context).colorScheme.primaryContainer,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Featured Products',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text('Stripe test mode — use card 4242 4242 4242 4242',
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: Colors.grey[700])),
              ],
            ),
          ),

          // Product list
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: sampleProducts.length,
              separatorBuilder: (_, __) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final product = sampleProducts[index];
                return ProductCard(
                  product: product,
                  onBuy: (p) => _handlePurchase(context, p),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}