import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/namma_models.dart';
import '../../../shared/widgets/madu_ai_panel.dart';
import '../../../shared/widgets/premium_card.dart';
import '../../../shared/widgets/status_chip.dart';
import '../../state/app_state.dart';

class CitizenDashboardScreen extends StatelessWidget {
  const CitizenDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Consumer<AppState>(
      builder: (context, state, _) {
        return ListView(
          padding: EdgeInsets.zero,
          children: [
            _FigmaCitizenHero(state: state),
            Transform.translate(
              offset: const Offset(0, -28),
              child: _FigmaQuickActionsSheet(state: state),
            ),
            const SizedBox(height: 0),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: MaduAiPanel(userId: state.selectedDemoProfileName),
            ),
            const SizedBox(height: 18),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _SectionTitle(title: l10n.segregationGuide),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _SegregationGuide(topics: state.segregationTopics),
            ),
            const SizedBox(height: 22),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _CollectionSchedule(state: state),
            ),
            const SizedBox(height: 18),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: _RecyclingAccessPanel(state: state),
            ),
            const SizedBox(height: 18),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
              child: _CommunityFeed(state: state),
            ),
          ],
        );
      },
    );
  }
}

class _FigmaCitizenHero extends StatelessWidget {
  const _FigmaCitizenHero({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        27,
        MediaQuery.paddingOf(context).top + 28,
        27,
        88,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF18BF89), Color(0xFF08A273)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(30)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hello,\nCitizen! 👋',
                      style:
                          Theme.of(context).textTheme.headlineLarge?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                height: 1.12,
                                letterSpacing: -0.8,
                              ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      "Let's keep our city\nclean",
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            height: 1.55,
                          ),
                    ),
                  ],
                ),
              ),
              const _FigmaTopIcon(icon: Icons.trending_up_rounded),
              const SizedBox(width: 12),
              const _FigmaTopIcon(
                  icon: Icons.notifications_none_rounded, badge: true),
              const SizedBox(width: 12),
              const _FigmaTopIcon(icon: Icons.person_outline_rounded),
            ],
          ),
          const SizedBox(height: 38),
          Row(
            children: [
              Expanded(
                child: _FigmaHeroMetric(
                  icon: Icons.check_circle_outline_rounded,
                  value: '${state.complaints.length}',
                  label: 'Reports\nMade',
                  accent: const Color(0xFF0BAF7F),
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: _FigmaHeroMetric(
                  icon: Icons.schedule_rounded,
                  value: '${state.unresolvedComplaints}',
                  label: 'In\nProgress',
                  accent: AppColors.saffron,
                ),
              ),
              const SizedBox(width: 18),
              Expanded(
                child: _FigmaHeroMetric(
                  icon: Icons.favorite_border_rounded,
                  value: '${state.greenPointsBalance}',
                  label: 'Impact\nScore',
                  accent: const Color(0xFFFF3B5C),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FigmaTopIcon extends StatelessWidget {
  const _FigmaTopIcon({required this.icon, this.badge = false});

  final IconData icon;
  final bool badge;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 54,
          height: 54,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.2),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Icon(icon, color: Colors.white, size: 28),
        ),
        if (badge)
          Positioned(
            right: 6,
            top: 6,
            child: Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: const Color(0xFFFF4757),
                border: Border.all(color: Colors.white, width: 2),
                shape: BoxShape.circle,
              ),
            ),
          ),
      ],
    );
  }
}

class _FigmaHeroMetric extends StatelessWidget {
  const _FigmaHeroMetric({
    required this.icon,
    required this.value,
    required this.label,
    required this.accent,
  });

  final IconData icon;
  final String value;
  final String label;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 164,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.20),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.28)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: accent, size: 30),
          const Spacer(),
          Text(
            value,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                ),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  height: 1.35,
                ),
          ),
        ],
      ),
    );
  }
}

class _FigmaQuickActionsSheet extends StatelessWidget {
  const _FigmaQuickActionsSheet({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final actions = [
      _FigmaActionSpec(
        title: 'Report\nWaste',
        subtitle: 'Take a photo',
        icon: Icons.photo_camera_outlined,
        color: const Color(0xFF10B981),
        onTap: () => state.setCitizenIndex(1),
      ),
      _FigmaActionSpec(
        title: 'View Map',
        subtitle: 'See reports',
        icon: Icons.location_on_outlined,
        color: const Color(0xFF0EA5E9),
        onTap: () => state.setCitizenIndex(2),
      ),
      _FigmaActionSpec(
        title: 'Donate\nWaste',
        subtitle: 'Recycle items',
        icon: Icons.card_giftcard_rounded,
        color: const Color(0xFF06B6D4),
        onTap: () => state.setCitizenIndex(3),
      ),
      _FigmaActionSpec(
        title: 'Ask Madu\nAI',
        subtitle: 'Get help',
        icon: Icons.chat_bubble_outline_rounded,
        color: const Color(0xFF7C3AED),
        onTap: () => state.setCitizenIndex(5),
      ),
    ];

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 27),
      padding: const EdgeInsets.fromLTRB(26, 28, 26, 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 28,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 45,
                height: 45,
                decoration: const BoxDecoration(
                  color: Color(0xFFF59E0B),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.flash_on_rounded,
                    color: Colors.white, size: 22),
              ),
              const SizedBox(width: 14),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Quick Actions',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: AppColors.ink,
                          fontWeight: FontWeight.w900,
                        ),
                  ),
                  Text(
                    'What would you like to do?',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: const Color(0xFF647083),
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),
          GridView.builder(
            itemCount: actions.length,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 18,
              crossAxisSpacing: 18,
              childAspectRatio: 0.72,
            ),
            itemBuilder: (context, index) {
              final action = actions[index];
              return _FigmaActionCard(action: action);
            },
          ),
        ],
      ),
    );
  }
}

class _FigmaActionSpec {
  const _FigmaActionSpec({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
}

class _FigmaActionCard extends StatelessWidget {
  const _FigmaActionCard({required this.action});

  final _FigmaActionSpec action;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFFBFCFE),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: action.onTap,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: action.color.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Icon(action.icon, color: action.color, size: 32),
              ),
              const Spacer(),
              Text(
                action.title,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: AppColors.ink,
                      fontWeight: FontWeight.w900,
                      height: 1.2,
                    ),
              ),
              const SizedBox(height: 10),
              Text(
                action.subtitle,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: const Color(0xFF647083),
                      fontWeight: FontWeight.w800,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SegregationGuide extends StatelessWidget {
  const _SegregationGuide({required this.topics});

  final List<SegregationTopic> topics;

  @override
  Widget build(BuildContext context) {
    final isTamil = Localizations.localeOf(context).languageCode == 'ta';
    return SizedBox(
      height: 168,
      child: PageView.builder(
        controller: PageController(viewportFraction: 0.9),
        itemCount: topics.length,
        itemBuilder: (context, index) {
          final topic = topics[index];
          final color = _colorFromHex(topic.binColorHex);
          return Padding(
            padding: const EdgeInsets.only(right: 12),
            child: PremiumCard(
              color: color.withOpacity(0.12),
              child: Row(
                children: [
                  Container(
                    width: 70,
                    height: 104,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Icon(Icons.delete_rounded,
                        color: Colors.white, size: 36),
                  ),
                  const SizedBox(width: 18),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          isTamil ? topic.titleTa : topic.titleEn,
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w900,
                                  ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          isTamil ? topic.subtitleTa : topic.subtitleEn,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CollectionSchedule extends StatelessWidget {
  const _CollectionSchedule({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PremiumCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionTitle(title: l10n.collectionSchedule),
          const SizedBox(height: 14),
          Row(
            children: [
              const CircleAvatar(
                backgroundColor: AppColors.saffron,
                child: Icon(Icons.local_shipping_rounded, color: Colors.white),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Ward 16 truck arrives today at 7 PM',
                        style: Theme.of(context)
                            .textTheme
                            .titleSmall
                            ?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text(
                      'Reminder will be sent 1 hour before collection.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: state.markWasteReady,
                  icon: const Icon(Icons.done_rounded),
                  label: Text(l10n.wasteReady),
                ),
              ),
              const SizedBox(width: 10),
              IconButton.filledTonal(
                tooltip: l10n.specialRequest,
                onPressed: () {},
                icon: const Icon(Icons.inventory_2_rounded),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RecyclingAccessPanel extends StatelessWidget {
  const _RecyclingAccessPanel({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PremiumCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SectionTitle(title: 'Public recycling map'),
          const SizedBox(height: 8),
          Text(
            'Find complaint locations, verified vendors, and recycling centers. Operations-only data stays in Madurai_Ops.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.outline,
                  height: 1.35,
                ),
          ),
          const SizedBox(height: 10),
          for (final center in state.recyclingCenters.take(3))
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading:
                  const Icon(Icons.recycling_rounded, color: AppColors.emerald),
              title: Text(center.name),
              subtitle: Text(
                '${center.acceptedWasteTypes} - ${center.operatingHours}',
              ),
              trailing: IconButton.filledTonal(
                tooltip: l10n.map,
                onPressed: () => state.setCitizenIndex(2),
                icon: const Icon(Icons.map_rounded),
              ),
            ),
          if (state.recyclingCenters.isEmpty)
            const ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.recycling_rounded),
              title: Text('Recycling centers sync pending'),
              subtitle: Text('Open the map to view public locations.'),
            ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => state.setCitizenIndex(2),
                  icon: const Icon(Icons.map_rounded),
                  label: Text(l10n.liveComplaintMap),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => state.setCitizenIndex(3),
                  icon: const Icon(Icons.storefront_rounded),
                  label: Text(l10n.organicMarketplace),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CommunityFeed extends StatelessWidget {
  const _CommunityFeed({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PremiumCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionTitle(title: l10n.communityFeed),
          const SizedBox(height: 8),
          for (final post in state.communityPosts)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const CircleAvatar(child: Icon(Icons.groups_rounded)),
              title: Text(post.title),
              subtitle: Text('${post.author} - ${post.locality}'),
              trailing: Wrap(
                spacing: 6,
                children: [
                  Icon(Icons.favorite_rounded,
                      size: 16, color: Theme.of(context).colorScheme.primary),
                  Text('${post.likes}'),
                ],
              ),
            ),
          const SizedBox(height: 8),
          StatusChip(
            label: 'Cleanliness drive registration open',
            color: Theme.of(context).colorScheme.primary,
            icon: Icons.event_available_rounded,
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w900,
          ),
    );
  }
}

Color _colorFromHex(String hex) {
  final value =
      int.tryParse(hex.replaceFirst('#', ''), radix: 16) ?? 0xFF1B8A5A;
  return Color(0xFF000000 | value);
}
