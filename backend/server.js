const express = require('express');
const cors = require('cors');
require('dotenv').config();
const stripe = require('stripe')(process.env.STRIPE_SECRET_KEY);

const app = express();
app.use(express.json());
app.use(cors()); // allows Flutter app to call this server

// ─────────────────────────────────────────────
// POST /create-payment-intent
// Called by Flutter app when user taps Buy
// ─────────────────────────────────────────────
app.post('/create-payment-intent', async (req, res) => {
  try {
    const { amountInCents, currency, productId, productName, userId } = req.body;

    // ✅ Basic validation — never trust the app blindly
    if (!amountInCents || !currency) {
      return res.status(400).json({ error: 'amount and currency are required' });
    }

    // ✅ In real product: look up price from DB instead of trusting app
    // const product = await db.products.findById(productId);
    // const verifiedAmount = product.priceInCents;

    const paymentIntent = await stripe.paymentIntents.create({
      amount: amountInCents,
      currency: currency.toLowerCase(),
      metadata: {
        product_id: productId ?? '',
        product_name: productName ?? '',
        user_id: userId ?? '',
      },
    });

    // Only return client_secret — never the full paymentIntent
    res.json({ client_secret: paymentIntent.client_secret });

  } catch (error) {
    console.error('Stripe error:', error.message);
    res.status(500).json({ error: error.message });
  }
});

const PORT = process.env.PORT || 3000;
app.listen(PORT, () => console.log(`Server running on port ${PORT}`));