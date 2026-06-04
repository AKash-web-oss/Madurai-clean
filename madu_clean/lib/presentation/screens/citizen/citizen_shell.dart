import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:provider/provider.dart';

import '../../../shared/widgets/brand_app_bar.dart';
import '../../../shared/widgets/lazy_indexed_stack.dart';
import '../../../core/theme/app_colors.dart';
import '../../state/app_state.dart';
import '../shared/madu_ai_chat_screen.dart';
import '../shared/role_selection_screen.dart';
import 'activity_dashboard_screen.dart';
import 'citizen_dashboard_screen.dart';
import 'citizen_marketplace_screen.dart';
import 'complaint_map_screen.dart';
import 'complaint_report_screen.dart';

class CitizenShell extends StatelessWidget {
  const CitizenShell({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final titles = [
      l10n.citizenHome,
      l10n.submitComplaint,
      l10n.liveComplaintMap,
      l10n.organicMarketplace,
      l10n.myActivity,
      'Madu AI',
    ];

    return Consumer<AppState>(
      builder: (context, state, _) {
        return Scaffold(
          appBar: state.citizenIndex == 0
              ? null
              : BrandAppBar(
                  title: titles[state.citizenIndex],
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
              index: state.citizenIndex,
              builders: [
                (_) => const CitizenDashboardScreen(),
                (_) => const ComplaintReportScreen(),
                (_) => const ComplaintMapScreen(),
                (_) => const CitizenMarketplaceScreen(),
                (_) => const ActivityDashboardScreen(),
                (_) => const MaduAiChatScreen(role: MaduAiChatRole.citizen),
              ],
            ),
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: state.citizenIndex,
            onDestinationSelected: state.setCitizenIndex,
            destinations: [
              NavigationDestination(
                icon: const Icon(Icons.dashboard_outlined),
                selectedIcon: const Icon(Icons.dashboard_rounded),
                label: l10n.citizenHome,
              ),
              NavigationDestination(
                icon: const Icon(Icons.add_location_alt_outlined),
                selectedIcon: const Icon(Icons.add_location_alt_rounded),
                label: l10n.report,
              ),
              NavigationDestination(
                icon: const Icon(Icons.map_outlined),
                selectedIcon: const Icon(Icons.map_rounded),
                label: l10n.map,
              ),
              NavigationDestination(
                icon: const Icon(Icons.storefront_outlined),
                selectedIcon: const Icon(Icons.storefront_rounded),
                label: l10n.market,
              ),
              NavigationDestination(
                icon: const Icon(Icons.person_outline_rounded),
                selectedIcon: const Icon(Icons.person_rounded),
                label: l10n.activity,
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
