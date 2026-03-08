import 'dart:io';
import 'package:flutter/material.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:flutter_revenuecat_starter/purchases/purchase_manager.dart';
import 'package:flutter_revenuecat_starter/paywall/paywall_screen.dart';
import 'package:flutter_revenuecat_starter/entitlements/entitlement_service.dart';

/// Example app demonstrating the complete golden path:
/// Free user → Paywall → Purchase/Restore → Entitlement unlock
///
/// To run:
///   1. Replace API keys in PurchaseManager.configure()
///   2. flutter run
///
/// The app shows the current entitlement state and lets you trigger
/// the paywall to test the full purchase flow in sandbox.

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await PurchaseManager.configure();
  runApp(const ExampleApp());
}

class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RC Starter Example',
      theme: ThemeData.dark(useMaterial3: true),
      home: const HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  bool _isPro = false;
  bool _isLoading = true;
  String? _userId;

  @override
  void initState() {
    super.initState();
    _checkStatus();

    // React to live subscription changes (renewals, cancellations)
    Purchases.addCustomerInfoUpdateListener((info) {
      setState(() {
        _isPro = info.entitlements.active.containsKey('pro');
      });
    });
  }

  Future<void> _checkStatus() async {
    final isPro = await EntitlementService.isActive();
    final info = await Purchases.getCustomerInfo();
    setState(() {
      _isPro = isPro;
      _userId = info.originalAppUserId;
      _isLoading = false;
    });
  }

  Future<void> _openPaywall() async {
    final purchased = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const PaywallScreen()),
    );
    if (purchased == true) {
      await _checkStatus();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('RC Starter Example'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _checkStatus,
            tooltip: 'Refresh entitlement',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Status card
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: _isPro
                          ? Colors.green.withOpacity(0.15)
                          : Colors.white.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: _isPro ? Colors.greenAccent : Colors.white24,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              _isPro ? Icons.verified : Icons.lock_outline,
                              color: _isPro ? Colors.greenAccent : Colors.white38,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _isPro ? 'Pro — Active' : 'Free Tier',
                              style: TextStyle(
                                color: _isPro ? Colors.greenAccent : Colors.white70,
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                              ),
                            ),
                          ],
                        ),
                        if (_userId != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            'User ID: $_userId',
                            style: const TextStyle(
                              color: Colors.white38,
                              fontSize: 12,
                              fontFamily: 'monospace',
                            ),
                          ),
                        ],
                        const SizedBox(height: 8),
                        Text(
                          'Platform: ${Platform.isIOS ? "iOS" : Platform.isAndroid ? "Android" : "Other"}',
                          style: const TextStyle(color: Colors.white38, fontSize: 12),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 32),

                  // Gated feature demo
                  if (_isPro)
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.deepPurple.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('✨ Pro Feature Unlocked',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16)),
                          SizedBox(height: 8),
                          Text(
                            'This content is only visible to pro subscribers. '
                            'In your app, gate any feature or screen using EntitlementGate.',
                            style: TextStyle(color: Colors.white60, fontSize: 14),
                          ),
                        ],
                      ),
                    )
                  else
                    ElevatedButton.icon(
                      onPressed: _openPaywall,
                      icon: const Icon(Icons.star_rounded),
                      label: const Text('Upgrade to Pro'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.deepPurpleAccent,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),

                  const Spacer(),

                  // Debug info
                  const Text(
                    'Sandbox mode: purchases are free and do not charge real money.\n'
                    'Use the refresh button to re-check entitlement status.',
                    style: TextStyle(color: Colors.white24, fontSize: 12),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
    );
  }
}
