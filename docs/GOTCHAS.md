# 8 Flutter + RevenueCat Gotchas

Flutter's cross-platform nature introduces specific failure modes that iOS-only or Android-only guides don't warn you about.

---

## 1. Android launchMode breaks purchases

If your `MainActivity` has `android:launchMode="singleTask"` or `"singleInstance"`, purchases will silently cancel when the user leaves your app to verify payment in their banking app.

**Fix:** Set to `standard` or `singleTop` in `AndroidManifest.xml`:

```xml
<activity
    android:name=".MainActivity"
    android:launchMode="singleTop" />
```

This is the #1 Android-specific RC issue. Easy to miss because it only breaks for certain payment methods (usually bank-redirect payment methods, common outside the US).

---

## 2. RevenueCat Paywalls require FlutterFragmentActivity

If you're using RevenueCat's built-in Paywall UI (not this repo's custom paywall), your `MainActivity` must extend `FlutterFragmentActivity`, not `FlutterActivity`:

```kotlin
// MainActivity.kt
import io.flutter.embedding.android.FlutterFragmentActivity

class MainActivity : FlutterFragmentActivity()
```

Forgetting this produces a runtime crash on Android when the paywall tries to render.

---

## 3. iOS deployment target must be 11.0+

Flutter doesn't set the iOS deployment target automatically. If your `Podfile` targets iOS 9 or 10, RevenueCat will fail at pod install with cryptic errors.

**Fix:** In `ios/Podfile`:
```ruby
platform :ios, '13.0'  # 13.0+ recommended
```

---

## 4. Type conflicts with other packages

`purchases_flutter` exports types like `Package`, `CustomerInfo`, etc. Several popular packages export identically-named types. If you get ambiguous type errors:

```dart
// Add an alias
import 'package:purchases_flutter/purchases_flutter.dart' as rc;

// Reference types with prefix
final info = rc.CustomerInfo;
final pkg = rc.Package;
```

---

## 5. Web billing is completely separate from mobile IAP

On web, RevenueCat uses Stripe (via Web Billing), not App Store or Play Store. Products must be configured in a separate "Web Billing App" in your RC dashboard. The entitlement system is shared — a web subscriber gets the same entitlements as a mobile subscriber — but product setup is not shared.

Don't assume products configured for iOS/Android work on web. They won't.

---

## 6. Entitlement timing differs between platforms

- **iOS sandbox:** Entitlement activation can lag 2–5 seconds after purchase returns
- **Android test track:** Usually instant
- **Web:** Instant (Stripe webhook → RC → SDK)

Always use `await Purchases.getCustomerInfo()` to re-verify after purchase. Don't rely solely on the `CustomerInfo` returned from `purchasePackage()` — it can be stale on iOS.

---

## 7. `purchaseCancelledError` is not an error

When a user backs out of the App Store or Play Store payment sheet, RevenueCat throws a `PlatformException` with error code `purchaseCancelledError`. This is user intent, not a failure — don't show an error dialog.

```dart
on PlatformException catch (e) {
  final code = PurchasesErrorHelper.getErrorCode(e);
  if (code == PurchasesErrorCode.purchaseCancelledError) {
    return; // user tapped back — just close the paywall
  }
  // actual error — show message
}
```

---

## 8. Hot reload breaks Purchases configuration

`Purchases.configure()` should only be called once per app lifecycle. Hot reload in Flutter development can trigger it multiple times, causing `"Purchases is already configured"` warnings or unexpected state.

**Fix:** Wrap with a guard or call configure only in `main()`, never in a widget's `initState`:

```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await PurchaseManager.configure(); // once, here
  runApp(const MyApp());
}
```

---

*Hit something not listed here? Open an issue.*
