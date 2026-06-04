import 'dart:math';

enum UserRole { worker, admin }

enum TaskPriority { low, medium, high }

enum TaskStatus {
  assigned,
  accepted,
  declined,
  arrived,
  inProgress,
  escalated,
  completed
}

enum ComplaintCategory {
  garbage,
  drain,
  constructionWaste,
  hospitalWaste,
  stagnantWater,
  openBurning,
  illegalDumping,
}

enum WorkerDutyStatus { onDuty, offDuty, leave }

enum ComplaintDashboardFilter { active, completed, all }

enum WorkerShift { morning, afternoon, night }

enum AlertPriority { critical, high, medium }

enum VendorStatus { pending, approved, verified, rejected, blacklisted }

enum ResourceCondition { good, maintenanceDue, damaged, missing }

extension TaskPriorityLabel on TaskPriority {
  String get label {
    switch (this) {
      case TaskPriority.low:
        return 'Low';
      case TaskPriority.medium:
        return 'Medium';
      case TaskPriority.high:
        return 'High';
    }
  }
}

extension TaskStatusLabel on TaskStatus {
  String get label {
    switch (this) {
      case TaskStatus.assigned:
        return 'Assigned';
      case TaskStatus.accepted:
        return 'Accepted';
      case TaskStatus.declined:
        return 'Declined';
      case TaskStatus.arrived:
        return 'Arrived';
      case TaskStatus.inProgress:
        return 'In Progress';
      case TaskStatus.escalated:
        return 'Escalated';
      case TaskStatus.completed:
        return 'Completed';
    }
  }
}

extension ComplaintCategoryLabel on ComplaintCategory {
  String get label {
    switch (this) {
      case ComplaintCategory.garbage:
        return 'Garbage dump';
      case ComplaintCategory.drain:
        return 'Clogged drain';
      case ComplaintCategory.constructionWaste:
        return 'Construction waste';
      case ComplaintCategory.hospitalWaste:
        return 'Hospital waste';
      case ComplaintCategory.stagnantWater:
        return 'Stagnant water';
      case ComplaintCategory.openBurning:
        return 'Open burning';
      case ComplaintCategory.illegalDumping:
        return 'Illegal dumping';
    }
  }
}

extension WorkerDutyStatusLabel on WorkerDutyStatus {
  String get label {
    switch (this) {
      case WorkerDutyStatus.onDuty:
        return 'On Duty';
      case WorkerDutyStatus.offDuty:
        return 'Off Duty';
      case WorkerDutyStatus.leave:
        return 'Leave';
    }
  }
}

extension ComplaintDashboardFilterLabel on ComplaintDashboardFilter {
  String get label {
    switch (this) {
      case ComplaintDashboardFilter.active:
        return 'Active';
      case ComplaintDashboardFilter.completed:
        return 'Completed';
      case ComplaintDashboardFilter.all:
        return 'All';
    }
  }
}

extension WorkerShiftLabel on WorkerShift {
  String get label {
    switch (this) {
      case WorkerShift.morning:
        return 'Morning';
      case WorkerShift.afternoon:
        return 'Afternoon';
      case WorkerShift.night:
        return 'Night';
    }
  }
}

class OpsLocation {
  const OpsLocation({
    required this.latitude,
    required this.longitude,
    required this.label,
    required this.ward,
    required this.zone,
  });

  final double latitude;
  final double longitude;
  final String label;
  final String ward;
  final String zone;

  double distanceKmTo(OpsLocation other) {
    final latKm = (latitude - other.latitude) * 111;
    final lonKm = (longitude - other.longitude) *
        111 *
        cos(latitude * pi / 180).abs().clamp(0.2, 1.0);
    return sqrt((latKm * latKm) + (lonKm * lonKm));
  }
}

class OpsComplaint {
  const OpsComplaint({
    required this.id,
    required this.location,
    required this.category,
    required this.priority,
    required this.reporterNote,
    required this.createdAt,
    required this.slaDeadline,
    this.status = TaskStatus.assigned,
    this.assignedWorkerId,
    this.assignedWorkerName,
    this.beforePhotoPath,
    this.afterPhotoPath,
    this.completedAt,
    this.workerNote,
    this.adminNote,
    this.escalationReason,
    this.recurringIssue = false,
    this.citizenRating,
    this.citizenComment,
  });

  final String id;
  final OpsLocation location;
  final ComplaintCategory category;
  final TaskPriority priority;
  final String reporterNote;
  final DateTime createdAt;
  final DateTime slaDeadline;
  final TaskStatus status;
  final String? assignedWorkerId;
  final String? assignedWorkerName;
  final String? beforePhotoPath;
  final String? afterPhotoPath;
  final DateTime? completedAt;
  final String? workerNote;
  final String? adminNote;
  final String? escalationReason;
  final bool recurringIssue;
  final int? citizenRating;
  final String? citizenComment;

  bool get isSlaBreached =>
      status != TaskStatus.completed && DateTime.now().isAfter(slaDeadline);

  bool get isCompleted => status == TaskStatus.completed;

  bool get isActive => !isCompleted && status != TaskStatus.declined;

  OpsComplaint copyWith({
    TaskStatus? status,
    String? assignedWorkerId,
    String? assignedWorkerName,
    String? beforePhotoPath,
    String? afterPhotoPath,
    DateTime? completedAt,
    String? workerNote,
    String? adminNote,
    String? escalationReason,
    bool? recurringIssue,
    DateTime? slaDeadline,
    int? citizenRating,
    String? citizenComment,
  }) {
    return OpsComplaint(
      id: id,
      location: location,
      category: category,
      priority: priority,
      reporterNote: reporterNote,
      createdAt: createdAt,
      slaDeadline: slaDeadline ?? this.slaDeadline,
      status: status ?? this.status,
      assignedWorkerId: assignedWorkerId ?? this.assignedWorkerId,
      assignedWorkerName: assignedWorkerName ?? this.assignedWorkerName,
      beforePhotoPath: beforePhotoPath ?? this.beforePhotoPath,
      afterPhotoPath: afterPhotoPath ?? this.afterPhotoPath,
      completedAt: completedAt ?? this.completedAt,
      workerNote: workerNote ?? this.workerNote,
      adminNote: adminNote ?? this.adminNote,
      escalationReason: escalationReason ?? this.escalationReason,
      recurringIssue: recurringIssue ?? this.recurringIssue,
      citizenRating: citizenRating ?? this.citizenRating,
      citizenComment: citizenComment ?? this.citizenComment,
    );
  }
}

class FieldWorker {
  const FieldWorker({
    required this.id,
    required this.name,
    required this.phone,
    required this.location,
    required this.shift,
    required this.dutyStatus,
    required this.todayAssigned,
    required this.todayCompleted,
    required this.weekCompleted,
    required this.monthCompleted,
    required this.onTimeRate,
    required this.qualityRating,
    required this.perfectStreakDays,
    required this.lastMovedAt,
    this.supervisor = false,
    this.currentTaskId,
  });

  final String id;
  final String name;
  final String phone;
  final OpsLocation location;
  final WorkerShift shift;
  final WorkerDutyStatus dutyStatus;
  final int todayAssigned;
  final int todayCompleted;
  final int weekCompleted;
  final int monthCompleted;
  final double onTimeRate;
  final double qualityRating;
  final int perfectStreakDays;
  final DateTime lastMovedAt;
  final bool supervisor;
  final String? currentTaskId;

  bool get available =>
      dutyStatus == WorkerDutyStatus.onDuty && currentTaskId == null;

  FieldWorker copyWith({
    OpsLocation? location,
    WorkerDutyStatus? dutyStatus,
    int? todayAssigned,
    int? todayCompleted,
    String? currentTaskId,
    bool clearCurrentTask = false,
  }) {
    return FieldWorker(
      id: id,
      name: name,
      phone: phone,
      location: location ?? this.location,
      shift: shift,
      dutyStatus: dutyStatus ?? this.dutyStatus,
      todayAssigned: todayAssigned ?? this.todayAssigned,
      todayCompleted: todayCompleted ?? this.todayCompleted,
      weekCompleted: weekCompleted,
      monthCompleted: monthCompleted,
      onTimeRate: onTimeRate,
      qualityRating: qualityRating,
      perfectStreakDays: perfectStreakDays,
      lastMovedAt: lastMovedAt,
      supervisor: supervisor,
      currentTaskId:
          clearCurrentTask ? null : currentTaskId ?? this.currentTaskId,
    );
  }
}

class WardScore {
  const WardScore({
    required this.ward,
    required this.zone,
    required this.supervisor,
    required this.score,
    required this.openComplaints,
    required this.resolvedToday,
    required this.resolutionHours,
    required this.satisfaction,
    required this.greenPoints,
    required this.vendorKg,
  });

  final String ward;
  final String zone;
  final String supervisor;
  final int score;
  final int openComplaints;
  final int resolvedToday;
  final double resolutionHours;
  final double satisfaction;
  final int greenPoints;
  final double vendorKg;
}

class OpsVendor {
  const OpsVendor({
    required this.id,
    required this.name,
    required this.type,
    required this.ward,
    required this.status,
    required this.collections,
    required this.kgCollected,
    required this.rating,
  });

  final String id;
  final String name;
  final String type;
  final String ward;
  final VendorStatus status;
  final int collections;
  final double kgCollected;
  final double rating;

  OpsVendor copyWith({VendorStatus? status}) {
    return OpsVendor(
      id: id,
      name: name,
      type: type,
      ward: ward,
      status: status ?? this.status,
      collections: collections,
      kgCollected: kgCollected,
      rating: rating,
    );
  }
}

class OpsAlert {
  const OpsAlert({
    required this.id,
    required this.title,
    required this.detail,
    required this.priority,
    required this.createdAt,
    required this.action,
    this.resolved = false,
  });

  final String id;
  final String title;
  final String detail;
  final AlertPriority priority;
  final DateTime createdAt;
  final String action;
  final bool resolved;

  OpsAlert copyWith({bool? resolved}) {
    return OpsAlert(
      id: id,
      title: title,
      detail: detail,
      priority: priority,
      createdAt: createdAt,
      action: action,
      resolved: resolved ?? this.resolved,
    );
  }
}

class CityVehicle {
  const CityVehicle({
    required this.id,
    required this.type,
    required this.ward,
    required this.driver,
    required this.condition,
    required this.maintenanceDue,
  });

  final String id;
  final String type;
  final String ward;
  final String driver;
  final ResourceCondition condition;
  final DateTime maintenanceDue;
}

class DustbinAsset {
  const DustbinAsset({
    required this.id,
    required this.ward,
    required this.location,
    required this.condition,
    required this.overflowReportsToday,
    this.fillLevelPercent = 0,
    this.predictedOverflowHours,
  });

  final String id;
  final String ward;
  final OpsLocation location;
  final ResourceCondition condition;
  final int overflowReportsToday;
  final int fillLevelPercent;
  final int? predictedOverflowHours;

  bool get overflowAlert =>
      fillLevelPercent >= 80 || condition != ResourceCondition.good;

  String get statusLabel {
    if (fillLevelPercent >= 90 || condition == ResourceCondition.damaged) {
      return 'Critical';
    }
    if (fillLevelPercent >= 80 ||
        condition == ResourceCondition.maintenanceDue) {
      return 'Warning';
    }
    return 'Normal';
  }

  String get overflowPredictionLabel {
    final hours = predictedOverflowHours;
    if (hours != null) {
      return 'Predicted overflow in ${hours}h';
    }
    if (fillLevelPercent >= 90) {
      return 'Overflow likely now';
    }
    if (fillLevelPercent >= 80) {
      return 'Overflow risk today';
    }
    return 'No immediate overflow risk';
  }
}

class CleanlinessDrive {
  const CleanlinessDrive({
    required this.id,
    required this.title,
    required this.ward,
    required this.location,
    required this.scheduledAt,
    required this.registrations,
    required this.capacity,
  });

  final String id;
  final String title;
  final String ward;
  final String location;
  final DateTime scheduledAt;
  final int registrations;
  final int capacity;
}
