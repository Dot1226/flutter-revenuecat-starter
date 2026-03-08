# Security Boundaries

What's safe to put in your Flutter app, and what must stay server-side.

---

## RevenueCat API Keys — Safe Client-Side

RevenueCat's public SDK keys (`appl_*`, `goog_*`, `rcb_*`) are **safe to include in your app bundle**.
They are designed to be public-facing and provide no elevated access.

```dart
// ✅ Safe — these are public API keys
PurchasesConfiguration('appl_YOUR_IOS_KEY')
PurchasesConfiguration('goog_YOUR_ANDROID_KEY')
```

---

## What Must NEVER Be Client-Side

| Secret | Why |
|---|---|
| RevenueCat **Secret API Key** (starts with `sk_`) | Full dashboard access — create/delete entitlements, read all subscriber data |
| RevenueCat **Webhook secret** | Used to verify webhook payloads server-side only |
| App Store **shared secret** | Receipt validation — server-side only |
| Stripe **secret key** | Never in a client |
| Any database credentials | Obviously |

The Secret API Key is different from the public SDK key. It lives in your RevenueCat dashboard under **API Keys → Secret Keys**. It goes in your backend, never your app.

---

## Webhook Verification

If you're listening to RevenueCat webhooks (subscription renewals, cancellations, billing issues), validate the webhook signature server-side before acting on it:

```python
# Python example — your backend, not your app
import hmac, hashlib

def verify_webhook(payload: bytes, signature: str, secret: str) -> bool:
    expected = hmac.new(
        secret.encode(),
        payload,
        hashlib.sha256
    ).hexdigest()
    return hmac.compare_digest(expected, signature)
```

---

## Entitlement Verification

For most apps, client-side entitlement checking (`Purchases.getCustomerInfo()`) is sufficient.
RevenueCat validates receipts server-side before granting entitlements.

**For high-value gated content** (large file downloads, one-time unlocks), verify server-side:

```
Client → Your server → RevenueCat REST API → Confirm entitlement → Serve content
```

Use the [RevenueCat REST API](https://www.revenuecat.com/docs/api-v1) with your Secret API Key on your backend.

---

## User Data

RevenueCat stores minimal PII by default. If your app handles GDPR/CCPA:

- Use RevenueCat's [data deletion API](https://www.revenuecat.com/docs/customers/user-ids#deleting-users) to delete subscriber records when requested
- Set `appUserID` to your own anonymized ID rather than email addresses
- Review RevenueCat's [privacy documentation](https://www.revenuecat.com/privacy) for data residency details
