import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../agentic/agentic.dart';
import '../services/smart_city_sync_service.dart';
import 'ops_models.dart';

final opsControllerProvider =
    StateNotifierProvider<OpsController, OpsState>((ref) => OpsController());

class OpsState {
  const OpsState({
    required this.currentWorkerId,
    required this.workerDuty,
    required this.vehicleNumber,
    required this.fuelLog,
    required this.broadcastLog,
    required this.complaints,
    required this.workers,
    required this.wards,
    required this.vendors,
    required this.alerts,
    required this.vehicles,
    required this.dustbins,
    required this.drives,
  });

  final String currentWorkerId;
  final WorkerDutyStatus workerDuty;
  final String vehicleNumber;
  final String fuelLog;
  final List<String> broadcastLog;
  final List<OpsComplaint> complaints;
  final List<FieldWorker> workers;
  final List<WardScore> wards;
  final List<OpsVendor> vendors;
  final List<OpsAlert> alerts;
  final List<CityVehicle> vehicles;
  final List<DustbinAsset> dustbins;
  final List<CleanlinessDrive> drives;

  FieldWorker get currentWorker =>
      workers.firstWhere((worker) => worker.id == currentWorkerId);

  List<OpsComplaint> get workerTasks => complaints
      .where((complaint) => complaint.assignedWorkerId == currentWorkerId)
      .toList()
    ..sort((a, b) => currentWorker.location
        .distanceKmTo(a.location)
        .compareTo(currentWorker.location.distanceKmTo(b.location)));

  List<OpsComplaint> get activeWorkerTasks =>
      workerTasks.where((complaint) => complaint.isActive).toList();

  List<OpsComplaint> get completedWorkerTasks =>
      workerTasks.where((complaint) => complaint.isCompleted).toList();

  List<OpsComplaint> get openComplaints =>
      complaints.where((complaint) => complaint.isActive).toList();

  List<OpsComplaint> get activeComplaints => openComplaints;

  List<OpsComplaint> get completedComplaints =>
      complaints.where((complaint) => complaint.isCompleted).toList();

  int get pendingCount => complaints
      .where((complaint) =>
          complaint.status != TaskStatus.completed &&
          complaint.status != TaskStatus.declined)
      .length;

  int get escalatedCount => complaints
      .where((complaint) => complaint.status == TaskStatus.escalated)
      .length;

  int get activeWorkerCount => workers
      .where((worker) => worker.dutyStatus == WorkerDutyStatus.onDuty)
      .length;

  int get slaBreachedCount =>
      complaints.where((complaint) => complaint.isSlaBreached).length;

  int get greenPointsThisWeek =>
      wards.fold(0, (sum, ward) => sum + ward.greenPoints);

  double get averageRating {
    final ratings =
        complaints.map((item) => item.citizenRating).whereType<int>();
    if (ratings.isEmpty) {
      return 4.5;
    }
    return ratings.fold<int>(0, (sum, value) => sum + value) / ratings.length;
  }

  OpsState copyWith({
    String? currentWorkerId,
    WorkerDutyStatus? workerDuty,
    String? vehicleNumber,
    String? fuelLog,
    List<String>? broadcastLog,
    List<OpsComplaint>? complaints,
    List<FieldWorker>? workers,
    List<WardScore>? wards,
    List<OpsVendor>? vendors,
    List<OpsAlert>? alerts,
    List<CityVehicle>? vehicles,
    List<DustbinAsset>? dustbins,
    List<CleanlinessDrive>? drives,
  }) {
    return OpsState(
      currentWorkerId: currentWorkerId ?? this.currentWorkerId,
      workerDuty: workerDuty ?? this.workerDuty,
      vehicleNumber: vehicleNumber ?? this.vehicleNumber,
      fuelLog: fuelLog ?? this.fuelLog,
      broadcastLog: broadcastLog ?? this.broadcastLog,
      complaints: complaints ?? this.complaints,
      workers: workers ?? this.workers,
      wards: wards ?? this.wards,
      vendors: vendors ?? this.vendors,
      alerts: alerts ?? this.alerts,
      vehicles: vehicles ?? this.vehicles,
      dustbins: dustbins ?? this.dustbins,
      drives: drives ?? this.drives,
    );
  }
}

class OpsController extends StateNotifier<OpsState> {
  OpsController() : super(_seedState()) {
    _agentExecution.start();
    startSmartCitySync();
  }

  final SmartCitySyncService _syncService = SmartCitySyncService();
  final AgentExecutionSystem _agentExecution = AgentExecutionSystem.ops();
  Timer? _syncTimer;
  bool _syncing = false;
  int _syncGeneration = 0;
  String _realtimeCursor = '';

  void startSmartCitySync() {
    _syncTimer?.cancel();
    final generation = ++_syncGeneration;
    unawaited(_runRealtimeSync(generation, runAutomation: true));
    _syncTimer = Timer.periodic(const Duration(seconds: 60), (_) {
      unawaited(syncWithBackend(runAutomation: true));
    });
  }

  Future<void> syncWithBackend({bool runAutomation = false}) async {
    if (_syncing) {
      return;
    }
    _syncing = true;
    try {
      if (runAutomation) {
        try {
          await _syncService.runAutomationTick();
        } catch (_) {}
      }
      final snapshot = await _syncService.fetchSnapshot();
      final nextCursor = snapshot['realtime_cursor']?.toString();
      if (nextCursor != null && nextCursor.isNotEmpty) {
        _realtimeCursor = nextCursor;
      }
      _applyBackendSnapshot(snapshot);
    } catch (_) {
      // Keep local operations state when XAMPP/FastAPI is unavailable.
    } finally {
      _syncing = false;
    }
  }

  @override
  void dispose() {
    _syncGeneration += 1;
    _syncTimer?.cancel();
    unawaited(_agentExecution.dispose());
    super.dispose();
  }

  Future<void> _runRealtimeSync(
    int generation, {
    bool runAutomation = false,
  }) async {
    await syncWithBackend(runAutomation: runAutomation);
    while (generation == _syncGeneration) {
      try {
        final update = await _syncService.waitForRealtimeUpdate(
          cursor: _realtimeCursor,
          timeoutSeconds: 20,
        );
        final nextCursor = update['cursor']?.toString();
        if (nextCursor != null && nextCursor.isNotEmpty) {
          _realtimeCursor = nextCursor;
        }
        if (update['changed'] == true) {
          await syncWithBackend();
        }
      } catch (_) {
        await Future<void>.delayed(const Duration(seconds: 3));
      }
    }
  }

  void setDuty(WorkerDutyStatus status) {
    final worker = state.currentWorker;
    state = state.copyWith(
      workerDuty: status,
      workers: state.workers
          .map((worker) => worker.id == state.currentWorkerId
              ? worker.copyWith(dutyStatus: status)
              : worker)
          .toList(),
    );
    unawaited(_syncService
        .updateWorker(
          workerId: worker.id,
          availabilityStatus: _workerStatusToBackend(status),
          lat: worker.location.latitude,
          lng: worker.location.longitude,
          zone: worker.location.zone,
        )
        .catchError((_) => <String, dynamic>{}));
  }

  void declineTask(String id) {
    _updateTask(id, status: TaskStatus.declined);
    unawaited(_pushTaskStatus(id, 'declined'));
    state = state.copyWith(
      workers: state.workers
          .map((worker) => worker.id == state.currentWorkerId
              ? worker.copyWith(clearCurrentTask: true)
              : worker)
          .toList(),
    );
  }

  void acceptTask(String id) {
    _updateTask(id, status: TaskStatus.accepted);
    unawaited(_pushTaskStatus(id, 'accepted'));
    state = state.copyWith(
      workers: state.workers
          .map((worker) => worker.id == state.currentWorkerId
              ? worker.copyWith(currentTaskId: id)
              : worker)
          .toList(),
    );
  }

  void markArrived(String id) {
    _updateTask(id, status: TaskStatus.arrived);
    unawaited(_pushTaskStatus(id, 'arrived'));
  }

  void markInProgress(String id) {
    _updateTask(id, status: TaskStatus.inProgress);
    unawaited(_pushTaskStatus(id, 'in_progress'));
  }

  void attachBeforePhoto(String id, String path) =>
      _updateTask(id, beforePhotoPath: path);

  void attachAfterPhoto(String id, String path) =>
      _updateTask(id, afterPhotoPath: path);

  bool completeTask(String id, {String? note}) {
    final task = state.complaints.firstWhere((item) => item.id == id);
    if (task.afterPhotoPath == null || task.afterPhotoPath!.trim().isEmpty) {
      return false;
    }
    final now = DateTime.now();
    _updateTask(
      id,
      status: TaskStatus.completed,
      workerNote: note,
      completedAt: now,
    );
    unawaited(_pushTaskStatus(
      id,
      'resolved',
      note: note,
      beforeImage: task.beforePhotoPath,
      afterImage: task.afterPhotoPath,
    ));
    state = state.copyWith(
      workers: state.workers.map((worker) {
        if (worker.id != state.currentWorkerId) {
          return worker;
        }
        return worker.copyWith(
          todayCompleted: worker.todayCompleted + 1,
          clearCurrentTask: true,
        );
      }).toList(),
    );
    return true;
  }

  void escalateTask(String id, String reason) {
    final now = DateTime.now();
    _updateTask(
      id,
      status: TaskStatus.escalated,
      escalationReason: reason,
    );
    unawaited(_pushTaskStatus(id, 'escalated', note: reason));
    state = state.copyWith(
      alerts: [
        OpsAlert(
          id: 'AL-${now.millisecondsSinceEpoch}',
          title: 'Worker escalation',
          detail: '$id escalated: $reason',
          priority: AlertPriority.critical,
          createdAt: now,
          action: 'Dispatch team',
        ),
        ...state.alerts,
      ],
    );
  }

  void saveVehicleLog(String vehicleNumber, String fuelLog) {
    state = state.copyWith(vehicleNumber: vehicleNumber, fuelLog: fuelLog);
  }

  void submitDailyReport() {
    final now = DateTime.now();
    state = state.copyWith(
      alerts: [
        OpsAlert(
          id: 'AL-${now.millisecondsSinceEpoch}',
          title: 'Daily report submitted',
          detail:
              '${state.currentWorker.name} submitted ${state.currentWorker.todayCompleted}/${state.currentWorker.todayAssigned} tasks.',
          priority: AlertPriority.medium,
          createdAt: now,
          action: 'Review',
          resolved: true,
        ),
        ...state.alerts,
      ],
    );
  }

  void raiseWorkerAlert(String title, String detail) {
    final now = DateTime.now();
    state = state.copyWith(
      alerts: [
        OpsAlert(
          id: 'AL-${now.millisecondsSinceEpoch}',
          title: title,
          detail: detail,
          priority: AlertPriority.critical,
          createdAt: now,
          action: 'Respond',
        ),
        ...state.alerts,
      ],
    );
  }

  FieldWorker? dispatchNearestWorker(String complaintId) {
    final complaint =
        state.complaints.firstWhere((item) => item.id == complaintId);
    final candidates = state.workers
        .where((worker) => worker.available)
        .toList()
      ..sort((a, b) => a.location
          .distanceKmTo(complaint.location)
          .compareTo(b.location.distanceKmTo(complaint.location)));
    if (candidates.isEmpty) {
      return null;
    }
    assignComplaint(complaintId, candidates.first.id);
    return candidates.first;
  }

  void assignComplaint(String complaintId, String workerId) {
    final now = DateTime.now();
    final sourceComplaint = state.complaints.firstWhere(
      (complaint) => complaint.id == complaintId,
    );
    state = state.copyWith(
      complaints: state.complaints.map((complaint) {
        if (complaint.id != complaintId) {
          return complaint;
        }
        return complaint.copyWith(
          assignedWorkerId: workerId,
          status: TaskStatus.assigned,
          slaDeadline: now.add(const Duration(hours: 24)),
          adminNote: 'Assigned from MaduraiOps at ${_time(now)}',
        );
      }).toList(),
      workers: state.workers.map((worker) {
        if (worker.id != workerId) {
          return worker;
        }
        return worker.copyWith(
          todayAssigned: worker.todayAssigned + 1,
          currentTaskId: complaintId,
        );
      }).toList(),
    );
    unawaited(_syncService
        .assignTask(
          complaintId: complaintId,
          workerId: workerId,
          priority: 'medium',
        )
        .catchError((_) => <String, dynamic>{}));
    unawaited(
      _agentExecution.publish(
        AgentEvent(
          type: AgentEventType.opsAssignmentRequested,
          sourceApp: 'madurai_ops',
          sourceRef: complaintId,
          complaintId: complaintId,
          payload: <String, Object?>{
            'complaint_id': complaintId,
            'worker_id': workerId,
            'description': sourceComplaint.reporterNote,
            'category': sourceComplaint.category.name,
            'priority': sourceComplaint.priority.name,
            'waste_type': sourceComplaint.category.name,
            'ward': sourceComplaint.location.ward,
            'zone': sourceComplaint.location.zone,
            'lat': sourceComplaint.location.latitude,
            'lng': sourceComplaint.location.longitude,
          },
        ),
      ),
    );
  }

  void addAdminNote(String complaintId, String note) {
    _updateTask(complaintId, adminNote: note);
  }

  void toggleRecurring(String complaintId) {
    state = state.copyWith(
      complaints: state.complaints.map((complaint) {
        if (complaint.id != complaintId) {
          return complaint;
        }
        return complaint.copyWith(recurringIssue: !complaint.recurringIssue);
      }).toList(),
    );
  }

  void acknowledgeAlert(String alertId) {
    state = state.copyWith(
      alerts: state.alerts
          .map((alert) =>
              alert.id == alertId ? alert.copyWith(resolved: true) : alert)
          .toList(),
    );
  }

  void updateVendorStatus(String vendorId, VendorStatus status) {
    state = state.copyWith(
      vendors: state.vendors
          .map((vendor) =>
              vendor.id == vendorId ? vendor.copyWith(status: status) : vendor)
          .toList(),
    );
    unawaited(_syncService
        .updateVendor(
          vendorId: vendorId,
          active: status == VendorStatus.approved ||
              status == VendorStatus.verified,
        )
        .catchError((_) => <String, dynamic>{}));
  }

  void sendBroadcast(String message) {
    if (message.trim().isEmpty) {
      return;
    }
    state = state.copyWith(
      broadcastLog: [
        '${_time(DateTime.now())}  ${message.trim()}',
        ...state.broadcastLog,
      ],
    );
  }

  void _applyBackendSnapshot(Map<String, dynamic> snapshot) {
    final backendComplaints = _asList(snapshot['complaints'])
        .map(_backendComplaint)
        .whereType<OpsComplaint>()
        .toList();
    final backendWorkers = _asList(snapshot['workers'])
        .map(_backendWorker)
        .whereType<FieldWorker>()
        .toList();
    final backendBins = _asList(snapshot['smart_bins'])
        .map(_backendDustbin)
        .whereType<DustbinAsset>()
        .toList();
    final backendWards = _asList(snapshot['area_insights'])
        .map(_backendWardScore)
        .whereType<WardScore>()
        .toList();
    final backendVendors = _asList(snapshot['vendors'])
        .map(_backendVendor)
        .whereType<OpsVendor>()
        .toList();
    final backendAlerts = _asList(snapshot['notifications'])
        .map(_backendNotification)
        .whereType<OpsAlert>()
        .toList();

    final localComplaints = state.complaints
        .where((item) =>
            !backendComplaints.any((backend) => backend.id == item.id))
        .toList();
    final localWorkers = state.workers
        .where(
            (item) => !backendWorkers.any((backend) => backend.id == item.id))
        .toList();
    final localVendors = state.vendors
        .where(
            (item) => !backendVendors.any((backend) => backend.id == item.id))
        .toList();
    final localAlerts = state.alerts
        .where((item) => !backendAlerts.any((backend) => backend.id == item.id))
        .toList();

    final mergedWorkers = backendWorkers.isEmpty
        ? state.workers
        : [...localWorkers, ...backendWorkers];
    final currentWorkerIsBackend =
        backendWorkers.any((worker) => worker.id == state.currentWorkerId);
    final nextCurrentWorkerId = currentWorkerIsBackend
        ? state.currentWorkerId
        : (backendWorkers.isNotEmpty
            ? backendWorkers.first.id
            : state.currentWorkerId);

    state = state.copyWith(
      currentWorkerId: nextCurrentWorkerId,
      complaints: backendComplaints.isEmpty
          ? state.complaints
          : [...backendComplaints, ...localComplaints],
      workers: mergedWorkers,
      dustbins: backendBins.isEmpty ? state.dustbins : backendBins,
      wards: backendWards.isEmpty ? state.wards : backendWards,
      vendors: backendVendors.isEmpty
          ? state.vendors
          : [...backendVendors, ...localVendors],
      alerts: backendAlerts.isEmpty
          ? state.alerts
          : [...backendAlerts, ...localAlerts],
    );
  }

  OpsComplaint? _backendComplaint(Map<String, dynamic> map) {
    final now = DateTime.now();
    final lat = _doubleValue(map['lat'], 9.9252);
    final lng = _doubleValue(map['lng'], 78.1198);
    return OpsComplaint(
      id: (map['external_ref']?.toString().isNotEmpty == true)
          ? map['external_ref'].toString()
          : 'MM-${map['id']}',
      location: OpsLocation(
        latitude: lat,
        longitude: lng,
        label: map['location_name']?.toString() ??
            map['area']?.toString() ??
            map['ward']?.toString() ??
            'Madurai',
        ward: map['ward']?.toString() ?? 'Ward 16',
        zone: map['zone']?.toString() ?? 'Central Zone',
      ),
      category: _categoryFromBackend(map['category']),
      priority: _priorityFromBackend(map['severity'] ?? map['task_priority']),
      reporterNote: map['description']?.toString() ?? 'Waste issue reported.',
      createdAt: _dateValue(map['created_at']),
      slaDeadline: now.add(
        _priorityFromBackend(map['severity']) == TaskPriority.high
            ? const Duration(hours: 6)
            : const Duration(hours: 24),
      ),
      status: _statusFromBackend(map['status'] ?? map['task_status']),
      assignedWorkerId: map['assigned_worker_id']?.toString(),
      assignedWorkerName: map['assigned_worker_name']?.toString(),
      beforePhotoPath: map['before_image']?.toString(),
      afterPhotoPath: map['after_image']?.toString(),
      completedAt:
          map['completed_at'] == null ? null : _dateValue(map['completed_at']),
      adminNote: map['assigned_worker_name'] == null
          ? null
          : 'Assigned to ${map['assigned_worker_name']} by Ops AI.',
    );
  }

  FieldWorker? _backendWorker(Map<String, dynamic> map) {
    final id = map['id']?.toString() ?? 'worker';
    final availability =
        (map['availability_status'] ?? map['status'])?.toString() ?? '';
    final normalizedAvailability = availability.toLowerCase();
    return FieldWorker(
      id: id,
      name: map['name']?.toString() ?? 'Worker',
      phone: map['phone']?.toString() ?? '',
      location: OpsLocation(
        latitude: _doubleValue(map['current_lat'] ?? map['lat'], 9.9252),
        longitude: _doubleValue(map['current_lng'] ?? map['lng'], 78.1198),
        label: map['zone']?.toString() ?? 'Madurai',
        ward: map['ward']?.toString() ?? 'Ward 16',
        zone: map['zone']?.toString() ?? 'Madurai',
      ),
      shift: WorkerShift.morning,
      dutyStatus: normalizedAvailability.contains('off') ||
              normalizedAvailability.contains('leave')
          ? WorkerDutyStatus.offDuty
          : WorkerDutyStatus.onDuty,
      todayAssigned: _doubleValue(map['today_tasks']).round(),
      todayCompleted: _doubleValue(map['completed_today']).round(),
      weekCompleted: _doubleValue(map['week_completed']).round(),
      monthCompleted: _doubleValue(map['month_completed']).round(),
      onTimeRate: _doubleValue(map['on_time_rate'], 0.9),
      qualityRating: _doubleValue(map['quality_rating'], 4.5),
      perfectStreakDays: 0,
      lastMovedAt: _dateValue(map['updated_at']),
      currentTaskId: map['current_task_ref']?.toString(),
    );
  }

  OpsVendor? _backendVendor(Map<String, dynamic> map) {
    return OpsVendor(
      id: map['id']?.toString() ?? 'vendor',
      name: map['name']?.toString() ?? 'Vendor',
      type: map['waste_type']?.toString() ?? 'mixed',
      ward: map['zone']?.toString() ?? 'Madurai',
      status: _vendorStatusFromBackend(map['status'] ?? map['is_active']),
      collections: _doubleValue(map['collections_made']).round(),
      kgCollected: _doubleValue(map['kg_collected']),
      rating: _doubleValue(map['rating'], 4.5),
    );
  }

  OpsAlert? _backendNotification(Map<String, dynamic> map) {
    return OpsAlert(
      id: 'NT-${map['id']}',
      title: map['title']?.toString() ?? 'Notification',
      detail: map['body']?.toString() ?? '',
      priority: _alertPriorityFromText(
        '${map['title'] ?? ''} ${map['body'] ?? ''}',
      ),
      createdAt: _dateValue(map['created_at']),
      action: 'Review',
      resolved: map['is_read'] == 1 || map['is_read'] == true,
    );
  }

  DustbinAsset? _backendDustbin(Map<String, dynamic> map) {
    final fill = _doubleValue(map['fill_level']);
    final predictedOverflowHours = map['predicted_overflow_hours'] == null
        ? null
        : _doubleValue(map['predicted_overflow_hours']).round();
    return DustbinAsset(
      id: 'DB-${map['id']}',
      ward: map['ward']?.toString() ?? 'Ward 16',
      location: OpsLocation(
        latitude: _doubleValue(map['lat'], 9.9252),
        longitude: _doubleValue(map['lng'], 78.1198),
        label: map['location_name']?.toString() ?? 'Smart bin',
        ward: map['ward']?.toString() ?? 'Ward 16',
        zone: map['zone']?.toString() ?? 'Central Zone',
      ),
      condition: fill >= 90
          ? ResourceCondition.damaged
          : fill >= 80
              ? ResourceCondition.maintenanceDue
              : ResourceCondition.good,
      overflowReportsToday: fill >= 80 ? 1 : 0,
      fillLevelPercent: fill.round(),
      predictedOverflowHours: predictedOverflowHours,
    );
  }

  WardScore? _backendWardScore(Map<String, dynamic> map) {
    return WardScore(
      ward: map['ward']?.toString() ?? 'Ward 16',
      zone: map['zone']?.toString() ?? 'Central Zone',
      supervisor: 'Ops AI',
      score: _doubleValue(map['cleanliness_score'], 70).round(),
      openComplaints: _doubleValue(map['open_complaints']).round(),
      resolvedToday: _doubleValue(map['resolved_today']).round(),
      resolutionHours: 0,
      satisfaction: 4.5,
      greenPoints: _doubleValue(map['participation_points']).round(),
      vendorKg: 0,
    );
  }

  List<Map<String, dynamic>> _asList(Object? value) {
    if (value is Iterable) {
      return value
          .whereType<Map>()
          .map((item) => item.map((key, val) => MapEntry(key.toString(), val)))
          .toList();
    }
    return const [];
  }

  double _doubleValue(Object? value, [double fallback = 0]) {
    if (value is num) {
      return value.toDouble();
    }
    return double.tryParse(value?.toString() ?? '') ?? fallback;
  }

  DateTime _dateValue(Object? value) {
    return DateTime.tryParse(value?.toString() ?? '') ?? DateTime.now();
  }

  String _workerStatusToBackend(WorkerDutyStatus status) {
    return switch (status) {
      WorkerDutyStatus.onDuty => 'available',
      WorkerDutyStatus.offDuty || WorkerDutyStatus.leave => 'off_duty',
    };
  }

  VendorStatus _vendorStatusFromBackend(Object? value) {
    final normalized = (value?.toString() ?? '').toLowerCase();
    if (normalized == 'pending') {
      return VendorStatus.pending;
    }
    if (normalized == 'approved') {
      return VendorStatus.approved;
    }
    if (normalized == 'verified') {
      return VendorStatus.verified;
    }
    if (normalized == 'blacklisted') {
      return VendorStatus.blacklisted;
    }
    if (value == 1 || value == true || value?.toString() == '1') {
      return VendorStatus.verified;
    }
    return VendorStatus.rejected;
  }

  AlertPriority _alertPriorityFromText(String value) {
    final normalized = value.toLowerCase();
    if (normalized.contains('critical') ||
        normalized.contains('emergency') ||
        normalized.contains('escalated')) {
      return AlertPriority.critical;
    }
    if (normalized.contains('high') || normalized.contains('urgent')) {
      return AlertPriority.high;
    }
    return AlertPriority.medium;
  }

  ComplaintCategory _categoryFromBackend(Object? value) {
    final normalized = (value?.toString() ?? '').toLowerCase();
    if (normalized.contains('drain')) {
      return ComplaintCategory.drain;
    }
    if (normalized.contains('construction')) {
      return ComplaintCategory.constructionWaste;
    }
    if (normalized.contains('hospital')) {
      return ComplaintCategory.hospitalWaste;
    }
    if (normalized.contains('water') || normalized.contains('bin')) {
      return ComplaintCategory.stagnantWater;
    }
    if (normalized.contains('burn')) {
      return ComplaintCategory.openBurning;
    }
    if (normalized.contains('dump')) {
      return ComplaintCategory.illegalDumping;
    }
    return ComplaintCategory.garbage;
  }

  TaskPriority _priorityFromBackend(Object? value) {
    final normalized = (value?.toString() ?? '').toLowerCase();
    if (normalized == 'high' || normalized == 'critical') {
      return TaskPriority.high;
    }
    if (normalized == 'low') {
      return TaskPriority.low;
    }
    return TaskPriority.medium;
  }

  TaskStatus _statusFromBackend(Object? value) {
    final normalized = (value?.toString() ?? '').toLowerCase();
    if (normalized == 'accepted') {
      return TaskStatus.accepted;
    }
    if (normalized == 'arrived') {
      return TaskStatus.arrived;
    }
    if (normalized == 'in_progress') {
      return TaskStatus.inProgress;
    }
    if (normalized == 'declined') {
      return TaskStatus.declined;
    }
    if (normalized == 'escalated' || normalized == 'supervisor_review') {
      return TaskStatus.escalated;
    }
    if (normalized == 'resolved' ||
        normalized == 'completed_pending_review' ||
        normalized == 'verified_closed') {
      return TaskStatus.completed;
    }
    return TaskStatus.assigned;
  }

  Future<void> _pushTaskStatus(
    String id,
    String status, {
    String? note,
    String? beforeImage,
    String? afterImage,
  }) async {
    try {
      await _syncService.updateTaskStatus(
        taskId: id,
        status: status,
        note: note,
        beforeImage: beforeImage,
        afterImage: afterImage,
      );
      await _agentExecution.publish(
        AgentEvent(
          type: AgentEventType.complaintStatusChanged,
          sourceApp: 'madurai_ops',
          sourceRef: id,
          complaintId: id,
          payload: <String, Object?>{
            'complaint_id': id,
            'status': status,
            if (note != null) 'note': note,
            if (beforeImage != null) 'before_image': beforeImage,
            if (afterImage != null) 'after_image': afterImage,
          },
        ),
      );
      await syncWithBackend();
    } catch (_) {
      // Local-first fallback: periodic sync retries when PHP is available.
    }
  }

  void _updateTask(
    String id, {
    TaskStatus? status,
    String? beforePhotoPath,
    String? afterPhotoPath,
    DateTime? completedAt,
    String? workerNote,
    String? adminNote,
    String? escalationReason,
  }) {
    state = state.copyWith(
      complaints: state.complaints.map((complaint) {
        if (complaint.id != id) {
          return complaint;
        }
        return complaint.copyWith(
          status: status,
          beforePhotoPath: beforePhotoPath,
          afterPhotoPath: afterPhotoPath,
          completedAt: completedAt,
          workerNote: workerNote,
          adminNote: adminNote,
          escalationReason: escalationReason,
        );
      }).toList(),
    );
  }

  static String _time(DateTime value) =>
      '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
}

OpsState _seedState() {
  final now = DateTime.now();
  const ward16 = OpsLocation(
    latitude: 9.9252,
    longitude: 78.1198,
    label: 'Town Hall Road',
    ward: 'Ward 16',
    zone: 'Central Zone',
  );
  const ward22 = OpsLocation(
    latitude: 9.9301,
    longitude: 78.1476,
    label: 'Anna Nagar park',
    ward: 'Ward 22',
    zone: 'North Zone',
  );
  const ward31 = OpsLocation(
    latitude: 9.9505,
    longitude: 78.1612,
    label: 'Mattuthavani Market',
    ward: 'Ward 31',
    zone: 'East Zone',
  );
  const ward44 = OpsLocation(
    latitude: 9.9026,
    longitude: 78.1111,
    label: 'Thiruparankundram service road',
    ward: 'Ward 44',
    zone: 'South Zone',
  );

  final workers = [
    FieldWorker(
      id: 'WK-01',
      name: 'R. Kumar',
      phone: '+91 90031 12001',
      location: ward22,
      shift: WorkerShift.morning,
      dutyStatus: WorkerDutyStatus.onDuty,
      todayAssigned: 7,
      todayCompleted: 5,
      weekCompleted: 34,
      monthCompleted: 128,
      onTimeRate: 0.91,
      qualityRating: 4.7,
      perfectStreakDays: 7,
      lastMovedAt: now.subtract(const Duration(minutes: 18)),
      supervisor: true,
    ),
    FieldWorker(
      id: 'WK-02',
      name: 'S. Meena',
      phone: '+91 90031 12002',
      location: ward16,
      shift: WorkerShift.afternoon,
      dutyStatus: WorkerDutyStatus.onDuty,
      todayAssigned: 6,
      todayCompleted: 3,
      weekCompleted: 29,
      monthCompleted: 103,
      onTimeRate: 0.88,
      qualityRating: 4.5,
      perfectStreakDays: 4,
      lastMovedAt: now.subtract(const Duration(minutes: 11)),
    ),
    FieldWorker(
      id: 'WK-03',
      name: 'A. Rahman',
      phone: '+91 90031 12003',
      location: ward44,
      shift: WorkerShift.night,
      dutyStatus: WorkerDutyStatus.offDuty,
      todayAssigned: 4,
      todayCompleted: 4,
      weekCompleted: 26,
      monthCompleted: 96,
      onTimeRate: 0.94,
      qualityRating: 4.8,
      perfectStreakDays: 9,
      lastMovedAt: now.subtract(const Duration(hours: 1)),
    ),
    FieldWorker(
      id: 'WK-04',
      name: 'P. Selvi',
      phone: '+91 90031 12004',
      location: ward31,
      shift: WorkerShift.morning,
      dutyStatus: WorkerDutyStatus.onDuty,
      todayAssigned: 9,
      todayCompleted: 6,
      weekCompleted: 38,
      monthCompleted: 142,
      onTimeRate: 0.79,
      qualityRating: 4.1,
      perfectStreakDays: 2,
      lastMovedAt: now.subtract(const Duration(hours: 2, minutes: 18)),
      currentTaskId: 'MM-2411',
    ),
  ];

  final complaints = [
    OpsComplaint(
      id: 'MM-2412',
      location: ward16,
      category: ComplaintCategory.stagnantWater,
      priority: TaskPriority.high,
      reporterNote: 'Mosquito risk near school compound after rain.',
      createdAt: now.subtract(const Duration(hours: 2)),
      slaDeadline: now.subtract(const Duration(minutes: 15)),
      assignedWorkerId: 'WK-02',
      status: TaskStatus.assigned,
    ),
    OpsComplaint(
      id: 'MM-2411',
      location: ward31,
      category: ComplaintCategory.garbage,
      priority: TaskPriority.high,
      reporterNote: 'Same market corner overflowing again after closing.',
      createdAt: now.subtract(const Duration(hours: 4)),
      slaDeadline: now.add(const Duration(hours: 6)),
      assignedWorkerId: 'WK-04',
      status: TaskStatus.accepted,
      recurringIssue: true,
    ),
    OpsComplaint(
      id: 'MM-2408',
      location: ward22,
      category: ComplaintCategory.constructionWaste,
      priority: TaskPriority.medium,
      reporterNote: 'Debris blocking half of the service road.',
      createdAt: now.subtract(const Duration(hours: 5)),
      slaDeadline: now.add(const Duration(hours: 18)),
      assignedWorkerId: 'WK-01',
      status: TaskStatus.inProgress,
      beforePhotoPath: 'captured-before-mm2408.jpg',
    ),
    OpsComplaint(
      id: 'MM-2406',
      location: ward44,
      category: ComplaintCategory.openBurning,
      priority: TaskPriority.low,
      reporterNote: 'Smoke reported behind the depot.',
      createdAt: now.subtract(const Duration(days: 1)),
      slaDeadline: now.subtract(const Duration(hours: 4)),
      assignedWorkerId: 'WK-03',
      status: TaskStatus.completed,
      beforePhotoPath: 'before-mm2406.jpg',
      afterPhotoPath: 'after-mm2406.jpg',
      completedAt: now.subtract(const Duration(hours: 8)),
      citizenRating: 5,
      citizenComment: 'Fast and polite response.',
    ),
  ];

  return OpsState(
    currentWorkerId: 'WK-02',
    workerDuty: WorkerDutyStatus.onDuty,
    vehicleNumber: 'TN-58-C-2218',
    fuelLog: '18 L diesel issued at Central Depot',
    complaints: complaints,
    workers: workers,
    wards: const [
      WardScore(
        ward: 'Ward 16',
        zone: 'Central Zone',
        supervisor: 'S. Meena',
        score: 88,
        openComplaints: 3,
        resolvedToday: 9,
        resolutionHours: 7.2,
        satisfaction: 4.7,
        greenPoints: 1280,
        vendorKg: 420,
      ),
      WardScore(
        ward: 'Ward 22',
        zone: 'North Zone',
        supervisor: 'R. Kumar',
        score: 82,
        openComplaints: 5,
        resolvedToday: 7,
        resolutionHours: 8.8,
        satisfaction: 4.4,
        greenPoints: 910,
        vendorKg: 260,
      ),
      WardScore(
        ward: 'Ward 31',
        zone: 'East Zone',
        supervisor: 'P. Selvi',
        score: 61,
        openComplaints: 12,
        resolvedToday: 4,
        resolutionHours: 18.5,
        satisfaction: 3.8,
        greenPoints: 540,
        vendorKg: 610,
      ),
      WardScore(
        ward: 'Ward 44',
        zone: 'South Zone',
        supervisor: 'A. Rahman',
        score: 75,
        openComplaints: 6,
        resolvedToday: 6,
        resolutionHours: 10.1,
        satisfaction: 4.2,
        greenPoints: 760,
        vendorKg: 310,
      ),
    ],
    vendors: const [
      OpsVendor(
        id: 'VN-01',
        name: 'Madurai Green Compost',
        type: 'Compost maker',
        ward: 'Ward 22',
        status: VendorStatus.verified,
        collections: 34,
        kgCollected: 1820,
        rating: 4.8,
      ),
      OpsVendor(
        id: 'VN-02',
        name: 'Vaigai Biogas Collective',
        type: 'Biogas plant',
        ward: 'Ward 31',
        status: VendorStatus.pending,
        collections: 18,
        kgCollected: 960,
        rating: 4.1,
      ),
    ],
    alerts: [
      OpsAlert(
        id: 'AL-1',
        title: 'SLA breached',
        detail: 'MM-2412 has crossed the response window.',
        priority: AlertPriority.critical,
        createdAt: now.subtract(const Duration(minutes: 15)),
        action: 'Dispatch',
      ),
      OpsAlert(
        id: 'AL-2',
        title: 'Worker stationary',
        detail: 'P. Selvi has not moved for 2h 18m while on duty.',
        priority: AlertPriority.high,
        createdAt: now.subtract(const Duration(minutes: 32)),
        action: 'Call',
      ),
      OpsAlert(
        id: 'AL-3',
        title: 'Dustbin overflow repeated',
        detail: 'DB-03 has 3 reports today near KK Nagar.',
        priority: AlertPriority.medium,
        createdAt: now.subtract(const Duration(hours: 2)),
        action: 'Assign',
      ),
    ],
    vehicles: [
      CityVehicle(
        id: 'VH-18',
        type: 'Compactor truck',
        ward: 'Ward 16',
        driver: 'M. Balan',
        condition: ResourceCondition.good,
        maintenanceDue: now.add(const Duration(days: 12)),
      ),
      CityVehicle(
        id: 'VH-22',
        type: 'Mini truck',
        ward: 'Ward 31',
        driver: 'K. Prakash',
        condition: ResourceCondition.maintenanceDue,
        maintenanceDue: now.add(const Duration(days: 2)),
      ),
    ],
    dustbins: const [
      DustbinAsset(
        id: 'DB-01',
        ward: 'Ward 16',
        location: ward16,
        condition: ResourceCondition.good,
        overflowReportsToday: 1,
        fillLevelPercent: 42,
        predictedOverflowHours: 18,
      ),
      DustbinAsset(
        id: 'DB-03',
        ward: 'Ward 31',
        location: ward31,
        condition: ResourceCondition.damaged,
        overflowReportsToday: 3,
        fillLevelPercent: 91,
        predictedOverflowHours: 2,
      ),
    ],
    drives: [
      CleanlinessDrive(
        id: 'DR-01',
        title: 'Vaigai riverbank cleanup',
        ward: 'Ward 16',
        location: 'Goripalayam river stretch',
        scheduledAt: now.add(const Duration(days: 3)),
        registrations: 86,
        capacity: 120,
      ),
      CleanlinessDrive(
        id: 'DR-02',
        title: 'Market waste segregation camp',
        ward: 'Ward 31',
        location: 'Mattuthavani Market',
        scheduledAt: now.add(const Duration(days: 6)),
        registrations: 42,
        capacity: 80,
      ),
    ],
    broadcastLog: const [
      '08:00  Garbage collection tomorrow at 8AM in Ward 12',
      'Yesterday  Cleanliness drive registration opened city-wide',
    ],
  );
}
