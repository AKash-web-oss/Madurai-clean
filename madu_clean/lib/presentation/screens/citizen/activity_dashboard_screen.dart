import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../../domain/entities/namma_models.dart';
import '../../../shared/widgets/clean_branding.dart';
import '../../../shared/widgets/premium_card.dart';
import '../../../shared/widgets/status_chip.dart';
import '../../state/app_state.dart';

class ActivityDashboardScreen extends StatelessWidget {
  const ActivityDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Consumer<AppState>(
      builder: (context, state, _) {
        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            _PointsSummary(state: state),
            const SizedBox(height: 14),
            _Section(
                title: l10n.myActivity, child: _ComplaintsPanel(state: state)),
            const SizedBox(height: 14),
            _Section(
                title: 'Vendor listing history',
                child: _ListingsList(listings: state.listings)),
            const SizedBox(height: 14),
            _Section(title: l10n.rewards, child: _RewardsList(state: state)),
            const SizedBox(height: 14),
            _Section(
                title: 'Notification center',
                child: _Notifications(state: state)),
            const SizedBox(height: 14),
            _Section(title: l10n.settings, child: _SettingsPanel(state: state)),
          ],
        );
      },
    );
  }
}

class _PointsSummary extends StatelessWidget {
  const _PointsSummary({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return PremiumCard(
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.saffron.withOpacity(0.18),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(Icons.workspace_premium_rounded,
                color: AppColors.saffron, size: 34),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${state.greenPointsBalance} Green Points',
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 4),
                Text(state.ecoBadge),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ComplaintsPanel extends StatefulWidget {
  const _ComplaintsPanel({required this.state});

  final AppState state;

  @override
  State<_ComplaintsPanel> createState() => _ComplaintsPanelState();
}

class _ComplaintsPanelState extends State<_ComplaintsPanel> {
  ComplaintDashboardFilter _filter = ComplaintDashboardFilter.active;

  @override
  Widget build(BuildContext context) {
    final complaints = widget.state.complaints.where((complaint) {
      return switch (_filter) {
        ComplaintDashboardFilter.active => complaint.isActive,
        ComplaintDashboardFilter.completed => complaint.isCompleted,
        ComplaintDashboardFilter.all => true,
      };
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SegmentedButton<ComplaintDashboardFilter>(
          segments: [
            for (final filter in ComplaintDashboardFilter.values)
              ButtonSegment(value: filter, label: Text(filter.label)),
          ],
          selected: {_filter},
          onSelectionChanged: (value) => setState(() => _filter = value.first),
        ),
        const SizedBox(height: 10),
        if (complaints.isEmpty)
          const ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.inbox_rounded),
            title: Text('No complaints in this view'),
            subtitle: Text('Switch filters to see archived records.'),
          )
        else
          for (final complaint in complaints.take(8))
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.confirmation_number_rounded),
              title: Text('${complaint.id} - ${complaint.category.label}'),
              subtitle: Text(
                complaint.completedAt == null
                    ? complaint.description
                    : '${complaint.description}\nCompleted ${_dateTime(complaint.completedAt!)}',
              ),
              isThreeLine: complaint.completedAt != null,
              trailing: StatusChip(
                label: complaint.status.label,
                color: _statusColor(complaint.status),
              ),
              onTap: () => _showComplaintDetails(context, complaint),
            ),
      ],
    );
  }

  void _showComplaintDetails(BuildContext context, WasteComplaint complaint) {
    final worker = widget.state.workerById(complaint.assignedWorkerId);
    final assignedWorker =
        complaint.assignedWorkerName ?? worker?.name ?? 'Not assigned yet';
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              18,
              8,
              18,
              MediaQuery.of(context).viewInsets.bottom + 22,
            ),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          complaint.id,
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w900),
                        ),
                      ),
                      StatusChip(
                        label: complaint.status.label,
                        color: _statusColor(complaint.status),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(complaint.description),
                  const SizedBox(height: 14),
                  _DetailRow(
                    icon: Icons.engineering_rounded,
                    label: 'Assigned worker: $assignedWorker',
                  ),
                  _DetailRow(
                    icon: Icons.schedule_rounded,
                    label: complaint.completedAt == null
                        ? 'Completion timestamp: Pending'
                        : 'Completion timestamp: ${_dateTime(complaint.completedAt!)}',
                  ),
                  const SizedBox(height: 14),
                  _BeforeAfterComparison(complaint: complaint),
                  const SizedBox(height: 14),
                  Text(
                    'Status timeline',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 8),
                  _StatusTimeline(complaint: complaint),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

// Kept for compatibility with older local patches; the dashboard uses
// _ComplaintsPanel for lifecycle filtering and proof details.
// ignore: unused_element
class _ComplaintsList extends StatelessWidget {
  const _ComplaintsList({required this.complaints});

  final List<WasteComplaint> complaints;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final complaint in complaints.take(5))
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.confirmation_number_rounded),
            title: Text('${complaint.id} • ${complaint.category.label}'),
            subtitle: Text(complaint.description),
            trailing: StatusChip(
              label: complaint.status.label,
              color: _statusColor(complaint.status),
            ),
          ),
      ],
    );
  }
}

class _BeforeAfterComparison extends StatelessWidget {
  const _BeforeAfterComparison({required this.complaint});

  final WasteComplaint complaint;

  @override
  Widget build(BuildContext context) {
    return PremiumCard(
      elevated: false,
      color: AppColors.surfaceContainerLow.withOpacity(0.86),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Before vs After Comparison',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              final stacked = constraints.maxWidth < 520;
              final before = _ProofImage(
                label: 'Original complaint image',
                imagePath: complaint.originalImage,
                icon: Icons.photo_camera_rounded,
              );
              final after = _ProofImage(
                label: 'Completion image',
                imagePath: complaint.afterImage,
                icon: Icons.verified_rounded,
              );
              if (stacked) {
                return Column(
                  children: [
                    before,
                    const SizedBox(height: 10),
                    after,
                  ],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: before),
                  const SizedBox(width: 10),
                  Expanded(child: after),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _ProofImage extends StatelessWidget {
  const _ProofImage({
    required this.label,
    required this.imagePath,
    required this.icon,
  });

  final String label;
  final String? imagePath;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final path = imagePath;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context)
              .textTheme
              .labelLarge
              ?.copyWith(fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: SizedBox(
            height: 170,
            width: double.infinity,
            child: _buildImage(context, path),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          path ?? 'Not uploaded yet',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }

  Widget _buildImage(BuildContext context, String? path) {
    if (path == null || path.trim().isEmpty) {
      return _placeholder(context);
    }
    final uri = Uri.tryParse(path);
    final network =
        uri != null && (uri.isScheme('http') || uri.isScheme('https'));
    if (network) {
      return Image.network(
        path,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _placeholder(context),
      );
    }
    if (!kIsWeb) {
      final file = File(path);
      if (file.existsSync()) {
        return Image.file(file, fit: BoxFit.cover);
      }
    }
    return _placeholder(context);
  }

  Widget _placeholder(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.78),
        border: Border.all(color: AppColors.outlineVariant),
      ),
      child: Center(
        child: Icon(icon, color: AppColors.deepTeal, size: 48),
      ),
    );
  }
}

class _StatusTimeline extends StatelessWidget {
  const _StatusTimeline({required this.complaint});

  final WasteComplaint complaint;

  @override
  Widget build(BuildContext context) {
    final entries = complaint.statusTimeline.isEmpty
        ? [
            for (final status in complaint.statusTrail)
              ComplaintTimelineEntry(
                status: status,
                createdAt: status == ComplaintStatus.resolved &&
                        complaint.completedAt != null
                    ? complaint.completedAt!
                    : complaint.createdAt,
              ),
          ]
        : complaint.statusTimeline;

    return Column(
      children: [
        for (final entry in entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  entry.status == ComplaintStatus.resolved
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_checked_rounded,
                  color: _statusColor(entry.status),
                  size: 22,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.status.label,
                        style: Theme.of(context)
                            .textTheme
                            .labelLarge
                            ?.copyWith(fontWeight: FontWeight.w900),
                      ),
                      Text(
                        entry.note == null
                            ? _dateTime(entry.createdAt)
                            : '${_dateTime(entry.createdAt)} - ${entry.note}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.outline),
          const SizedBox(width: 9),
          Expanded(child: Text(label)),
        ],
      ),
    );
  }
}

class _ListingsList extends StatelessWidget {
  const _ListingsList({required this.listings});

  final List<WasteListing> listings;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final listing in listings.take(4))
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.eco_rounded),
            title: Text(
                '${listing.title} • ${listing.quantityKg.toStringAsFixed(0)} kg'),
            subtitle: Text(
                '${listing.pickupWindow} • ${listing.requestedBy.length} request(s)'),
            trailing: Text(listing.status.name),
          ),
      ],
    );
  }
}

class _RewardsList extends StatelessWidget {
  const _RewardsList({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            StatusChip(
                label: 'Bronze',
                color: Color(0xFF8E5A2B),
                icon: Icons.shield_rounded),
            StatusChip(
                label: 'Silver',
                color: Color(0xFF8B96A3),
                icon: Icons.shield_rounded),
            StatusChip(
                label: 'Gold',
                color: AppColors.saffron,
                icon: Icons.shield_rounded),
            StatusChip(
                label: 'Platinum',
                color: AppColors.deepTeal,
                icon: Icons.shield_rounded),
          ],
        ),
        const SizedBox(height: 12),
        for (final reward in state.rewards)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.redeem_rounded),
            title: Text(reward.title),
            subtitle: Text(reward.partner),
            trailing: Text('${reward.pointsRequired} pts'),
          ),
      ],
    );
  }
}

class _Notifications extends StatelessWidget {
  const _Notifications({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final latest = state.complaints.isEmpty ? null : state.complaints.first;
    return Column(
      children: [
        const ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(Icons.notifications_active_rounded),
          title: Text('Collection reminder'),
          subtitle: Text('Truck arrives in your street at 7 PM.'),
        ),
        if (latest != null)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.sync_rounded),
            title: Text('Status update: ${latest.id}'),
            subtitle: Text(latest.status.label),
          ),
      ],
    );
  }
}

class _SettingsPanel extends StatelessWidget {
  const _SettingsPanel({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.language, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 8),
        SegmentedButton<String>(
          segments: [
            ButtonSegment(value: 'en', label: Text(l10n.english)),
            ButtonSegment(value: 'ta', label: Text(l10n.tamil)),
          ],
          selected: {state.locale.languageCode},
          onSelectionChanged: (value) => state.setLocale(Locale(value.first)),
        ),
        const SizedBox(height: 18),
        Text(l10n.theme, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 8),
        SegmentedButton<ThemeMode>(
          segments: [
            ButtonSegment(
                value: ThemeMode.system, label: Text(l10n.systemMode)),
            ButtonSegment(value: ThemeMode.light, label: Text(l10n.lightMode)),
            ButtonSegment(value: ThemeMode.dark, label: Text(l10n.darkMode)),
          ],
          selected: {state.themeMode},
          onSelectionChanged: (value) => state.setThemeMode(value.first),
        ),
        const SizedBox(height: 12),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          value: state.highContrast,
          onChanged: state.setHighContrast,
          title: Text(l10n.highContrast),
          secondary: const Icon(Icons.contrast_rounded),
        ),
        const SizedBox(height: 8),
        const TeamBrandSignature(
          animate: false,
          opacity: 0.58,
          logoSize: 18,
        ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return PremiumCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

Color _statusColor(ComplaintStatus status) {
  switch (status) {
    case ComplaintStatus.submitted:
    case ComplaintStatus.assigned:
      return AppColors.danger;
    case ComplaintStatus.inProgress:
      return AppColors.warning;
    case ComplaintStatus.resolved:
      return AppColors.emerald;
  }
}

String _dateTime(DateTime value) {
  final day = value.day.toString().padLeft(2, '0');
  final month = value.month.toString().padLeft(2, '0');
  final hour = value.hour.toString().padLeft(2, '0');
  final minute = value.minute.toString().padLeft(2, '0');
  return '$day/$month/${value.year} $hour:$minute';
}
