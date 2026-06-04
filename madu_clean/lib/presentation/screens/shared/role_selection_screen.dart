import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/namma_models.dart';
import '../../state/app_state.dart';
import '../citizen/citizen_shell.dart';
import '../vendor/vendor_shell.dart';

class RoleSelectionScreen extends StatelessWidget {
  const RoleSelectionScreen({super.key});

  static const _citizenProfile = 'Akash';
  static const _vendorProfile = 'Green Compost Solutions';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(28, 72, 28, 34),
              children: [
                Text(
                  'Welcome!',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                        color: AppColors.ink,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.8,
                      ),
                ),
                const SizedBox(height: 12),
                Text(
                  'How would you like to use\nMadu_Clean?',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: const Color(0xFF647083),
                        fontWeight: FontWeight.w600,
                        height: 1.35,
                      ),
                ),
                const SizedBox(height: 72),
                _FigmaRoleCard(
                  title: "I'm a\nCitizen",
                  subtitle: 'Report\nwaste and\ntrack\ncleanliness',
                  icon: Icons.person_outline_rounded,
                  accent: const Color(0xFF12B886),
                  background: Colors.white,
                  onTap: () =>
                      _openRole(context, AppRole.citizen, _citizenProfile),
                ),
                const SizedBox(height: 30),
                _FigmaRoleCard(
                  title: "I'm a\nVendor",
                  subtitle: 'Collect\nrecyclables\nand manage\npickups',
                  icon: Icons.business_rounded,
                  accent: const Color(0xFF0EA5E9),
                  background: const Color(0xFFEAF8FF),
                  onTap: () =>
                      _openRole(context, AppRole.vendor, _vendorProfile),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openRole(BuildContext context, AppRole role, String profileName) {
    context.read<AppState>()
      ..selectDemoProfile(profileName)
      ..selectRole(role);
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => role == AppRole.citizen
            ? const CitizenShell()
            : const VendorShell(),
      ),
    );
  }
}

class _FigmaRoleCard extends StatelessWidget {
  const _FigmaRoleCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.background,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final Color background;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: background,
      borderRadius: BorderRadius.circular(26),
      elevation: 14,
      shadowColor: Colors.black.withOpacity(0.08),
      child: InkWell(
        borderRadius: BorderRadius.circular(26),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 220),
          padding: const EdgeInsets.fromLTRB(38, 34, 34, 34),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: const Color(0xFFE2E8F0), width: 1.4),
          ),
          child: Row(
            children: [
              Container(
                width: 90,
                height: 90,
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: accent.withOpacity(0.18),
                      blurRadius: 26,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: Icon(icon, color: Colors.white, size: 44),
              ),
              const SizedBox(width: 28),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      title,
                      style:
                          Theme.of(context).textTheme.headlineSmall?.copyWith(
                                color: AppColors.ink,
                                fontWeight: FontWeight.w900,
                                height: 1.22,
                              ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: const Color(0xFF647083),
                            fontWeight: FontWeight.w800,
                            height: 1.45,
                          ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_rounded, color: accent, size: 32),
            ],
          ),
        ),
      ),
    );
  }
}
