import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'paywall_provider.dart';

/// Production paywall screen. Drop into any Navigator route or show as a sheet.
///
/// Usage:
///   Navigator.push(context, MaterialPageRoute(builder: (_) => const PaywallScreen()));
///   // or
///   showModalBottomSheet(context: context, builder: (_) => const PaywallScreen());
class PaywallScreen extends StatelessWidget {
  const PaywallScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => PaywallProvider()..load(),
      child: const _PaywallContent(),
    );
  }
}

class _PaywallContent extends StatelessWidget {
  const _PaywallContent();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<PaywallProvider>();

    // Auto-dismiss on successful purchase
    if (vm.purchased) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.of(context).pop(true);
      });
    }

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 16),
              _HeroSection(),
              const SizedBox(height: 32),
              _FeatureList(),
              const SizedBox(height: 32),
              if (vm.isLoading)
                const Center(child: CircularProgressIndicator())
              else
                _PlanSelector(packages: vm.packages),
              const SizedBox(height: 32),
              _CTASection(),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

// ─── Hero ─────────────────────────────────────────────────────────────────────

class _HeroSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Icon(Icons.star_rounded, size: 56, color: Colors.amber),
        const SizedBox(height: 16),
        const Text(
          'Go Pro',
          style: TextStyle(
            color: Colors.white,
            fontSize: 32,
            fontWeight: FontWeight.bold,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          'Unlock everything. Cancel anytime.',
          style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 16),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

// ─── Features ─────────────────────────────────────────────────────────────────

class _FeatureList extends StatelessWidget {
  static const _features = [
    (Icons.all_inclusive_rounded, 'Unlimited access to all features'),
    (Icons.sync_rounded, 'Syncs across all your devices'),
    (Icons.block_rounded, 'No ads, ever'),
    (Icons.support_agent_rounded, 'Priority support'),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: _features.map((f) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          children: [
            Icon(f.$1, color: Colors.greenAccent, size: 22),
            const SizedBox(width: 12),
            Text(f.$2, style: const TextStyle(color: Colors.white, fontSize: 15)),
          ],
        ),
      )).toList(),
    );
  }
}

// ─── Plan Selector ────────────────────────────────────────────────────────────

class _PlanSelector extends StatelessWidget {
  final List<Package> packages;
  const _PlanSelector({required this.packages});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<PaywallProvider>();

    return Column(
      children: packages.map((pkg) {
        final isSelected = vm.selectedPackage?.identifier == pkg.identifier;
        final isAnnual = pkg.packageType == PackageType.annual;

        return GestureDetector(
          onTap: () => vm.selectPackage(pkg),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isSelected
                  ? Colors.deepPurple.withOpacity(0.3)
                  : Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected ? Colors.deepPurpleAccent : Colors.transparent,
                width: 2,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            pkg.storeProduct.localizedTitle,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                            ),
                          ),
                          if (isAnnual) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.amber.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                'BEST VALUE',
                                style: TextStyle(
                                  color: Colors.amber,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        pkg.storeProduct.localizedDescription,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.5),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  pkg.localizedPriceString,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

// ─── CTA ──────────────────────────────────────────────────────────────────────

class _CTASection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final vm = context.watch<PaywallProvider>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ElevatedButton(
          onPressed: vm.isPurchasing ? null : vm.purchase,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.deepPurpleAccent,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: vm.isPurchasing
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                )
              : Text(
                  vm.ctaLabel,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
        ),
        if (vm.trialDescription != null) ...[
          const SizedBox(height: 8),
          Text(
            vm.trialDescription!,
            style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 12),
            textAlign: TextAlign.center,
          ),
        ],
        const SizedBox(height: 16),
        TextButton(
          onPressed: vm.isPurchasing ? null : vm.restore,
          child: Text(
            'Restore Purchase',
            style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 13),
          ),
        ),
        if (vm.error != null) ...[
          const SizedBox(height: 8),
          Text(
            vm.error!,
            style: const TextStyle(color: Colors.redAccent, fontSize: 13),
            textAlign: TextAlign.center,
          ),
        ],
      ],
    );
  }
}
