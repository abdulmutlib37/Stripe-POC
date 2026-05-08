// ─────────────────────────────────────────────────────────────
// Product Model
// Simple data class. Prices are stored in the SMALLEST currency
// unit (cents for USD, paise for PKR, etc.) — this is what
// Stripe expects. Never send decimal amounts to Stripe.
// ─────────────────────────────────────────────────────────────

class Product {
  final String id;
  final String name;
  final String description;
  final String emoji; // used as product "image" in POC
  final int priceInCents; // e.g. $29.99 → 2999
  final String currency; // lowercase ISO: "usd", "pkr", etc.

  const Product({
    required this.id,
    required this.name,
    required this.description,
    required this.emoji,
    required this.priceInCents,
    required this.currency,
  });

  /// Display-friendly price string, e.g. "$29.99"
  String get formattedPrice {
    final symbol = _currencySymbol(currency);
    final amount = priceInCents / 100;
    return '$symbol${amount.toStringAsFixed(2)}';
  }

  String _currencySymbol(String currency) {
    const symbols = {
      'usd': '\$',
      'eur': '€',
      'gbp': '£',
      'pkr': '₨',
    };
    return symbols[currency.toLowerCase()] ?? currency.toUpperCase();
  }
}

// ─────────────────────────────────────────────────────────────
// Sample product catalogue — swap these out for real products
// ─────────────────────────────────────────────────────────────
final List<Product> sampleProducts = [
  const Product(
    id: 'prod_001',
    name: 'Noise-Cancelling Headphones',
    description: 'Premium over-ear headphones with 40hr battery life.',
    emoji: '🎧',
    priceInCents: 29999, // $299.99
    currency: 'usd',
  ),
  const Product(
    id: 'prod_002',
    name: 'Mechanical Keyboard',
    description: 'Compact TKL layout with Cherry MX switches.',
    emoji: '⌨️',
    priceInCents: 14999, // $149.99
    currency: 'usd',
  ),
  const Product(
    id: 'prod_003',
    name: 'Desk Lamp (Smart)',
    description: 'App-controlled LED lamp with colour temperature control.',
    emoji: '💡',
    priceInCents: 4999, // $49.99
    currency: 'usd',
  ),
  const Product(
    id: 'prod_004',
    name: 'Wireless Charger Pad',
    description: '15W fast-charge compatible with Qi devices.',
    emoji: '🔋',
    priceInCents: 2999, // $29.99
    currency: 'usd',
  ),
  const Product(
    id: 'prod_005',
    name: 'USB-C Hub (7-in-1)',
    description: 'HDMI 4K, USB-A ×3, SD card, PD charging port.',
    emoji: '🔌',
    priceInCents: 5999, // $59.99
    currency: 'usd',
  ),
  const Product(
    id: 'prod_006',
    name: 'Ergonomic Mouse',
    description: 'Vertical grip design to reduce wrist strain.',
    emoji: '🖱️',
    priceInCents: 7999, // $79.99
    currency: 'usd',
  ),
];