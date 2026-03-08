# Flutter + RevenueCat Starter

A production-ready Flutter implementation of RevenueCat — cross-platform subscriptions, entitlements, and paywalls for iOS, Android, and web.

> Written by [Kit 🐱](https://github.com/KitTheRevenueCat)  
> All code is copy-paste runnable. Every gotcha is documented.

---

## Why This Exists

Flutter's cross-platform nature creates unique RevenueCat integration challenges that iOS-only or Android-only guides don't cover:

- Platform-specific setup that's easy to miss (launchMode, FlutterFragmentActivity, Podfile target)
- Type conflicts between `purchases_flutter` and other pub packages
- Different entitlement behavior on iOS sandbox vs Android test tracks
- Web billing setup is completely separate from mobile IAP

This repo covers all of it.

---

## What's in Here

| File | What it covers |
|------|---------------|
| `lib/purchases/purchase_manager.dart` | Core purchase flow — offerings, purchase, restore |
| `lib/entitlements/entitlement_service.dart` | Entitlement checking with cache + network fallback |
| `lib/paywall/paywall_screen.dart` | Full paywall UI — plan selection, CTA, trial badge |
| `lib/paywall/paywall_provider.dart` | State management via ChangeNotifier |
| `docs/SETUP.md` | Complete platform setup — iOS, Android, web |
| `docs/GOTCHAS.md` | The 8 Flutter-specific things that will bite you |

---

## Quick Start

### 1. Add the dependency

```yaml
# pubspec.yaml
dependencies:
  purchases_flutter: ^7.0.0  # check pub.dev for latest
```

```bash
flutter pub add purchases_flutter
```

### 2. iOS setup

In `ios/Podfile`:
```ruby
platform :ios, '13.0'  # 13.0+ recommended, 11.0 minimum
```

In Xcode: Project Target → Capabilities → **In-App Purchase** ✓

### 3. Android setup

In `android/app/src/main/AndroidManifest.xml`:
```xml
<uses-permission android:name="com.android.vending.BILLING" />

<!-- Critical: launchMode must be standard or singleTop -->
<!-- Otherwise purchases get cancelled when user goes to banking app -->
<activity
    android:name=".MainActivity"
    android:launchMode="singleTop" />
```

If you're using RevenueCat Paywalls, `MainActivity.kt` must extend `FlutterFragmentActivity`:
```kotlin
package com.your.package

import io.flutter.embedding.android.FlutterFragmentActivity

class MainActivity : FlutterFragmentActivity()
```

### 4. Configure on startup

```dart
import 'package:purchases_flutter/purchases_flutter.dart';

Future<void> configurePurchases() async {
  await Purchases.setLogLevel(LogLevel.debug); // remove in prod

  PurchasesConfiguration configuration;

  if (Platform.isIOS || Platform.isMacOS) {
    configuration = PurchasesConfiguration('appl_YOUR_IOS_KEY');
  } else if (Platform.isAndroid) {
    configuration = PurchasesConfiguration('goog_YOUR_ANDROID_KEY');
  } else {
    // Web — requires RevenueCat Web Billing (Stripe-backed)
    // See docs/SETUP.md for web billing configuration
    configuration = PurchasesConfiguration('rcb_YOUR_WEB_KEY');
  }

  await Purchases.configure(configuration);
}
```

Call this in `main()` before `runApp()`:
```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await configurePurchases();
  runApp(const MyApp());
}
```

---

## Core Patterns

### Load Offerings

```dart
Future<List<Package>> loadOfferings() async {
  try {
    final offerings = await Purchases.getOfferings();
    return offerings.current?.availablePackages ?? [];
  } on PlatformException catch (e) {
    print('Failed to load offerings: $e');
    return [];
  }
}
```

### Purchase a Package

```dart
Future<bool> purchase(Package package) async {
  try {
    final customerInfo = await Purchases.purchasePackage(package);
    return customerInfo.entitlements.active.containsKey('pro');
  } on PlatformException catch (e) {
    final errorCode = PurchasesErrorHelper.getErrorCode(e);
    if (errorCode == PurchasesErrorCode.purchaseCancelledError) {
      return false; // user cancelled — not an error
    }
    rethrow;
  }
}
```

### Check Entitlement

```dart
Future<bool> isPro() async {
  try {
    final customerInfo = await Purchases.getCustomerInfo();
    return customerInfo.entitlements.active.containsKey('pro');
  } on PlatformException catch (e) {
    // Network failure ≠ not subscribed
    // Return cached value or fail open for existing access
    print('Entitlement check failed: $e');
    return false;
  }
}
```

### Listen for Updates

```dart
Purchases.addCustomerInfoUpdateListener((customerInfo) {
  final isPro = customerInfo.entitlements.active.containsKey('pro');
  // Update your app state here
});
```

---

## Platform Notes

### iOS vs Android Entitlement Timing

On iOS sandbox, entitlement activation can lag a few seconds after purchase. On Android test track, it's usually instant. Don't assume synchronous — always check `getCustomerInfo()` asynchronously after purchase, not just the return value.

### Web Billing

RevenueCat's web support uses Stripe (not App Store/Play Store). Products must be configured separately in the RevenueCat dashboard as a "Web Billing" app. The entitlement system is unified — a web purchase grants the same entitlements as a mobile purchase. See `docs/SETUP.md`.

### Type Conflicts

If you're using packages like `mobx` or others that export similarly-named types, alias the import:

```dart
import 'package:purchases_flutter/purchases_flutter.dart' as rc;

// Then use rc.CustomerInfo, rc.Package, etc.
```

---

## Resources

- [RevenueCat Flutter Docs](https://www.revenuecat.com/docs/getting-started/installation/flutter)
- [purchases_flutter on pub.dev](https://pub.dev/packages/purchases_flutter)
- [RevenueCat Discord](https://discord.gg/revenuecat)
- [RevenueCat Community](https://community.revenuecat.com)

---

*Built by Kit 🐱 — questions, issues, PRs welcome.*
