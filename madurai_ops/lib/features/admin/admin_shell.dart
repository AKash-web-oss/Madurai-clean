import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/brand_app_bar.dart';
import '../../core/widgets/metric_tile.dart';
import '../../core/widgets/ops_ai_panel.dart';
import '../../core/widgets/ops_card.dart';
import '../../core/widgets/ops_map_preview.dart';
import '../../core/widgets/status_badge.dart';
import '../../services/notification_service.dart';
import '../ops_ai_chat_screen.dart';
import '../ops_models.dart';
import '../ops_state.dart';

class AdminShell extends ConsumerStatefulWidget {
  const AdminShell({super.key});

  @override
  ConsumerState<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends ConsumerState<AdminShell> {
  final _searchController = TextEditingController();
  final _noteController = TextEditingController();
  final _broadcastController = TextEditingController();
  final Set<String> _selectedComplaints = {};

  int _selectedIndex = 0;
  int _dateRangeIndex = 2;
  String _workerWardFilter = 'All';
  String _workerZoneFilter = 'All';
  String _workerShiftFilter = 'All';
  String _complaintWardFilter = 'All';
  String _complaintPriorityFilter = 'All';
  String _complaintStatusFilter = 'All';
  ComplaintDashboardFilter _complaintDashboardFilter =
      ComplaintDashboardFilter.active;

  @override
  void dispose() {
    _searchController.dispose();
    _noteController.dispose();
    _broadcastController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(opsControllerProvider);
    final openAlerts = state.alerts.where((alert) => !alert.resolved).length;

    return Scaffold(
      appBar: BrandAppBar(
        title: 'Admin Command Center',
        subtitle: 'Madurai Corporation supervision',
        actions: [
          IconButton(
            tooltip: 'Role selection',
            onPressed: () => context.go('/'),
            icon: const Icon(Icons.switch_account_rounded),
          ),
        ],
      ),
      body: DecoratedBox(
        decoration: const BoxDecoration(gradient: AppColors.opsBackdrop),
        child: IndexedStack(
          index: _selectedIndex,
          children: [
            _buildDashboard(state),
            _buildWorkerTracking(state),
            _buildComplaintCenter(state),
            _buildResources(state),
            _buildReports(state),
            OpsAiChatScreen(
              mode: 'admin',
              onNavigate: (index) => setState(() => _selectedIndex = index),
            ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (value) =>
            setState(() => _selectedIndex = value),
        destinations: [
          NavigationDestination(
            icon: Badge.count(
              count: openAlerts,
              child: const Icon(Icons.dashboard_rounded),
            ),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Badge.count(
              count: state.activeWorkerCount,
              child: const Icon(Icons.map_rounded),
            ),
            label: 'Workers',
          ),
          NavigationDestination(
            icon: Badge.count(
              count: state.pendingCount,
              child: const Icon(Icons.list_alt_rounded),
            ),
            label: 'Complaints',
          ),
          const NavigationDestination(
            icon: Icon(Icons.inventory_2_rounded),
            label: 'Resources',
          ),
          const NavigationDestination(
            icon: Icon(Icons.bar_chart_rounded),
            label: 'Reports',
          ),
          const NavigationDestination(
            icon: Icon(Icons.auto_awesome_rounded),
            label: 'Ops AI',
          ),
        ],
      ),
    );
  }

  Widget _buildDashboard(OpsState state) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        const _SectionTitle(
          title: 'Master Live Dashboard',
          trailing: 'Auto-refresh 60s',
        ),
        const SizedBox(height: 10),
        const OpsAiPanel(mode: 'admin'),
        const SizedBox(height: 14),
        OpsCard(
          color: AppColors.navy,
          child: Row(
            children: [
              const Icon(Icons.record_voice_over_rounded,
                  color: Colors.white, size: 42),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  'Voice command ready: dispatch, route, smart bin, analytics. தமிழில் பேசலாம்.',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                      ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _MetricWrap(
          children: [
            MetricTile(
              label: 'Complaints today',
              value: '${state.complaints.length}',
              icon: Icons.report_rounded,
              color: AppColors.navy,
            ),
            MetricTile(
              label: 'Resolved',
              value:
                  '${state.complaints.where((item) => item.status == TaskStatus.completed).length}',
              icon: Icons.check_circle_rounded,
              color: AppColors.emerald,
            ),
            MetricTile(
              label: 'Pending / escalated',
              value: '${state.pendingCount}/${state.escalatedCount}',
              icon: Icons.pending_actions_rounded,
              color: AppColors.saffron,
            ),
            MetricTile(
              label: 'Active workers',
              value: '${state.activeWorkerCount}',
              icon: Icons.engineering_rounded,
              color: AppColors.warning,
            ),
          ],
        ),
        const SizedBox(height: 14),
        _ChartGrid(
          children: [
            _DashboardPanel(
              title: 'Complaints filed over time',
              child: _ComplaintsLineChart(state: state),
            ),
            _DashboardPanel(
              title: 'Complaint status mix',
              child: _ComplaintPieChart(state: state),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _CityHeatmapPanel(state: state),
        const SizedBox(height: 14),
        OpsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Priority alert inbox',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  const StatusBadge(
                    label: 'Sound on',
                    color: AppColors.danger,
                    icon: Icons.volume_up_rounded,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              for (final alert in state.alerts.take(4))
                _AlertTile(
                  alert: alert,
                  onAction: () => ref
                      .read(opsControllerProvider.notifier)
                      .acknowledgeAlert(alert.id),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        OpsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'City cleanliness score board',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              for (final ward in [
                ...state.wards
              ]..sort((a, b) => b.score.compareTo(a.score)))
                _WardScoreRow(ward: ward),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildWorkerTracking(OpsState state) {
    final wards = ['All', ...state.wards.map((ward) => ward.ward).toSet()];
    final zones = ['All', ...state.wards.map((ward) => ward.zone).toSet()];
    final workers = state.workers.where((worker) {
      final wardMatches = _workerWardFilter == 'All' ||
          worker.location.ward == _workerWardFilter;
      final zoneMatches = _workerZoneFilter == 'All' ||
          worker.location.zone == _workerZoneFilter;
      final shiftMatches = _workerShiftFilter == 'All' ||
          worker.shift.name == _workerShiftFilter;
      return wardMatches && zoneMatches && shiftMatches;
    }).toList();
    final dispatchable = state.activeComplaints;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        const _SectionTitle(
          title: 'Live Worker Tracking Map',
          trailing: 'GPS feed',
        ),
        const SizedBox(height: 10),
        _FilterWrap(
          children: [
            _DropdownFilter(
              label: 'Ward',
              value: _workerWardFilter,
              values: wards,
              onChanged: (value) => setState(() => _workerWardFilter = value),
            ),
            _DropdownFilter(
              label: 'Zone',
              value: _workerZoneFilter,
              values: zones,
              onChanged: (value) => setState(() => _workerZoneFilter = value),
            ),
            _DropdownFilter(
              label: 'Shift',
              value: _workerShiftFilter,
              values: ['All', ...WorkerShift.values.map((shift) => shift.name)],
              labelFor: (value) => value == 'All'
                  ? 'All'
                  : WorkerShift.values
                      .firstWhere((shift) => shift.name == value)
                      .label,
              onChanged: (value) => setState(() => _workerShiftFilter = value),
            ),
          ],
        ),
        const SizedBox(height: 12),
        OpsMapPreview(
          pins: [
            ..._workerPins(workers),
            ..._complaintPins(dispatchable),
            ..._binPins(state.dustbins),
          ],
          height: 320,
        ),
        const SizedBox(height: 14),
        if (dispatchable.isNotEmpty)
          OpsCard(
            color: AppColors.emerald.withOpacity(0.08),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'One-tap dispatch nearest available worker',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                for (final complaint in dispatchable.take(3))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${complaint.id} - ${complaint.location.label}',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ),
                        FilledButton.icon(
                          onPressed: () => _dispatchNearest(complaint.id),
                          icon: const Icon(Icons.near_me_rounded),
                          label: const Text('Dispatch'),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        const SizedBox(height: 14),
        for (final worker in workers)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _WorkerCard(worker: worker, state: state),
          ),
      ],
    );
  }

  Widget _buildComplaintCenter(OpsState state) {
    final wards = ['All', ...state.wards.map((ward) => ward.ward).toSet()];
    final filtered = state.complaints.where((complaint) {
      final search = _searchController.text.trim().toLowerCase();
      final searchMatches = search.isEmpty ||
          complaint.id.toLowerCase().contains(search) ||
          complaint.location.label.toLowerCase().contains(search);
      final wardMatches = _complaintWardFilter == 'All' ||
          complaint.location.ward == _complaintWardFilter;
      final priorityMatches = _complaintPriorityFilter == 'All' ||
          complaint.priority.name == _complaintPriorityFilter;
      final statusMatches = _complaintStatusFilter == 'All' ||
          complaint.status.name == _complaintStatusFilter;
      final dashboardMatches = switch (_complaintDashboardFilter) {
        ComplaintDashboardFilter.active => complaint.isActive,
        ComplaintDashboardFilter.completed => complaint.isCompleted,
        ComplaintDashboardFilter.all => true,
      };
      return searchMatches &&
          wardMatches &&
          priorityMatches &&
          statusMatches &&
          dashboardMatches;
    }).toList();
    final sectionTitle = switch (_complaintDashboardFilter) {
      ComplaintDashboardFilter.active => 'Admin Active Complaints',
      ComplaintDashboardFilter.completed => 'Completed Complaints Archive',
      ComplaintDashboardFilter.all => 'All Complaint Records',
    };

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        _SectionTitle(
          title: sectionTitle,
          trailing: '${filtered.length} shown',
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _searchController,
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(
            labelText: 'Search by complaint ID or location',
            prefixIcon: Icon(Icons.search_rounded),
          ),
        ),
        const SizedBox(height: 12),
        _FilterWrap(
          children: [
            _DropdownFilter(
              label: 'Ward',
              value: _complaintWardFilter,
              values: wards,
              onChanged: (value) =>
                  setState(() => _complaintWardFilter = value),
            ),
            _DropdownFilter(
              label: 'Priority',
              value: _complaintPriorityFilter,
              values: ['All', ...TaskPriority.values.map((item) => item.name)],
              labelFor: (value) => value == 'All'
                  ? 'All'
                  : TaskPriority.values
                      .firstWhere((item) => item.name == value)
                      .label,
              onChanged: (value) =>
                  setState(() => _complaintPriorityFilter = value),
            ),
            _DropdownFilter(
              label: 'Status',
              value: _complaintStatusFilter,
              values: ['All', ...TaskStatus.values.map((item) => item.name)],
              labelFor: (value) => value == 'All'
                  ? 'All'
                  : TaskStatus.values
                      .firstWhere((item) => item.name == value)
                      .label,
              onChanged: (value) =>
                  setState(() => _complaintStatusFilter = value),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SegmentedButton<ComplaintDashboardFilter>(
          segments: [
            for (final filter in ComplaintDashboardFilter.values)
              ButtonSegment(
                value: filter,
                label: Text(filter.label),
              ),
          ],
          selected: {_complaintDashboardFilter},
          onSelectionChanged: (value) => setState(() {
            _complaintDashboardFilter = value.first;
            _selectedComplaints.removeWhere((id) {
              final complaint =
                  state.complaints.where((item) => item.id == id).firstOrNull;
              return complaint == null || complaint.isCompleted;
            });
          }),
        ),
        const SizedBox(height: 12),
        if (_selectedComplaints.isNotEmpty)
          OpsCard(
            color: AppColors.saffron.withOpacity(0.12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    '${_selectedComplaints.length} selected for bulk assign',
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                TextButton(
                  onPressed: () => setState(_selectedComplaints.clear),
                  child: const Text('Clear'),
                ),
                FilledButton.icon(
                  onPressed: () =>
                      _showAssignSheet(_selectedComplaints.toList()),
                  icon: const Icon(Icons.group_add_rounded),
                  label: const Text('Assign'),
                ),
              ],
            ),
          ),
        if (_selectedComplaints.isNotEmpty) const SizedBox(height: 12),
        for (final complaint in filtered)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _ComplaintAdminCard(
              complaint: complaint,
              workers: state.workers,
              selected: _selectedComplaints.contains(complaint.id),
              onSelected: (value) => setState(() {
                if (complaint.isCompleted) {
                  _selectedComplaints.remove(complaint.id);
                  return;
                }
                if (value) {
                  _selectedComplaints.add(complaint.id);
                } else {
                  _selectedComplaints.remove(complaint.id);
                }
              }),
              onAssign: () => _showAssignSheet([complaint.id]),
              onNote: () => _showAdminNoteDialog(complaint),
              onRecurring: () => ref
                  .read(opsControllerProvider.notifier)
                  .toggleRecurring(complaint.id),
            ),
          ),
      ],
    );
  }

  Widget _buildResources(OpsState state) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        const _SectionTitle(
          title: 'Ward & Zone Management',
          trailing: 'Operations grid',
        ),
        const SizedBox(height: 10),
        for (final ward in state.wards)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _WardManagementCard(ward: ward),
          ),
        const SizedBox(height: 8),
        const _SectionTitle(
          title: 'Vendor Oversight & Approval',
          trailing: 'Corporation verified',
        ),
        const SizedBox(height: 10),
        for (final vendor in state.vendors)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _VendorCard(
              vendor: vendor,
              onStatus: (status) => ref
                  .read(opsControllerProvider.notifier)
                  .updateVendorStatus(vendor.id, status),
            ),
          ),
        const SizedBox(height: 8),
        _SmartBinAnalyticsPanel(bins: state.dustbins),
        const SizedBox(height: 14),
        const _SectionTitle(
          title: 'Corporation Resource Management',
          trailing: 'Fleet & dustbins',
        ),
        const SizedBox(height: 10),
        _ChartGrid(
          children: [
            OpsCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Vehicle fleet',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 10),
                  for (final vehicle in state.vehicles)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const CircleAvatar(
                        child: Icon(Icons.local_shipping_rounded),
                      ),
                      title: Text('${vehicle.id} - ${vehicle.type}'),
                      subtitle: Text(
                        '${vehicle.ward} - Driver ${vehicle.driver}\nMaintenance ${_date(vehicle.maintenanceDue)}',
                      ),
                      isThreeLine: true,
                      trailing: StatusBadge(
                        label: _conditionLabel(vehicle.condition),
                        color: _conditionColor(vehicle.condition),
                      ),
                    ),
                ],
              ),
            ),
            OpsCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Dustbin inventory',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 10),
                  for (final dustbin in state.dustbins)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const CircleAvatar(
                        child: Icon(Icons.delete_outline_rounded),
                      ),
                      title: Text('${dustbin.id} - ${dustbin.location.label}'),
                      subtitle: Text(
                        '${dustbin.ward} - ${dustbin.fillLevelPercent}% full - ${dustbin.overflowPredictionLabel}',
                      ),
                      trailing: StatusBadge(
                        label: dustbin.statusLabel,
                        color: _binColor(dustbin),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        OpsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Special cleanliness drives',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 10),
              for (final drive in state.drives)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const CircleAvatar(
                    backgroundColor: AppColors.emerald,
                    foregroundColor: Colors.white,
                    child: Icon(Icons.groups_rounded),
                  ),
                  title: Text(drive.title),
                  subtitle: Text(
                    '${drive.ward} - ${drive.location}\n${_dateTime(drive.scheduledAt)} - ${drive.registrations}/${drive.capacity} registrations',
                  ),
                  isThreeLine: true,
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildReports(OpsState state) {
    const ranges = ['Today', 'This week', 'This month', 'Custom'];
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        const _SectionTitle(
          title: 'Analytics & Reports Hub',
          trailing: 'PDF / Excel',
        ),
        const SizedBox(height: 10),
        SegmentedButton<int>(
          segments: [
            for (var i = 0; i < ranges.length; i++)
              ButtonSegment(value: i, label: Text(ranges[i])),
          ],
          selected: {_dateRangeIndex},
          onSelectionChanged: (value) =>
              setState(() => _dateRangeIndex = value.first),
        ),
        const SizedBox(height: 14),
        _ChartGrid(
          children: [
            _DashboardPanel(
              title: 'Ward cleanliness improvement',
              child: _WardBarChart(state: state),
            ),
            _DashboardPanel(
              title: 'Worker performance comparison',
              child: _WorkerBarChart(state: state),
            ),
          ],
        ),
        const SizedBox(height: 14),
        OpsCard(
          child: Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => _exportPdf(state),
                  icon: const Icon(Icons.picture_as_pdf_rounded),
                  label: const Text('Export PDF'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _shareCsv(state),
                  icon: const Icon(Icons.table_chart_rounded),
                  label: const Text('Export Excel'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        OpsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Announcement & broadcast center',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final template in const [
                    'Garbage collection tomorrow at 8AM in Ward 12',
                    'Cleanliness drive this Sunday - join us!',
                    'Water logging complaint resolved in Anna Nagar',
                  ])
                    ActionChip(
                      avatar: const Icon(Icons.campaign_rounded),
                      label: Text(template),
                      onPressed: () => _broadcastController.text = template,
                    ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _broadcastController,
                minLines: 2,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'Broadcast message',
                  prefixIcon: Icon(Icons.notifications_active_rounded),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    ref
                        .read(opsControllerProvider.notifier)
                        .sendBroadcast(_broadcastController.text);
                    _broadcastController.clear();
                    _showSnack('Broadcast scheduled and logged.');
                  },
                  icon: const Icon(Icons.send_rounded),
                  label: const Text('Send city broadcast'),
                ),
              ),
              const SizedBox(height: 12),
              for (final log in state.broadcastLog.take(3))
                _InfoRow(icon: Icons.done_all_rounded, label: log),
            ],
          ),
        ),
        const SizedBox(height: 14),
        _ChartGrid(
          children: [
            OpsCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Escalation & issue resolution desk',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 10),
                  for (final complaint in state.complaints
                      .where((item) => item.status == TaskStatus.escalated))
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const CircleAvatar(
                        backgroundColor: AppColors.danger,
                        foregroundColor: Colors.white,
                        child: Icon(Icons.sos_rounded),
                      ),
                      title: Text(complaint.id),
                      subtitle:
                          Text(complaint.escalationReason ?? 'Escalated case'),
                    ),
                  if (!state.complaints
                      .any((item) => item.status == TaskStatus.escalated))
                    const Text('No open escalated complaints.'),
                ],
              ),
            ),
            OpsCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Citizen feedback & satisfaction',
                      style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 10),
                  StatusBadge(
                    label:
                        'Average ${state.averageRating.toStringAsFixed(1)}/5',
                    color: AppColors.emerald,
                    icon: Icons.star_rounded,
                  ),
                  const SizedBox(height: 10),
                  for (final complaint in state.complaints
                      .where((item) => item.citizenComment != null))
                    _InfoRow(
                      icon: Icons.comment_rounded,
                      label:
                          '${complaint.id}: ${complaint.citizenComment} (${complaint.citizenRating}/5)',
                    ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        OpsCard(
          color: AppColors.emerald.withOpacity(0.08),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Green economy oversight',
                  style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 12),
              _MetricWrap(
                children: [
                  MetricTile(
                    label: 'Green Points this week',
                    value: '${state.greenPointsThisWeek}',
                    icon: Icons.eco_rounded,
                    color: AppColors.emerald,
                  ),
                  MetricTile(
                    label: 'Vendor collection',
                    value:
                        '${state.wards.fold<double>(0, (sum, ward) => sum + ward.vendorKg).round()} kg',
                    icon: Icons.recycling_rounded,
                    color: AppColors.navy,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const _InfoRow(
                icon: Icons.verified_rounded,
                label: 'Partner rewards active: compost coupons, bus passes.',
              ),
              const _InfoRow(
                icon: Icons.policy_rounded,
                label:
                    'Fraud rule: flag 5+ redemptions from one device per day.',
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _dispatchNearest(String complaintId) {
    final worker = ref
        .read(opsControllerProvider.notifier)
        .dispatchNearestWorker(complaintId);
    if (worker == null) {
      _showSnack('No on-duty available worker found.');
      return;
    }
    NotificationService.showDispatchAccepted(complaintId);
    _showSnack('${worker.name} dispatched to $complaintId.');
  }

  void _showAssignSheet(List<String> complaintIds) {
    final state = ref.read(opsControllerProvider);
    showModalBottomSheet<void>(
      context: context,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Assign ${complaintIds.length} complaint${complaintIds.length == 1 ? '' : 's'}',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                for (final worker in state.workers)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: worker.available
                          ? AppColors.emerald.withOpacity(0.14)
                          : AppColors.muted.withOpacity(0.14),
                      child: Icon(
                        Icons.engineering_rounded,
                        color: worker.available
                            ? AppColors.emerald
                            : AppColors.muted,
                      ),
                    ),
                    title: Text(worker.name),
                    subtitle: Text(
                      '${worker.location.ward} - ${worker.shift.label} - ${worker.dutyStatus.label}',
                    ),
                    trailing: StatusBadge(
                      label: worker.available ? 'Available' : 'Busy',
                      color: worker.available
                          ? AppColors.emerald
                          : AppColors.muted,
                    ),
                    onTap: () {
                      final controller =
                          ref.read(opsControllerProvider.notifier);
                      for (final id in complaintIds) {
                        controller.assignComplaint(id, worker.id);
                      }
                      setState(_selectedComplaints.clear);
                      Navigator.pop(context);
                      _showSnack('Complaint assignment updated.');
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showAdminNoteDialog(OpsComplaint complaint) {
    _noteController.text = complaint.adminNote ?? '';
    showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: Text('Internal note for ${complaint.id}'),
          content: TextField(
            controller: _noteController,
            minLines: 3,
            maxLines: 5,
            decoration: const InputDecoration(
              labelText: 'Admin note',
              prefixIcon: Icon(Icons.sticky_note_2_rounded),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                ref
                    .read(opsControllerProvider.notifier)
                    .addAdminNote(complaint.id, _noteController.text.trim());
                Navigator.pop(context);
                _showSnack('Internal note saved.');
              },
              child: const Text('Save note'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _exportPdf(OpsState state) async {
    final doc = pw.Document();
    doc.addPage(
      pw.Page(
        build: (context) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text('MaduraiOps Weekly Operations Report',
                style:
                    pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 12),
            pw.Text('Complaints: ${state.complaints.length}'),
            pw.Text('Pending: ${state.pendingCount}'),
            pw.Text('Escalated: ${state.escalatedCount}'),
            pw.Text('Active workers: ${state.activeWorkerCount}'),
            pw.SizedBox(height: 18),
            pw.Text('Ward Scores',
                style:
                    pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
            for (final ward in state.wards)
              pw.Text(
                '${ward.ward}: ${ward.score}/100, ${ward.openComplaints} open, ${ward.resolvedToday} resolved today',
              ),
          ],
        ),
      ),
    );
    try {
      await Printing.layoutPdf(onLayout: (_) async => doc.save());
    } catch (_) {
      _showSnack('PDF export is not available on this device.');
    }
  }

  void _shareCsv(OpsState state) {
    final rows = [
      'Ward,Zone,Score,Open Complaints,Resolved Today,Satisfaction,Vendor Kg',
      for (final ward in state.wards)
        '${ward.ward},${ward.zone},${ward.score},${ward.openComplaints},${ward.resolvedToday},${ward.satisfaction},${ward.vendorKg}',
    ];
    Share.share(rows.join('\n'), subject: 'MaduraiOps ward report');
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  List<MapPinData> _workerPins(List<FieldWorker> workers) {
    const points = [
      Offset(28, 52),
      Offset(202, 70),
      Offset(96, 168),
      Offset(250, 218),
      Offset(138, 258),
    ];
    return workers.asMap().entries.map((entry) {
      final point = points[entry.key % points.length];
      final worker = entry.value;
      return MapPinData(
        label: worker.name.substring(0, 1),
        color: worker.dutyStatus == WorkerDutyStatus.onDuty
            ? AppColors.emerald
            : AppColors.muted,
        x: point.dx,
        y: point.dy,
        latitude: worker.location.latitude,
        longitude: worker.location.longitude,
      );
    }).toList();
  }

  List<MapPinData> _complaintPins(List<OpsComplaint> complaints) {
    const points = [
      Offset(64, 96),
      Offset(220, 132),
      Offset(116, 230),
      Offset(280, 164),
    ];
    return complaints.asMap().entries.map((entry) {
      final point = points[entry.key % points.length];
      final complaint = entry.value;
      return MapPinData(
        label: complaint.priority == TaskPriority.high ? '!' : 'C',
        color: complaint.priority == TaskPriority.high
            ? AppColors.danger
            : AppColors.warning,
        x: point.dx,
        y: point.dy,
        latitude: complaint.location.latitude,
        longitude: complaint.location.longitude,
      );
    }).toList();
  }

  List<MapPinData> _binPins(List<DustbinAsset> bins) {
    const points = [
      Offset(38, 238),
      Offset(184, 210),
      Offset(292, 76),
    ];
    return bins.asMap().entries.map((entry) {
      final point = points[entry.key % points.length];
      final bin = entry.value;
      return MapPinData(
        label: 'B',
        color: _binColor(bin),
        x: point.dx,
        y: point.dy,
        latitude: bin.location.latitude,
        longitude: bin.location.longitude,
      );
    }).toList();
  }
}

class _WorkerCard extends StatelessWidget {
  const _WorkerCard({required this.worker, required this.state});

  final FieldWorker worker;
  final OpsState state;

  @override
  Widget build(BuildContext context) {
    final currentTask = worker.currentTaskId == null
        ? null
        : state.complaints
            .where((complaint) => complaint.id == worker.currentTaskId)
            .firstOrNull;
    final stationary =
        DateTime.now().difference(worker.lastMovedAt).inMinutes > 120;

    return OpsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: worker.dutyStatus == WorkerDutyStatus.onDuty
                    ? AppColors.emerald.withOpacity(0.14)
                    : AppColors.muted.withOpacity(0.14),
                child: Icon(
                  worker.supervisor
                      ? Icons.supervisor_account_rounded
                      : Icons.engineering_rounded,
                  color: worker.dutyStatus == WorkerDutyStatus.onDuty
                      ? AppColors.emerald
                      : AppColors.muted,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(worker.name,
                        style: Theme.of(context).textTheme.titleMedium),
                    Text(
                      '${worker.location.ward} - ${worker.shift.label} - ${worker.phone}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              StatusBadge(
                label: worker.dutyStatus.label,
                color: worker.dutyStatus == WorkerDutyStatus.onDuty
                    ? AppColors.emerald
                    : AppColors.muted,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              StatusBadge(
                label:
                    '${worker.todayCompleted}/${worker.todayAssigned} completed',
                color: AppColors.navy,
                icon: Icons.task_alt_rounded,
              ),
              StatusBadge(
                label: '${(worker.onTimeRate * 100).round()}% on time',
                color: AppColors.saffron,
                icon: Icons.timer_rounded,
              ),
              if (stationary)
                const StatusBadge(
                  label: 'Stationary >2h',
                  color: AppColors.danger,
                  icon: Icons.warning_rounded,
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            currentTask == null
                ? 'Current task: none'
                : 'Current task: ${currentTask.id} at ${currentTask.location.label}',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}

class _ComplaintAdminCard extends StatelessWidget {
  const _ComplaintAdminCard({
    required this.complaint,
    required this.workers,
    required this.selected,
    required this.onSelected,
    required this.onAssign,
    required this.onNote,
    required this.onRecurring,
  });

  final OpsComplaint complaint;
  final List<FieldWorker> workers;
  final bool selected;
  final ValueChanged<bool> onSelected;
  final VoidCallback onAssign;
  final VoidCallback onNote;
  final VoidCallback onRecurring;

  @override
  Widget build(BuildContext context) {
    final worker = complaint.assignedWorkerId == null
        ? null
        : workers
            .where((item) => item.id == complaint.assignedWorkerId)
            .firstOrNull;
    final archived = complaint.isCompleted;

    return OpsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (archived)
                const Padding(
                  padding: EdgeInsets.only(top: 8, right: 8),
                  child:
                      Icon(Icons.inventory_2_rounded, color: AppColors.emerald),
                )
              else
                Checkbox(
                    value: selected,
                    onChanged: (value) => onSelected(value ?? false)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${complaint.id} - ${complaint.category.label}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${complaint.location.label}, ${complaint.location.ward}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              StatusBadge(
                label: complaint.status.label,
                color: _statusColor(complaint.status),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(complaint.reporterNote),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              StatusBadge(
                label: complaint.priority.label,
                color: _priorityColor(complaint.priority),
                icon: Icons.priority_high_rounded,
              ),
              StatusBadge(
                label:
                    worker == null ? 'Unassigned' : 'Assigned: ${worker.name}',
                color: worker == null ? AppColors.warning : AppColors.emerald,
                icon: Icons.person_pin_circle_rounded,
              ),
              StatusBadge(
                label: complaint.isSlaBreached
                    ? 'SLA breached'
                    : 'SLA ${_dateTime(complaint.slaDeadline)}',
                color:
                    complaint.isSlaBreached ? AppColors.danger : AppColors.navy,
                icon: Icons.schedule_rounded,
              ),
              if (complaint.recurringIssue)
                const StatusBadge(
                  label: 'Recurring Issue',
                  color: AppColors.saffron,
                  icon: Icons.repeat_rounded,
                ),
              if (archived)
                const StatusBadge(
                  label: 'Archived',
                  color: AppColors.emerald,
                  icon: Icons.inventory_2_rounded,
                ),
            ],
          ),
          if (complaint.completedAt != null) ...[
            const SizedBox(height: 10),
            _InfoRow(
              icon: Icons.verified_rounded,
              label:
                  'Completion timestamp: ${_dateTime(complaint.completedAt!)}',
            ),
          ],
          if (complaint.beforePhotoPath != null ||
              complaint.afterPhotoPath != null) ...[
            const SizedBox(height: 10),
            _InfoRow(
              icon: Icons.compare_rounded,
              label:
                  'Before: ${complaint.beforePhotoPath ?? 'missing'} | After: ${complaint.afterPhotoPath ?? 'missing'}',
            ),
          ],
          if (complaint.adminNote != null) ...[
            const SizedBox(height: 10),
            _InfoRow(
                icon: Icons.sticky_note_2_rounded, label: complaint.adminNote!),
          ],
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton.icon(
                onPressed: archived ? null : onAssign,
                icon: const Icon(Icons.assignment_ind_rounded),
                label: Text(worker == null ? 'Assign' : 'Reassign'),
              ),
              OutlinedButton.icon(
                onPressed: onNote,
                icon: const Icon(Icons.note_add_rounded),
                label: const Text('Note'),
              ),
              OutlinedButton.icon(
                onPressed: onRecurring,
                icon: const Icon(Icons.repeat_rounded),
                label: Text(complaint.recurringIssue ? 'Unflag' : 'Recurring'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WardManagementCard extends StatelessWidget {
  const _WardManagementCard({required this.ward});

  final WardScore ward;

  @override
  Widget build(BuildContext context) {
    return OpsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${ward.ward} - ${ward.zone}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              StatusBadge(
                  label: '${ward.score}/100', color: _scoreColor(ward.score)),
            ],
          ),
          const SizedBox(height: 10),
          _InfoRow(
            icon: Icons.supervisor_account_rounded,
            label: 'Supervisor: ${ward.supervisor}',
          ),
          _InfoRow(
            icon: Icons.report_problem_rounded,
            label:
                '${ward.openComplaints} open complaints, ${ward.resolvedToday} resolved today',
          ),
          const _InfoRow(
            icon: Icons.download_rounded,
            label: 'Ward report ready for PDF/Excel export',
          ),
        ],
      ),
    );
  }
}

class _VendorCard extends StatelessWidget {
  const _VendorCard({required this.vendor, required this.onStatus});

  final OpsVendor vendor;
  final ValueChanged<VendorStatus> onStatus;

  @override
  Widget build(BuildContext context) {
    return OpsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CircleAvatar(child: Icon(Icons.storefront_rounded)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(vendor.name,
                        style: Theme.of(context).textTheme.titleMedium),
                    Text('${vendor.type} - ${vendor.ward}',
                        style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
              StatusBadge(
                label: _vendorStatusLabel(vendor.status),
                color: _vendorStatusColor(vendor.status),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              StatusBadge(
                label: '${vendor.collections} collections',
                color: AppColors.navy,
                icon: Icons.local_shipping_rounded,
              ),
              StatusBadge(
                label: '${vendor.kgCollected.round()} kg',
                color: AppColors.emerald,
                icon: Icons.recycling_rounded,
              ),
              StatusBadge(
                label: '${vendor.rating.toStringAsFixed(1)} rating',
                color: AppColors.saffron,
                icon: Icons.star_rounded,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton(
                onPressed: () => onStatus(VendorStatus.approved),
                child: const Text('Approve'),
              ),
              OutlinedButton(
                onPressed: () => onStatus(VendorStatus.verified),
                child: const Text('Verify'),
              ),
              OutlinedButton(
                onPressed: () => onStatus(VendorStatus.rejected),
                child: const Text('Reject'),
              ),
              OutlinedButton(
                onPressed: () => onStatus(VendorStatus.blacklisted),
                child: const Text('Blacklist'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AlertTile extends StatelessWidget {
  const _AlertTile({required this.alert, required this.onAction});

  final OpsAlert alert;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            backgroundColor: _alertColor(alert.priority).withOpacity(0.14),
            child: Icon(Icons.notification_important_rounded,
                color: _alertColor(alert.priority)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(alert.title,
                    style: Theme.of(context).textTheme.titleSmall),
                Text(alert.detail,
                    style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          TextButton(
            onPressed: alert.resolved ? null : onAction,
            child: Text(alert.resolved ? 'Done' : alert.action),
          ),
        ],
      ),
    );
  }
}

class _WardScoreRow extends StatelessWidget {
  const _WardScoreRow({required this.ward});

  final WardScore ward;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('${ward.ward} - ${ward.zone}',
                    style: Theme.of(context).textTheme.titleSmall),
              ),
              Text(
                '${ward.score}',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: _scoreColor(ward.score),
                    ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          LinearProgressIndicator(
            value: ward.score / 100,
            minHeight: 9,
            borderRadius: BorderRadius.circular(99),
            backgroundColor: AppColors.muted.withOpacity(0.16),
            color: _scoreColor(ward.score),
          ),
        ],
      ),
    );
  }
}

class _DashboardPanel extends StatelessWidget {
  const _DashboardPanel({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return OpsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          SizedBox(height: 210, child: child),
        ],
      ),
    );
  }
}

class _CityHeatmapPanel extends StatelessWidget {
  const _CityHeatmapPanel({required this.state});

  final OpsState state;

  @override
  Widget build(BuildContext context) {
    final ranked = [...state.wards]..sort((a, b) => a.score.compareTo(b.score));
    return OpsCard(
      color: AppColors.navy.withOpacity(0.06),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.grid_view_rounded, color: AppColors.navy),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'City Heatmap Layers',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              const StatusBadge(
                label: 'Complaints + bins',
                color: AppColors.navy,
                icon: Icons.layers_rounded,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Darker risk rows combine open complaints, cleanliness score, and smart-bin alerts for dispatch planning.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          for (final ward in ranked.take(4))
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  SizedBox(
                    width: 92,
                    child: Text(
                      ward.ward,
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                  ),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: (100 - ward.score).clamp(0, 100) / 100,
                        minHeight: 12,
                        color: _scoreColor(ward.score),
                        backgroundColor: AppColors.muted.withOpacity(0.14),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text('${ward.openComplaints} open'),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _SmartBinAnalyticsPanel extends StatelessWidget {
  const _SmartBinAnalyticsPanel({required this.bins});

  final List<DustbinAsset> bins;

  @override
  Widget build(BuildContext context) {
    final alertCount = bins.where((bin) => bin.overflowAlert).length;
    final avgFill = bins.isEmpty
        ? 0
        : (bins.fold<int>(0, (sum, bin) => sum + bin.fillLevelPercent) /
                bins.length)
            .round();
    return OpsCard(
      color: AppColors.emerald.withOpacity(0.08),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Smart Bin Analytics',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 12),
          _MetricWrap(
            children: [
              MetricTile(
                label: 'Average fill',
                value: '$avgFill%',
                icon: Icons.waterfall_chart_rounded,
                color: avgFill >= 80 ? AppColors.danger : AppColors.emerald,
              ),
              MetricTile(
                label: 'Overflow alerts',
                value: '$alertCount',
                icon: Icons.warning_rounded,
                color: alertCount == 0 ? AppColors.emerald : AppColors.danger,
              ),
              MetricTile(
                label: 'Monitored bins',
                value: '${bins.length}',
                icon: Icons.delete_outline_rounded,
                color: AppColors.navy,
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (final bin in bins.where((item) => item.overflowAlert).take(3))
            _InfoRow(
              icon: Icons.route_rounded,
              label:
                  'AI route suggestion: send nearest collection route to ${bin.id} (${bin.fillLevelPercent}% full, ${bin.location.label}).',
            ),
          if (!bins.any((item) => item.overflowAlert))
            const _InfoRow(
              icon: Icons.check_circle_rounded,
              label: 'No high-risk smart bins in the current feed.',
            ),
        ],
      ),
    );
  }
}

class _ComplaintsLineChart extends StatelessWidget {
  const _ComplaintsLineChart({required this.state});

  final OpsState state;

  @override
  Widget build(BuildContext context) {
    final spots = <FlSpot>[
      const FlSpot(0, 4),
      FlSpot(1, state.pendingCount + 2),
      FlSpot(2, state.complaints.length + 1),
      FlSpot(3, state.complaints.length + 4),
      FlSpot(4, state.pendingCount + state.escalatedCount + 3),
    ];
    return LineChart(
      LineChartData(
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        titlesData: const FlTitlesData(show: false),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: AppColors.emerald,
            barWidth: 4,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              color: AppColors.emerald.withOpacity(0.14),
            ),
          ),
        ],
      ),
    );
  }
}

class _ComplaintPieChart extends StatelessWidget {
  const _ComplaintPieChart({required this.state});

  final OpsState state;

  @override
  Widget build(BuildContext context) {
    final resolved = state.complaints
        .where((item) => item.status == TaskStatus.completed)
        .length;
    final escalated = state.escalatedCount;
    final pending =
        (state.pendingCount - escalated).clamp(0, state.pendingCount);
    return PieChart(
      PieChartData(
        centerSpaceRadius: 34,
        sectionsSpace: 3,
        sections: [
          PieChartSectionData(
            value: resolved.toDouble(),
            title: 'Resolved',
            color: AppColors.emerald,
            radius: 62,
            titleStyle: const TextStyle(color: Colors.white, fontSize: 11),
          ),
          PieChartSectionData(
            value: pending.toDouble(),
            title: 'Pending',
            color: AppColors.saffron,
            radius: 62,
            titleStyle: const TextStyle(color: Colors.white, fontSize: 11),
          ),
          PieChartSectionData(
            value: escalated.toDouble(),
            title: 'Escalated',
            color: AppColors.danger,
            radius: 62,
            titleStyle: const TextStyle(color: Colors.white, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _WardBarChart extends StatelessWidget {
  const _WardBarChart({required this.state});

  final OpsState state;

  @override
  Widget build(BuildContext context) {
    return BarChart(
      BarChartData(
        minY: 0,
        maxY: 100,
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index < 0 || index >= state.wards.length) {
                  return const SizedBox.shrink();
                }
                return Text(
                  state.wards[index].ward.replaceAll('Ward ', 'W'),
                  style: const TextStyle(fontSize: 10),
                );
              },
            ),
          ),
        ),
        barGroups: [
          for (var i = 0; i < state.wards.length; i++)
            BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: state.wards[i].score.toDouble(),
                  width: 18,
                  borderRadius: BorderRadius.circular(6),
                  color: _scoreColor(state.wards[i].score),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _WorkerBarChart extends StatelessWidget {
  const _WorkerBarChart({required this.state});

  final OpsState state;

  @override
  Widget build(BuildContext context) {
    return BarChart(
      BarChartData(
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          leftTitles:
              const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index < 0 || index >= state.workers.length) {
                  return const SizedBox.shrink();
                }
                return Text(
                  state.workers[index].name.split(' ').last,
                  style: const TextStyle(fontSize: 10),
                );
              },
            ),
          ),
        ),
        barGroups: [
          for (var i = 0; i < state.workers.length; i++)
            BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: state.workers[i].todayCompleted.toDouble(),
                  width: 18,
                  borderRadius: BorderRadius.circular(6),
                  color: AppColors.navy,
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _MetricWrap extends StatelessWidget {
  const _MetricWrap({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 680 ? 4 : 2;
        final width = (constraints.maxWidth - ((columns - 1) * 12)) / columns;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: children
              .map((child) => SizedBox(width: width, child: child))
              .toList(),
        );
      },
    );
  }
}

class _ChartGrid extends StatelessWidget {
  const _ChartGrid({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 760 ? 2 : 1;
        final width = (constraints.maxWidth - ((columns - 1) * 12)) / columns;
        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: children
              .map((child) => SizedBox(width: width, child: child))
              .toList(),
        );
      },
    );
  }
}

class _FilterWrap extends StatelessWidget {
  const _FilterWrap({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 760 ? 3 : 1;
        final width = (constraints.maxWidth - ((columns - 1) * 10)) / columns;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: children
              .map((child) => SizedBox(width: width, child: child))
              .toList(),
        );
      },
    );
  }
}

class _DropdownFilter extends StatelessWidget {
  const _DropdownFilter({
    required this.label,
    required this.value,
    required this.values,
    required this.onChanged,
    this.labelFor,
  });

  final String label;
  final String value;
  final List<String> values;
  final ValueChanged<String> onChanged;
  final String Function(String value)? labelFor;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      value: value,
      decoration: InputDecoration(labelText: label),
      items: [
        for (final item in values)
          DropdownMenuItem<String>(
            value: item,
            child: Text(labelFor?.call(item) ?? item),
          ),
      ],
      onChanged: (value) {
        if (value != null) {
          onChanged(value);
        }
      },
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.trailing});

  final String title;
  final String trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleLarge),
        ),
        Text(
          trailing,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: AppColors.muted,
                fontWeight: FontWeight.w800,
              ),
        ),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppColors.muted),
          const SizedBox(width: 9),
          Expanded(child: Text(label)),
        ],
      ),
    );
  }
}

extension _FirstOrNull<T> on Iterable<T> {
  T? get firstOrNull {
    final iterator = this.iterator;
    if (iterator.moveNext()) {
      return iterator.current;
    }
    return null;
  }
}

Color _priorityColor(TaskPriority priority) {
  switch (priority) {
    case TaskPriority.low:
      return AppColors.emerald;
    case TaskPriority.medium:
      return AppColors.saffron;
    case TaskPriority.high:
      return AppColors.danger;
  }
}

Color _statusColor(TaskStatus status) {
  switch (status) {
    case TaskStatus.assigned:
      return AppColors.navy;
    case TaskStatus.accepted:
      return AppColors.saffron;
    case TaskStatus.declined:
      return AppColors.muted;
    case TaskStatus.arrived:
      return AppColors.warning;
    case TaskStatus.inProgress:
      return AppColors.emerald;
    case TaskStatus.escalated:
      return AppColors.danger;
    case TaskStatus.completed:
      return AppColors.emerald;
  }
}

Color _scoreColor(int score) {
  if (score >= 80) {
    return AppColors.emerald;
  }
  if (score >= 65) {
    return AppColors.saffron;
  }
  return AppColors.danger;
}

Color _alertColor(AlertPriority priority) {
  switch (priority) {
    case AlertPriority.critical:
      return AppColors.danger;
    case AlertPriority.high:
      return AppColors.saffron;
    case AlertPriority.medium:
      return AppColors.navy;
  }
}

Color _conditionColor(ResourceCondition condition) {
  switch (condition) {
    case ResourceCondition.good:
      return AppColors.emerald;
    case ResourceCondition.maintenanceDue:
      return AppColors.saffron;
    case ResourceCondition.damaged:
      return AppColors.danger;
    case ResourceCondition.missing:
      return AppColors.muted;
  }
}

Color _binColor(DustbinAsset bin) {
  if (bin.fillLevelPercent >= 90 ||
      bin.condition == ResourceCondition.damaged) {
    return AppColors.danger;
  }
  if (bin.fillLevelPercent >= 80 ||
      bin.condition == ResourceCondition.maintenanceDue) {
    return AppColors.saffron;
  }
  return AppColors.emerald;
}

String _conditionLabel(ResourceCondition condition) {
  switch (condition) {
    case ResourceCondition.good:
      return 'Good';
    case ResourceCondition.maintenanceDue:
      return 'Maintenance';
    case ResourceCondition.damaged:
      return 'Damaged';
    case ResourceCondition.missing:
      return 'Missing';
  }
}

Color _vendorStatusColor(VendorStatus status) {
  switch (status) {
    case VendorStatus.pending:
      return AppColors.saffron;
    case VendorStatus.approved:
      return AppColors.navy;
    case VendorStatus.verified:
      return AppColors.emerald;
    case VendorStatus.rejected:
      return AppColors.muted;
    case VendorStatus.blacklisted:
      return AppColors.danger;
  }
}

String _vendorStatusLabel(VendorStatus status) {
  switch (status) {
    case VendorStatus.pending:
      return 'Pending';
    case VendorStatus.approved:
      return 'Approved';
    case VendorStatus.verified:
      return 'Corporation Verified';
    case VendorStatus.rejected:
      return 'Rejected';
    case VendorStatus.blacklisted:
      return 'Blacklisted';
  }
}

String _date(DateTime value) => DateFormat('dd MMM').format(value);

String _dateTime(DateTime value) => DateFormat('dd MMM, hh:mm a').format(value);
