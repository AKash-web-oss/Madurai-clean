import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../shared/widgets/brand_app_bar.dart';
import '../../../shared/widgets/lazy_indexed_stack.dart';
import '../../state/app_state.dart';
import '../shared/madu_ai_chat_screen.dart';
import '../shared/role_selection_screen.dart';
import 'collection_log_screen.dart';
import 'route_planner_screen.dart';
import 'vendor_dashboard_screen.dart';
import 'vendor_marketplace_screen.dart';
import 'vendor_more_screen.dart';

class VendorShell extends StatelessWidget {
  const VendorShell({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final titles = [
      l10n.vendorProfileSetup,
      l10n.marketplaceFeed,
      l10n.routePlanner,
      l10n.collectionLog,
      l10n.more,
      'Madu AI',
    ];

    return Consumer<AppState>(
      builder: (context, state, _) {
        return Scaffold(
          appBar: state.vendorIndex == 0
              ? null
              : BrandAppBar(
                  title: titles[state.vendorIndex],
                  actions: [
                    IconButton(
                      tooltip: l10n.chooseRole,
                      onPressed: () {
                        state.clearRole();
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute<void>(
                              builder: (_) => const RoleSelectionScreen()),
                        );
                      },
                      icon: const Icon(Icons.swap_horiz_rounded),
                    ),
                  ],
                ),
          body: DecoratedBox(
            decoration: const BoxDecoration(gradient: AppColors.civicBackdrop),
            child: LazyIndexedStack(
              index: state.vendorIndex,
              builders: [
                (_) => const VendorDashboardScreen(),
                (_) => const VendorMarketplaceScreen(),
                (_) => const RoutePlannerScreen(),
                (_) => const CollectionLogScreen(),
                (_) => const VendorMoreScreen(),
                (_) => const MaduAiChatScreen(role: MaduAiChatRole.vendor),
              ],
            ),
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: state.vendorIndex,
            onDestinationSelected: state.setVendorIndex,
            destinations: [
              NavigationDestination(
                icon: const Icon(Icons.badge_outlined),
                selectedIcon: const Icon(Icons.badge_rounded),
                label: l10n.vendorHome,
              ),
              NavigationDestination(
                icon: const Icon(Icons.rss_feed_rounded),
                selectedIcon: const Icon(Icons.dynamic_feed_rounded),
                label: l10n.feed,
              ),
              NavigationDestination(
                icon: const Icon(Icons.alt_route_outlined),
                selectedIcon: const Icon(Icons.alt_route_rounded),
                label: l10n.route,
              ),
              NavigationDestination(
                icon: const Icon(Icons.insights_outlined),
                selectedIcon: const Icon(Icons.insights_rounded),
                label: l10n.logs,
              ),
              NavigationDestination(
                icon: const Icon(Icons.more_horiz_rounded),
                selectedIcon: const Icon(Icons.more_rounded),
                label: l10n.more,
              ),
              const NavigationDestination(
                icon: Icon(Icons.auto_awesome_outlined),
                selectedIcon: Icon(Icons.auto_awesome_rounded),
                label: 'AI',
              ),
            ],
          ),
        );
      },
    );
  }
}
