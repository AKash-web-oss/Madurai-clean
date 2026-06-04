import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_colors.dart';
import '../../core/widgets/brand_app_bar.dart';
import '../../core/widgets/metric_tile.dart';
import '../../core/widgets/ops_ai_panel.dart';
import '../../core/widgets/ops_card.dart';
import '../../core/widgets/ops_map_preview.dart';
import '../../core/widgets/status_badge.dart';
import '../ops_ai_chat_screen.dart';
import '../ops_models.dart';
import '../ops_state.dart';

class WorkerShell extends ConsumerStatefulWidget {
  const WorkerShell({super.key});

  @override
  ConsumerState<WorkerShell> createState() => _WorkerShellState();
}

class _WorkerShellState extends ConsumerState<WorkerShell> {
  final _picker = ImagePicker();
  late final TextEditingController _vehicleController;
  late final TextEditingController _fuelController;
  late final TextEditingController _reportNoteController;
  late final TextEditingController _escalationController;
  int _selectedIndex = 0;
  ComplaintDashboardFilter _taskFilter = ComplaintDashboardFilter.active;

  @override
  void initState() {
    super.initState();
    final state = ref.read(opsControllerProvider);
    _vehicleController = TextEditingController(text: state.vehicleNumber);
    _fuelController = TextEditingController(text: state.fuelLog);
    _reportNoteController = TextEditingController();
    _escalationController = TextEditingController();
  }

  @override
  void dispose() {
    _vehicleController.dispose();
    _fuelController.dispose();
    _reportNoteController.dispose();
    _escalationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(opsControllerProvider);
    final activeTasks = state.activeWorkerTasks.length;

    return Scaffold(
      appBar: _selectedIndex == 0
          ? null
          : BrandAppBar(
              title: 'Field Worker Console',
              subtitle:
                  '${state.currentWorker.name} - ${state.currentWorker.location.ward}',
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
            _buildTaskBoard(state),
            _buildRoutePlan(state),
            _buildExecutionCenter(state),
            _buildVehicleCheck(state),
            _buildDailyReport(state),
            OpsAiChatScreen(
              mode: 'worker',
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
              count: activeTasks,
              child: const Icon(Icons.assignment_rounded),
            ),
            label: 'Tasks',
          ),
          const NavigationDestination(
            icon: Icon(Icons.route_rounded),
            label: 'Route',
          ),
          NavigationDestination(
            icon: Badge.count(
              count: state.workerTasks.where((task) => task.isActive).length,
              child: const Icon(Icons.task_alt_rounded),
            ),
            label: 'Execute',
          ),
          const NavigationDestination(
            icon: Icon(Icons.local_shipping_rounded),
            label: 'Vehicle',
          ),
          const NavigationDestination(
            icon: Icon(Icons.analytics_rounded),
            label: 'Report',
          ),
          const NavigationDestination(
            icon: Icon(Icons.auto_awesome_rounded),
            label: 'Ops AI',
          ),
        ],
      ),
    );
  }

  Widget _buildTaskBoard(OpsState state) {
    final worker = state.currentWorker;
    final activeTasks = state.activeWorkerTasks;
    final completedTasks = state.completedWorkerTasks;
    final ward = state.wards.firstWhere(
      (item) => item.ward == worker.location.ward,
      orElse: () => state.wards.first,
    );

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        _FigmaWorkerHomeHeader(
          state: state,
          onNavigate: (index) => setState(() => _selectedIndex = index),
          onRoleSelection: () => context.go('/'),
        ),
        const SizedBox(height: 14),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: OpsAiPanel(mode: 'worker'),
        ),
        const SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: OpsCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: AppColors.emerald.withOpacity(0.14),
                      child: const Icon(Icons.engineering_rounded,
                          color: AppColors.emerald),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            worker.name,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            '${worker.shift.label} shift - ${worker.location.zone}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: state.workerDuty == WorkerDutyStatus.onDuty,
                      onChanged: (value) => ref
                          .read(opsControllerProvider.notifier)
                          .setDuty(value
                              ? WorkerDutyStatus.onDuty
                              : WorkerDutyStatus.offDuty),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'தமிழில் பேசுங்கள்: route, arrived, complete, report.',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: AppColors.primaryContainer,
                        fontWeight: FontWeight.w900,
                      ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    StatusBadge(
                      label: state.workerDuty.label,
                      color: state.workerDuty == WorkerDutyStatus.onDuty
                          ? AppColors.emerald
                          : AppColors.muted,
                      icon: Icons.radio_button_checked_rounded,
                    ),
                    StatusBadge(
                      label: '${ward.ward} score ${ward.score}',
                      color: _scoreColor(ward.score),
                      icon: Icons.health_and_safety_rounded,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _MetricWrap(
            children: [
              MetricTile(
                label: 'Assigned today',
                value: '${worker.todayAssigned}',
                icon: Icons.assignment_rounded,
                color: AppColors.navy,
              ),
              MetricTile(
                label: 'Completed',
                value: '${worker.todayCompleted}',
                icon: Icons.check_circle_rounded,
                color: AppColors.emerald,
              ),
              MetricTile(
                label: 'On-time rate',
                value: '${(worker.onTimeRate * 100).round()}%',
                icon: Icons.timer_rounded,
                color: AppColors.saffron,
              ),
              MetricTile(
                label: 'Quality rating',
                value: worker.qualityRating.toStringAsFixed(1),
                icon: Icons.star_rounded,
                color: AppColors.warning,
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SegmentedButton<ComplaintDashboardFilter>(
            segments: [
              for (final filter in ComplaintDashboardFilter.values)
                ButtonSegment(
                  value: filter,
                  label: Text(filter.label),
                ),
            ],
            selected: {_taskFilter},
            onSelectionChanged: (value) =>
                setState(() => _taskFilter = value.first),
          ),
        ),
        const SizedBox(height: 18),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_taskFilter != ComplaintDashboardFilter.completed) ...[
                _SectionTitle(
                  title: "Today's Active Task Assignment Board",
                  trailing: '${activeTasks.length} active',
                ),
                const SizedBox(height: 10),
                if (activeTasks.isEmpty)
                  const _EmptyState(
                    icon: Icons.inbox_rounded,
                    title: 'No active tasks assigned',
                    subtitle: 'New dispatches from admin will appear here.',
                  )
                else
                  ...activeTasks.map(
                    (task) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _TaskCard(
                        task: task,
                        distanceKm: worker.location.distanceKmTo(task.location),
                        onAccept: () => ref
                            .read(opsControllerProvider.notifier)
                            .acceptTask(task.id),
                        onDecline: () => ref
                            .read(opsControllerProvider.notifier)
                            .declineTask(task.id),
                        onNavigate: () => _openNavigation(task),
                        onDetails: () => _showComplaintDetails(task),
                      ),
                    ),
                  ),
              ],
              if (_taskFilter == ComplaintDashboardFilter.all)
                const SizedBox(height: 8),
              if (_taskFilter != ComplaintDashboardFilter.active) ...[
                _SectionTitle(
                  title: 'Completed Tasks History',
                  trailing: '${completedTasks.length} completed',
                ),
                const SizedBox(height: 10),
                if (completedTasks.isEmpty)
                  const _EmptyState(
                    icon: Icons.history_rounded,
                    title: 'No completed tasks yet',
                    subtitle: 'Completed proof records will appear here.',
                  )
                else
                  ...completedTasks.map(
                    (task) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: _CompletedTaskTile(
                        task: task,
                        onDetails: () => _showComplaintDetails(task),
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRoutePlan(OpsState state) {
    final tasks = state.workerTasks
        .where((task) =>
            task.status != TaskStatus.completed &&
            task.status != TaskStatus.declined)
        .toList();
    final worker = state.currentWorker;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        _SectionTitle(
          title: 'Daily Route Plan',
          trailing: '${tasks.length} stops',
        ),
        const SizedBox(height: 10),
        OpsMapPreview(
          pins: [
            ..._taskPins(tasks),
            ..._binPins(state.dustbins),
          ],
          showRoute: true,
          height: 340,
        ),
        const SizedBox(height: 14),
        _buildSmartBinMonitoring(state),
        const SizedBox(height: 14),
        OpsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Optimized stop order',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              if (tasks.isEmpty)
                const Text('No open assigned stops.')
              else
                ...tasks.asMap().entries.map((entry) {
                  final index = entry.key + 1;
                  final task = entry.value;
                  final distance = worker.location
                      .distanceKmTo(task.location)
                      .toStringAsFixed(1);
                  return _RouteStop(
                    index: index,
                    task: task,
                    distance: '$distance km',
                    onNavigate: () => _openNavigation(task),
                  );
                }),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSmartBinMonitoring(OpsState state) {
    final bins = state.dustbins;
    final alertBins = bins.where((bin) => bin.overflowAlert).toList();
    final routeHint = alertBins.isEmpty
        ? 'AI route suggestion: continue assigned complaint route.'
        : 'AI route suggestion: prioritize ${alertBins.first.id} before lower-risk stops.';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionTitle(
          title: 'Smart Bin Monitoring',
          trailing:
              '${alertBins.length} alert${alertBins.length == 1 ? '' : 's'}',
        ),
        const SizedBox(height: 10),
        OpsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _InfoRow(
                icon: Icons.auto_awesome_rounded,
                label: routeHint,
              ),
              const SizedBox(height: 8),
              if (bins.isEmpty)
                const Text('No smart-bin feed available for this route.')
              else
                for (final bin in bins.take(4))
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: _binColor(bin).withOpacity(0.14),
                      child: Icon(Icons.delete_rounded, color: _binColor(bin)),
                    ),
                    title: Text('${bin.id} - ${bin.location.label}'),
                    subtitle: Text(
                      '${bin.ward} - ${bin.statusLabel} - ${bin.overflowPredictionLabel}',
                    ),
                    trailing: StatusBadge(
                      label: '${bin.fillLevelPercent}%',
                      color: _binColor(bin),
                      icon: Icons.waterfall_chart_rounded,
                    ),
                  ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildExecutionCenter(OpsState state) {
    final executable = state.activeWorkerTasks;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        const _SectionTitle(
          title: 'Task Execution & Status Update',
          trailing: 'Live sync ready',
        ),
        const SizedBox(height: 10),
        if (executable.isEmpty)
          const _EmptyState(
            icon: Icons.task_alt_rounded,
            title: 'No active execution tasks',
            subtitle: 'Accept a task from the assignment board to begin.',
          )
        else
          ...executable.map(
            (task) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: OpsCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          backgroundColor:
                              _priorityColor(task.priority).withOpacity(0.14),
                          child: Icon(_categoryIcon(task.category),
                              color: _priorityColor(task.priority)),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                task.id,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              Text(
                                task.location.label,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        StatusBadge(
                          label: task.status.label,
                          color: _statusColor(task.status),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _InfoRow(
                      icon: Icons.description_rounded,
                      label: task.reporterNote,
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        FilledButton.icon(
                          onPressed: task.status == TaskStatus.assigned ||
                                  task.status == TaskStatus.accepted
                              ? () => ref
                                  .read(opsControllerProvider.notifier)
                                  .markArrived(task.id)
                              : null,
                          icon: const Icon(Icons.place_rounded),
                          label: const Text("I've Arrived"),
                        ),
                        OutlinedButton.icon(
                          onPressed: task.beforePhotoPath == null
                              ? () => _capturePhoto(task.id, before: true)
                              : null,
                          icon: const Icon(Icons.camera_alt_rounded),
                          label: const Text('Before'),
                        ),
                        OutlinedButton.icon(
                          onPressed: task.status == TaskStatus.arrived ||
                                  task.status == TaskStatus.accepted
                              ? () => ref
                                  .read(opsControllerProvider.notifier)
                                  .markInProgress(task.id)
                              : null,
                          icon: const Icon(Icons.cleaning_services_rounded),
                          label: const Text('Start'),
                        ),
                        OutlinedButton.icon(
                          onPressed: task.afterPhotoPath == null
                              ? () => _capturePhoto(task.id, before: false)
                              : null,
                          icon: const Icon(Icons.add_a_photo_rounded),
                          label: const Text('After'),
                        ),
                        FilledButton.icon(
                          onPressed: task.afterPhotoPath != null &&
                                  task.status == TaskStatus.inProgress
                              ? () {
                                  final completed = ref
                                      .read(opsControllerProvider.notifier)
                                      .completeTask(
                                        task.id,
                                        note: _reportNoteController.text.trim(),
                                      );
                                  _showSnack(completed
                                      ? 'Task completed and moved to history.'
                                      : 'Upload an after image before completing.');
                                }
                              : null,
                          icon: const Icon(Icons.verified_rounded),
                          label: const Text('Complete'),
                        ),
                        OutlinedButton.icon(
                          onPressed: () => _showEscalationSheet(task),
                          icon: const Icon(Icons.priority_high_rounded),
                          label: const Text('Escalate'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _reportNoteController,
                      minLines: 1,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'Worker remarks',
                        prefixIcon: Icon(Icons.notes_rounded),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        StatusBadge(
                          label: task.beforePhotoPath == null
                              ? 'Before pending'
                              : 'Before captured',
                          color: task.beforePhotoPath == null
                              ? AppColors.warning
                              : AppColors.emerald,
                          icon: Icons.photo_camera_rounded,
                        ),
                        StatusBadge(
                          label: task.afterPhotoPath == null
                              ? 'After pending'
                              : 'After captured',
                          color: task.afterPhotoPath == null
                              ? AppColors.warning
                              : AppColors.emerald,
                          icon: Icons.photo_library_rounded,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildVehicleCheck(OpsState state) {
    final worker = state.currentWorker;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        const _SectionTitle(
          title: 'Collection Vehicle Check',
          trailing: 'Shift log',
        ),
        const SizedBox(height: 10),
        OpsCard(
          child: Column(
            children: [
              TextField(
                controller: _vehicleController,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(
                  labelText: 'Vehicle number',
                  prefixIcon: Icon(Icons.local_shipping_rounded),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _fuelController,
                minLines: 2,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Fuel log / depot notes',
                  prefixIcon: Icon(Icons.local_gas_station_rounded),
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    ref.read(opsControllerProvider.notifier).saveVehicleLog(
                          _vehicleController.text.trim(),
                          _fuelController.text.trim(),
                        );
                    _showSnack('Vehicle log saved.');
                  },
                  icon: const Icon(Icons.save_rounded),
                  label: const Text('Save vehicle log'),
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
              Text(
                'Report vehicle issue',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final issue in const [
                    'Breakdown',
                    'Full tank',
                    'Mechanical problem',
                    'Tyre issue',
                  ])
                    ActionChip(
                      avatar: const Icon(Icons.report_problem_rounded),
                      label: Text(issue),
                      onPressed: () => _raiseWorkerAlert(
                        'Vehicle issue',
                        '${worker.name} reported $issue for ${_vehicleController.text}.',
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        OpsCard(
          color: AppColors.danger.withOpacity(0.08),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Emergency escalation',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final reason in const [
                    'Dangerous waste',
                    'Public health hazard',
                    'Aggressive citizen',
                    'Heavy machinery needed',
                  ])
                    ActionChip(
                      avatar: const Icon(Icons.sos_rounded),
                      label: Text(reason),
                      onPressed: () => _raiseWorkerAlert(
                        'Emergency escalation',
                        '${worker.name} requested supervisor support: $reason.',
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDailyReport(OpsState state) {
    final worker = state.currentWorker;
    final ward = state.wards.firstWhere(
      (item) => item.ward == worker.location.ward,
      orElse: () => state.wards.first,
    );
    final photoTasks = state.workerTasks
        .where((task) =>
            task.beforePhotoPath != null || task.afterPhotoPath != null)
        .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        const _SectionTitle(
          title: 'Worker Daily Report',
          trailing: 'One tap submit',
        ),
        const SizedBox(height: 10),
        _MetricWrap(
          children: [
            MetricTile(
              label: 'Completed / Assigned',
              value: '${worker.todayCompleted}/${worker.todayAssigned}',
              icon: Icons.fact_check_rounded,
              color: AppColors.emerald,
            ),
            const MetricTile(
              label: 'Distance covered',
              value: '18.4 km',
              icon: Icons.timeline_rounded,
              color: AppColors.navy,
            ),
            const MetricTile(
              label: 'Time on duty',
              value: '6h 20m',
              icon: Icons.schedule_rounded,
              color: AppColors.saffron,
            ),
            MetricTile(
              label: 'Perfect streak',
              value: '${worker.perfectStreakDays} days',
              icon: Icons.local_fire_department_rounded,
              color: AppColors.warning,
            ),
          ],
        ),
        const SizedBox(height: 14),
        OpsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${ward.ward} cleanliness score',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  StatusBadge(
                    label: '${ward.score}/100',
                    color: _scoreColor(ward.score),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              LinearProgressIndicator(
                value: ward.score / 100,
                minHeight: 10,
                borderRadius: BorderRadius.circular(99),
                backgroundColor: AppColors.muted.withOpacity(0.18),
                color: _scoreColor(ward.score),
              ),
              const SizedBox(height: 12),
              Text(
                'Resolved today: ${ward.resolvedToday}  -  Avg resolution: ${ward.resolutionHours.toStringAsFixed(1)}h',
                style: Theme.of(context).textTheme.bodySmall,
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
                'Photo log',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 10),
              if (photoTasks.isEmpty)
                const Text('No captured proof photos yet.')
              else
                ...photoTasks.map(
                  (task) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const CircleAvatar(
                      child: Icon(Icons.photo_library_rounded),
                    ),
                    title: Text(task.id),
                    subtitle: Text(
                      'Before: ${task.beforePhotoPath ?? 'pending'}\nAfter: ${task.afterPhotoPath ?? 'pending'}',
                    ),
                    isThreeLine: true,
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
              Text(
                'Performance tracker',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              _InfoRow(
                icon: Icons.calendar_view_week_rounded,
                label: '${worker.weekCompleted} tasks completed this week',
              ),
              _InfoRow(
                icon: Icons.calendar_month_rounded,
                label: '${worker.monthCompleted} tasks completed this month',
              ),
              _InfoRow(
                icon: Icons.star_rate_rounded,
                label:
                    '${worker.qualityRating.toStringAsFixed(1)} average quality review',
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    ref
                        .read(opsControllerProvider.notifier)
                        .submitDailyReport();
                    _showSnack('Daily report submitted to admin.');
                  },
                  icon: const Icon(Icons.send_rounded),
                  label: const Text('Submit daily report'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _capturePhoto(String complaintId, {required bool before}) async {
    XFile? image;
    try {
      image = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 72,
        maxWidth: 1600,
      );
      if (!mounted) {
        return;
      }
    } catch (_) {
      if (!mounted) {
        return;
      }
      _showSnack('Unable to capture photo on this device.');
      return;
    }
    if (image == null) {
      _showSnack('No photo was attached.');
      return;
    }

    final path = image.path;
    final controller = ref.read(opsControllerProvider.notifier);
    if (before) {
      controller.attachBeforePhoto(complaintId, path);
    } else {
      controller.attachAfterPhoto(complaintId, path);
    }
    _showSnack(before ? 'Before photo attached.' : 'After photo attached.');
  }

  Future<void> _openNavigation(OpsComplaint task) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=${task.location.latitude},${task.location.longitude}',
    );
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && mounted) {
      _showSnack('Unable to open navigation on this device.');
    }
  }

  void _showComplaintDetails(OpsComplaint task) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.only(
              left: 18,
              right: 18,
              top: 18,
              bottom: MediaQuery.of(context).viewInsets.bottom + 18,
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
                          task.id,
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                      ),
                      StatusBadge(
                        label: task.priority.label,
                        color: _priorityColor(task.priority),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _InfoRow(
                    icon: Icons.category_rounded,
                    label: task.category.label,
                  ),
                  _InfoRow(
                    icon: Icons.place_rounded,
                    label:
                        '${task.location.label}, ${task.location.ward}, ${task.location.zone}',
                  ),
                  _InfoRow(
                    icon: Icons.schedule_rounded,
                    label:
                        'SLA ${task.isSlaBreached ? 'breached' : 'due'} at ${_dateTime(task.slaDeadline)}',
                  ),
                  _InfoRow(
                    icon: Icons.comment_rounded,
                    label: task.reporterNote,
                  ),
                  if (task.assignedWorkerName != null)
                    _InfoRow(
                      icon: Icons.engineering_rounded,
                      label: 'Assigned worker: ${task.assignedWorkerName}',
                    ),
                  if (task.completedAt != null)
                    _InfoRow(
                      icon: Icons.verified_rounded,
                      label: 'Completed at ${_dateTime(task.completedAt!)}',
                    ),
                  if (task.beforePhotoPath != null)
                    _InfoRow(
                      icon: Icons.photo_camera_rounded,
                      label: 'Before image: ${task.beforePhotoPath}',
                    ),
                  if (task.afterPhotoPath != null)
                    _InfoRow(
                      icon: Icons.photo_library_rounded,
                      label: 'After image: ${task.afterPhotoPath}',
                    ),
                  if (task.recurringIssue)
                    const Padding(
                      padding: EdgeInsets.only(top: 8),
                      child: StatusBadge(
                        label: 'Recurring Issue',
                        color: AppColors.saffron,
                        icon: Icons.repeat_rounded,
                      ),
                    ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: QrImageView(
                          data: task.id,
                          size: 96,
                          gapless: false,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          'Complaint ticket QR for audit trail and supervisor review.',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showEscalationSheet(OpsComplaint task) {
    _escalationController.clear();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: EdgeInsets.only(
              left: 18,
              right: 18,
              top: 18,
              bottom: MediaQuery.of(context).viewInsets.bottom + 18,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Escalate ${task.id}',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _escalationController,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Escalation reason',
                    prefixIcon: Icon(Icons.priority_high_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () {
                      final reason = _escalationController.text.trim().isEmpty
                          ? 'Supervisor support required'
                          : _escalationController.text.trim();
                      ref
                          .read(opsControllerProvider.notifier)
                          .escalateTask(task.id, reason);
                      Navigator.pop(context);
                      _showSnack('Escalation sent to supervisor.');
                    },
                    icon: const Icon(Icons.sos_rounded),
                    label: const Text('Send escalation'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _raiseWorkerAlert(String title, String detail) {
    ref.read(opsControllerProvider.notifier).raiseWorkerAlert(title, detail);
    _showSnack('Supervisor alert sent.');
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  List<MapPinData> _taskPins(List<OpsComplaint> tasks) {
    const points = [
      Offset(26, 42),
      Offset(176, 76),
      Offset(78, 172),
      Offset(238, 216),
      Offset(132, 266),
    ];
    return tasks.asMap().entries.map((entry) {
      final point = points[entry.key % points.length];
      return MapPinData(
        label: '${entry.key + 1}',
        color: _priorityColor(entry.value.priority),
        x: point.dx,
        y: point.dy,
        latitude: entry.value.location.latitude,
        longitude: entry.value.location.longitude,
      );
    }).toList();
  }

  List<MapPinData> _binPins(List<DustbinAsset> bins) {
    const points = [
      Offset(52, 254),
      Offset(214, 246),
      Offset(292, 108),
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

class _FigmaWorkerHomeHeader extends StatelessWidget {
  const _FigmaWorkerHomeHeader({
    required this.state,
    required this.onNavigate,
    required this.onRoleSelection,
  });

  final OpsState state;
  final ValueChanged<int> onNavigate;
  final VoidCallback onRoleSelection;

  @override
  Widget build(BuildContext context) {
    final worker = state.currentWorker;
    final criticalBins =
        state.dustbins.where((bin) => bin.overflowAlert).length;
    final progress = worker.todayAssigned == 0
        ? 0.0
        : (worker.todayCompleted / worker.todayAssigned).clamp(0.0, 1.0);
    return Column(
      children: [
        Container(
          color: Colors.white,
          padding: EdgeInsets.fromLTRB(
            20,
            MediaQuery.paddingOf(context).top + 14,
            20,
            14,
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: const BoxDecoration(
                  gradient: AppColors.opsGradient,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.delete_rounded,
                    color: Colors.white, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Madurai_Ops',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: AppColors.ink,
                            fontWeight: FontWeight.w900,
                          ),
                    ),
                    Text(
                      'மதுரை ஸ்மார்ட் சிட்டி',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.muted,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ],
                ),
              ),
              IconButton.filledTonal(
                onPressed: onRoleSelection,
                icon: const Icon(Icons.notifications_none_rounded),
              ),
              const SizedBox(width: 8),
              IconButton.filledTonal(
                onPressed: onRoleSelection,
                icon: const Icon(Icons.settings_rounded),
              ),
            ],
          ),
        ),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(21, 24, 21, 20),
          decoration: const BoxDecoration(
            gradient: AppColors.opsGradient,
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
                          'வணக்கம் / Good Morning',
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w800,
                                  ),
                        ),
                        Text(
                          '${worker.name} 👋',
                          style: Theme.of(context)
                              .textTheme
                              .headlineMedium
                              ?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                              ),
                        ),
                        Text(
                          '${worker.location.ward} • Sanitation Worker',
                          style:
                              Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        const CircleAvatar(
                          radius: 17,
                          backgroundColor: Color(0xFF3B82F6),
                          foregroundColor: Colors.white,
                          child: Text('MK'),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          worker.name,
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900,
                                  ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.72),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            "Today's Progress",
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w900,
                                ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 7),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Text(
                            '• On Duty',
                            style: TextStyle(
                              color: AppColors.navy,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    LinearProgressIndicator(
                      value: progress,
                      minHeight: 9,
                      borderRadius: BorderRadius.circular(99),
                      color: const Color(0xFF10B981),
                      backgroundColor: Colors.white,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      '${worker.todayCompleted}/${worker.todayAssigned} Tasks Complete • ${worker.todayAssigned - worker.todayCompleted} Remaining',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(21, 16, 21, 0),
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF1F2),
              borderRadius: BorderRadius.circular(18),
              border: const Border(
                left: BorderSide(color: Color(0xFFEF4444), width: 4),
              ),
            ),
            child: Row(
              children: [
                const Icon(Icons.warning_amber_rounded,
                    color: Color(0xFFEF4444), size: 30),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$criticalBins Critical Bins!',
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  color: const Color(0xFFDC2626),
                                  fontWeight: FontWeight.w900,
                                ),
                      ),
                      Text(
                        'தொட்டிகள் நிரம்பி வழிகின்றன',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: const Color(0xFFDC2626),
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                    ],
                  ),
                ),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFEF4444),
                    minimumSize: const Size(64, 48),
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                  ),
                  onPressed: () => onNavigate(1),
                  child: const Text('View'),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(21, 18, 21, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Quick Actions • விரைவு செயல்கள்',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: AppColors.ink,
                      fontWeight: FontWeight.w900,
                    ),
              ),
              const SizedBox(height: 12),
              GridView.count(
                crossAxisCount: 2,
                childAspectRatio: 1.45,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _WorkerActionTile(
                    title: 'My Tasks',
                    subtitle: 'என் வேலைகள்',
                    icon: Icons.assignment_rounded,
                    color: const Color(0xFF2563EB),
                    onTap: () => onNavigate(0),
                  ),
                  _WorkerActionTile(
                    title: 'My Route',
                    subtitle: 'என் பாதை',
                    icon: Icons.map_rounded,
                    color: AppColors.navy,
                    onTap: () => onNavigate(1),
                  ),
                  _WorkerActionTile(
                    title: 'Bin Status',
                    subtitle: 'தொட்டி நிலை',
                    icon: Icons.delete_outline_rounded,
                    color: AppColors.saffron,
                    onTap: () => onNavigate(1),
                  ),
                  _WorkerActionTile(
                    title: 'Ask Ops AI',
                    subtitle: 'AI கேளுங்கள்',
                    icon: Icons.smart_toy_rounded,
                    color: const Color(0xFF10B981),
                    onTap: () => onNavigate(5),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _WorkerActionTile extends StatelessWidget {
  const _WorkerActionTile({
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

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white, size: 30),
              const SizedBox(height: 8),
              Text(
                title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                    ),
              ),
              Text(
                subtitle,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TaskCard extends StatelessWidget {
  const _TaskCard({
    required this.task,
    required this.distanceKm,
    required this.onAccept,
    required this.onDecline,
    required this.onNavigate,
    required this.onDetails,
  });

  final OpsComplaint task;
  final double distanceKm;
  final VoidCallback onAccept;
  final VoidCallback onDecline;
  final VoidCallback onNavigate;
  final VoidCallback onDetails;

  @override
  Widget build(BuildContext context) {
    return OpsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                backgroundColor:
                    _priorityColor(task.priority).withOpacity(0.14),
                child: Icon(
                  _categoryIcon(task.category),
                  color: _priorityColor(task.priority),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${task.id} - ${task.category.label}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      task.location.label,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              StatusBadge(
                label: task.priority.label,
                color: _priorityColor(task.priority),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            task.reporterNote,
            style:
                Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.35),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              StatusBadge(
                label: task.status.label,
                color: _statusColor(task.status),
                icon: Icons.flag_rounded,
              ),
              StatusBadge(
                label: '${distanceKm.toStringAsFixed(1)} km away',
                color: AppColors.navy,
                icon: Icons.near_me_rounded,
              ),
              if (task.isSlaBreached)
                const StatusBadge(
                  label: 'SLA breached',
                  color: AppColors.danger,
                  icon: Icons.timer_off_rounded,
                ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton.icon(
                onPressed: task.status == TaskStatus.assigned ? onAccept : null,
                icon: const Icon(Icons.check_rounded),
                label: const Text('Accept'),
              ),
              OutlinedButton.icon(
                onPressed:
                    task.status == TaskStatus.assigned ? onDecline : null,
                icon: const Icon(Icons.close_rounded),
                label: const Text('Decline'),
              ),
              OutlinedButton.icon(
                onPressed: onNavigate,
                icon: const Icon(Icons.navigation_rounded),
                label: const Text('Navigate'),
              ),
              TextButton.icon(
                onPressed: onDetails,
                icon: const Icon(Icons.info_rounded),
                label: const Text('Details'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CompletedTaskTile extends StatelessWidget {
  const _CompletedTaskTile({
    required this.task,
    required this.onDetails,
  });

  final OpsComplaint task;
  final VoidCallback onDetails;

  @override
  Widget build(BuildContext context) {
    return OpsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CircleAvatar(
                backgroundColor: AppColors.emerald,
                foregroundColor: Colors.white,
                child: Icon(Icons.verified_rounded),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${task.id} - ${task.category.label}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      task.completedAt == null
                          ? 'Completed'
                          : 'Completed ${_dateTime(task.completedAt!)}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const StatusBadge(
                label: 'History',
                color: AppColors.emerald,
                icon: Icons.history_rounded,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              StatusBadge(
                label: task.beforePhotoPath == null
                    ? 'Before missing'
                    : 'Before saved',
                color: task.beforePhotoPath == null
                    ? AppColors.warning
                    : AppColors.navy,
                icon: Icons.photo_camera_rounded,
              ),
              StatusBadge(
                label: task.afterPhotoPath == null
                    ? 'After missing'
                    : 'After saved',
                color: task.afterPhotoPath == null
                    ? AppColors.danger
                    : AppColors.emerald,
                icon: Icons.photo_library_rounded,
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextButton.icon(
            onPressed: onDetails,
            icon: const Icon(Icons.compare_rounded),
            label: const Text('View proof'),
          ),
        ],
      ),
    );
  }
}

class _RouteStop extends StatelessWidget {
  const _RouteStop({
    required this.index,
    required this.task,
    required this.distance,
    required this.onNavigate,
  });

  final int index;
  final OpsComplaint task;
  final String distance;
  final VoidCallback onNavigate;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            backgroundColor: AppColors.navy,
            foregroundColor: Colors.white,
            child: Text('$index'),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.location.label,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                Text(
                  '${task.id} - ${task.category.label} - $distance',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Navigate',
            onPressed: onNavigate,
            icon: const Icon(Icons.navigation_rounded),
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

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.trailing});

  final String title;
  final String trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleLarge,
          ),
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
          Expanded(
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return OpsCard(
      child: Column(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: AppColors.navy.withOpacity(0.1),
            child: Icon(icon, color: AppColors.navy),
          ),
          const SizedBox(height: 12),
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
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

IconData _categoryIcon(ComplaintCategory category) {
  switch (category) {
    case ComplaintCategory.garbage:
      return Icons.delete_rounded;
    case ComplaintCategory.drain:
      return Icons.water_drop_rounded;
    case ComplaintCategory.constructionWaste:
      return Icons.construction_rounded;
    case ComplaintCategory.hospitalWaste:
      return Icons.medical_services_rounded;
    case ComplaintCategory.stagnantWater:
      return Icons.waves_rounded;
    case ComplaintCategory.openBurning:
      return Icons.local_fire_department_rounded;
    case ComplaintCategory.illegalDumping:
      return Icons.warning_rounded;
  }
}

String _dateTime(DateTime value) {
  final hour = value.hour.toString().padLeft(2, '0');
  final minute = value.minute.toString().padLeft(2, '0');
  return '${value.day}/${value.month} $hour:$minute';
}
