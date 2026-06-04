enum AppRole { citizen, vendor, admin }

enum ComplaintCategory {
  garbage,
  drain,
  constructionWaste,
  deadAnimal,
  openDefecation,
  stagnantWater,
  openBurning,
  other,
}

enum ComplaintStatus { submitted, assigned, inProgress, resolved }

enum ComplaintDashboardFilter { active, completed, all }

enum ComplaintPriority { normal, high }

enum WasteListingStatus { open, requested, matched, collected }

enum WasteListingType {
  vegetables,
  kitchenWaste,
  fruitPeels,
  gardenWaste,
  leftoverFood,
  paper,
  plastic,
  metal,
  eWaste,
}

enum VendorType {
  pigFarm,
  compostMaker,
  biogasPlant,
  fertilizerMaker,
  animalFodderCollector,
  recycler,
}

enum WorkerShift { morning, afternoon, night }

enum WorkerDutyStatus { onDuty, busy, offDuty, leave }

enum OpsAlertPriority { critical, high, medium }

enum VendorApprovalStatus { pending, approved, rejected, blacklisted }

enum ResourceCondition { good, dueMaintenance, damaged, missing }

T enumFromName<T extends Enum>(List<T> values, Object? name, T fallback) {
  if (name == null) {
    return fallback;
  }
  for (final value in values) {
    if (value.name == name.toString()) {
      return value;
    }
  }
  return fallback;
}

double _asDouble(Object? value, [double fallback = 0]) {
  if (value is num) {
    return value.toDouble();
  }
  return double.tryParse(value?.toString() ?? '') ?? fallback;
}

int _asInt(Object? value, [int fallback = 0]) {
  if (value is num) {
    return value.toInt();
  }
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}

DateTime _asDate(Object? value, [DateTime? fallback]) {
  if (value is DateTime) {
    return value;
  }
  return DateTime.tryParse(value?.toString() ?? '') ??
      fallback ??
      DateTime.now();
}

List<String> _asStringList(Object? value) {
  if (value is Iterable) {
    return value.map((item) => item.toString()).toList();
  }
  return const [];
}

class MaduraiLocation {
  const MaduraiLocation({
    required this.latitude,
    required this.longitude,
    required this.label,
  });

  final double latitude;
  final double longitude;
  final String label;

  Map<String, dynamic> toMap() => {
        'latitude': latitude,
        'longitude': longitude,
        'label': label,
      };

  factory MaduraiLocation.fromMap(Map<dynamic, dynamic> map) {
    return MaduraiLocation(
      latitude: _asDouble(map['latitude'], 9.9252),
      longitude: _asDouble(map['longitude'], 78.1198),
      label: map['label']?.toString() ?? 'Madurai',
    );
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
      case ComplaintCategory.deadAnimal:
        return 'Dead animal';
      case ComplaintCategory.openDefecation:
        return 'Open defecation';
      case ComplaintCategory.stagnantWater:
        return 'Stagnant water';
      case ComplaintCategory.openBurning:
        return 'Open burning';
      case ComplaintCategory.other:
        return 'Other';
    }
  }
}

extension ComplaintStatusLabel on ComplaintStatus {
  String get label {
    switch (this) {
      case ComplaintStatus.submitted:
        return 'Submitted';
      case ComplaintStatus.assigned:
        return 'Assigned';
      case ComplaintStatus.inProgress:
        return 'In Progress';
      case ComplaintStatus.resolved:
        return 'Resolved';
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

class ComplaintTimelineEntry {
  const ComplaintTimelineEntry({
    required this.status,
    required this.createdAt,
    this.note,
  });

  final ComplaintStatus status;
  final DateTime createdAt;
  final String? note;

  Map<String, dynamic> toMap() => {
        'status': status.name,
        'createdAt': createdAt.toIso8601String(),
        'note': note,
      };

  factory ComplaintTimelineEntry.fromMap(Map<dynamic, dynamic> map) {
    return ComplaintTimelineEntry(
      status: _complaintStatusFromAny(map['status'] ?? map['new_status']),
      createdAt: _asDate(map['createdAt'] ?? map['created_at']),
      note: map['note']?.toString(),
    );
  }
}

ComplaintStatus _complaintStatusFromAny(Object? value) {
  final normalized = (value?.toString() ?? '').toLowerCase();
  if (normalized == 'assigned') {
    return ComplaintStatus.assigned;
  }
  if (normalized == 'in_progress' ||
      normalized == 'inprogress' ||
      normalized == 'accepted' ||
      normalized == 'arrived') {
    return ComplaintStatus.inProgress;
  }
  if (normalized == 'resolved' ||
      normalized == 'verified_closed' ||
      normalized.contains('completed')) {
    return ComplaintStatus.resolved;
  }
  return ComplaintStatus.submitted;
}

List<ComplaintTimelineEntry> _asTimelineList(Object? value) {
  if (value is Iterable) {
    return value
        .whereType<Map>()
        .map((item) => ComplaintTimelineEntry.fromMap(item))
        .toList();
  }
  return const [];
}

extension WasteListingTypeLabel on WasteListingType {
  String get label {
    switch (this) {
      case WasteListingType.vegetables:
        return 'Old vegetables';
      case WasteListingType.kitchenWaste:
        return 'Kitchen waste';
      case WasteListingType.fruitPeels:
        return 'Fruit peels';
      case WasteListingType.gardenWaste:
        return 'Garden waste';
      case WasteListingType.leftoverFood:
        return 'Leftover food';
      case WasteListingType.paper:
        return 'Paper';
      case WasteListingType.plastic:
        return 'Plastic';
      case WasteListingType.metal:
        return 'Metal';
      case WasteListingType.eWaste:
        return 'E-Waste';
    }
  }
}

extension VendorTypeLabel on VendorType {
  String get label {
    switch (this) {
      case VendorType.pigFarm:
        return 'Pig farm owner';
      case VendorType.compostMaker:
        return 'Compost maker';
      case VendorType.biogasPlant:
        return 'Biogas plant operator';
      case VendorType.fertilizerMaker:
        return 'Organic fertilizer maker';
      case VendorType.animalFodderCollector:
        return 'Animal fodder collector';
      case VendorType.recycler:
        return 'Recycler';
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

extension WorkerDutyStatusLabel on WorkerDutyStatus {
  String get label {
    switch (this) {
      case WorkerDutyStatus.onDuty:
        return 'On duty';
      case WorkerDutyStatus.busy:
        return 'Busy';
      case WorkerDutyStatus.offDuty:
        return 'Off duty';
      case WorkerDutyStatus.leave:
        return 'Leave';
    }
  }
}

extension VendorApprovalStatusLabel on VendorApprovalStatus {
  String get label {
    switch (this) {
      case VendorApprovalStatus.pending:
        return 'Pending';
      case VendorApprovalStatus.approved:
        return 'Approved';
      case VendorApprovalStatus.rejected:
        return 'Rejected';
      case VendorApprovalStatus.blacklisted:
        return 'Blacklisted';
    }
  }
}

extension ResourceConditionLabel on ResourceCondition {
  String get label {
    switch (this) {
      case ResourceCondition.good:
        return 'Good';
      case ResourceCondition.dueMaintenance:
        return 'Maintenance due';
      case ResourceCondition.damaged:
        return 'Damaged';
      case ResourceCondition.missing:
        return 'Missing';
    }
  }
}

class WasteComplaint {
  const WasteComplaint({
    required this.id,
    required this.category,
    required this.status,
    required this.description,
    required this.location,
    required this.ward,
    required this.createdAt,
    this.priority = ComplaintPriority.normal,
    this.photoPath,
    this.beforeImage,
    this.afterImage,
    this.assignedWorkerId,
    this.assignedWorkerName,
    this.completedAt,
    this.adminNote,
    this.recurringIssue = false,
    this.slaDeadline,
    this.citizenRating,
    this.citizenFeedback,
    this.statusTimeline = const [],
  });

  final String id;
  final ComplaintCategory category;
  final ComplaintStatus status;
  final String description;
  final MaduraiLocation location;
  final String ward;
  final DateTime createdAt;
  final ComplaintPriority priority;
  final String? photoPath;
  final String? beforeImage;
  final String? afterImage;
  final String? assignedWorkerId;
  final String? assignedWorkerName;
  final DateTime? completedAt;
  final String? adminNote;
  final bool recurringIssue;
  final DateTime? slaDeadline;
  final int? citizenRating;
  final String? citizenFeedback;
  final List<ComplaintTimelineEntry> statusTimeline;

  String? get originalImage => beforeImage ?? photoPath;

  bool get isCompleted => status == ComplaintStatus.resolved;

  bool get isActive => !isCompleted;

  bool get isSlaBreached {
    final deadline = slaDeadline;
    return deadline != null &&
        status != ComplaintStatus.resolved &&
        DateTime.now().isAfter(deadline);
  }

  List<ComplaintStatus> get statusTrail {
    if (statusTimeline.isNotEmpty) {
      final statuses = statusTimeline.map((entry) => entry.status).toSet();
      return ComplaintStatus.values
          .where((status) =>
              statuses.contains(status) ||
              ComplaintStatus.values.indexOf(status) <=
                  ComplaintStatus.values.indexOf(this.status))
          .toList();
    }
    final currentIndex = ComplaintStatus.values.indexOf(status);
    return ComplaintStatus.values.take(currentIndex + 1).toList();
  }

  WasteComplaint copyWith({
    ComplaintStatus? status,
    ComplaintPriority? priority,
    String? description,
    String? photoPath,
    String? beforeImage,
    String? afterImage,
    String? assignedWorkerId,
    String? assignedWorkerName,
    DateTime? completedAt,
    String? adminNote,
    bool? recurringIssue,
    DateTime? slaDeadline,
    int? citizenRating,
    String? citizenFeedback,
    List<ComplaintTimelineEntry>? statusTimeline,
  }) {
    return WasteComplaint(
      id: id,
      category: category,
      status: status ?? this.status,
      description: description ?? this.description,
      location: location,
      ward: ward,
      createdAt: createdAt,
      priority: priority ?? this.priority,
      photoPath: photoPath ?? this.photoPath,
      beforeImage: beforeImage ?? this.beforeImage,
      afterImage: afterImage ?? this.afterImage,
      assignedWorkerId: assignedWorkerId ?? this.assignedWorkerId,
      assignedWorkerName: assignedWorkerName ?? this.assignedWorkerName,
      completedAt: completedAt ?? this.completedAt,
      adminNote: adminNote ?? this.adminNote,
      recurringIssue: recurringIssue ?? this.recurringIssue,
      slaDeadline: slaDeadline ?? this.slaDeadline,
      citizenRating: citizenRating ?? this.citizenRating,
      citizenFeedback: citizenFeedback ?? this.citizenFeedback,
      statusTimeline: statusTimeline ?? this.statusTimeline,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'category': category.name,
        'status': status.name,
        'description': description,
        'location': location.toMap(),
        'ward': ward,
        'createdAt': createdAt.toIso8601String(),
        'priority': priority.name,
        'photoPath': photoPath,
        'beforeImage': beforeImage ?? photoPath,
        'before_image': beforeImage ?? photoPath,
        'afterImage': afterImage,
        'after_image': afterImage,
        'assignedWorkerId': assignedWorkerId,
        'assignedWorkerName': assignedWorkerName,
        'completedAt': completedAt?.toIso8601String(),
        'adminNote': adminNote,
        'recurringIssue': recurringIssue,
        'slaDeadline': slaDeadline?.toIso8601String(),
        'citizenRating': citizenRating,
        'citizenFeedback': citizenFeedback,
        'statusTimeline': statusTimeline.map((entry) => entry.toMap()).toList(),
      };

  factory WasteComplaint.fromMap(Map<dynamic, dynamic> map) {
    return WasteComplaint(
      id: map['id']?.toString() ?? 'MM-0000',
      category: enumFromName(
        ComplaintCategory.values,
        map['category'],
        ComplaintCategory.garbage,
      ),
      status: enumFromName(
        ComplaintStatus.values,
        map['status'],
        ComplaintStatus.submitted,
      ),
      description: map['description']?.toString() ?? '',
      location: MaduraiLocation.fromMap(
        Map<dynamic, dynamic>.from(map['location'] as Map? ?? const {}),
      ),
      ward: map['ward']?.toString() ?? 'Ward 12',
      createdAt: _asDate(map['createdAt']),
      priority: enumFromName(
        ComplaintPriority.values,
        map['priority'],
        ComplaintPriority.normal,
      ),
      photoPath: map['photoPath']?.toString(),
      beforeImage:
          (map['beforeImage'] ?? map['before_image'] ?? map['photoPath'])
              ?.toString(),
      afterImage: (map['afterImage'] ?? map['after_image'])?.toString(),
      assignedWorkerId: map['assignedWorkerId']?.toString(),
      assignedWorkerName:
          (map['assignedWorkerName'] ?? map['assigned_worker_name'])
              ?.toString(),
      completedAt: map['completedAt'] == null && map['completed_at'] == null
          ? null
          : _asDate(map['completedAt'] ?? map['completed_at']),
      adminNote: map['adminNote']?.toString(),
      recurringIssue: map['recurringIssue'] == true,
      slaDeadline:
          map['slaDeadline'] == null ? null : _asDate(map['slaDeadline']),
      citizenRating:
          map['citizenRating'] == null ? null : _asInt(map['citizenRating']),
      citizenFeedback: map['citizenFeedback']?.toString(),
      statusTimeline:
          _asTimelineList(map['statusTimeline'] ?? map['status_timeline']),
    );
  }
}

class OpsWorker {
  const OpsWorker({
    required this.id,
    required this.name,
    required this.phone,
    required this.ward,
    required this.zone,
    required this.shift,
    required this.status,
    required this.location,
    required this.todayTasks,
    required this.completedToday,
    required this.completionRate,
    required this.lastMovedAt,
    this.supervisor = false,
  });

  final String id;
  final String name;
  final String phone;
  final String ward;
  final String zone;
  final WorkerShift shift;
  final WorkerDutyStatus status;
  final MaduraiLocation location;
  final int todayTasks;
  final int completedToday;
  final double completionRate;
  final DateTime lastMovedAt;
  final bool supervisor;

  bool get available => status == WorkerDutyStatus.onDuty;

  double distanceKmTo(MaduraiLocation target) {
    final latDelta = (location.latitude - target.latitude).abs();
    final lonDelta = (location.longitude - target.longitude).abs();
    return (latDelta + lonDelta) * 111;
  }

  OpsWorker copyWith({
    String? ward,
    String? zone,
    WorkerShift? shift,
    WorkerDutyStatus? status,
    int? todayTasks,
    int? completedToday,
    double? completionRate,
    bool? supervisor,
  }) {
    return OpsWorker(
      id: id,
      name: name,
      phone: phone,
      ward: ward ?? this.ward,
      zone: zone ?? this.zone,
      shift: shift ?? this.shift,
      status: status ?? this.status,
      location: location,
      todayTasks: todayTasks ?? this.todayTasks,
      completedToday: completedToday ?? this.completedToday,
      completionRate: completionRate ?? this.completionRate,
      lastMovedAt: lastMovedAt,
      supervisor: supervisor ?? this.supervisor,
    );
  }
}

class WardOpsSummary {
  const WardOpsSummary({
    required this.ward,
    required this.zone,
    required this.supervisor,
    required this.cleanlinessScore,
    required this.openComplaints,
    required this.resolvedToday,
    required this.averageResolutionHours,
    required this.satisfaction,
    required this.greenPoints,
    required this.vendorKg,
  });

  final String ward;
  final String zone;
  final String supervisor;
  final int cleanlinessScore;
  final int openComplaints;
  final int resolvedToday;
  final double averageResolutionHours;
  final double satisfaction;
  final int greenPoints;
  final double vendorKg;
}

class OpsVendor {
  const OpsVendor({
    required this.id,
    required this.businessName,
    required this.vendorType,
    required this.ward,
    required this.status,
    required this.collectionsMade,
    required this.kgCollected,
    required this.rating,
  });

  final String id;
  final String businessName;
  final VendorType vendorType;
  final String ward;
  final VendorApprovalStatus status;
  final int collectionsMade;
  final double kgCollected;
  final double rating;

  OpsVendor copyWith({VendorApprovalStatus? status}) {
    return OpsVendor(
      id: id,
      businessName: businessName,
      vendorType: vendorType,
      ward: ward,
      status: status ?? this.status,
      collectionsMade: collectionsMade,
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
    required this.actionLabel,
    this.resolved = false,
  });

  final String id;
  final String title;
  final String detail;
  final OpsAlertPriority priority;
  final DateTime createdAt;
  final String actionLabel;
  final bool resolved;

  OpsAlert copyWith({bool? resolved}) {
    return OpsAlert(
      id: id,
      title: title,
      detail: detail,
      priority: priority,
      createdAt: createdAt,
      actionLabel: actionLabel,
      resolved: resolved ?? this.resolved,
    );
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
    required this.assignedWorkers,
  });

  final String id;
  final String title;
  final String ward;
  final String location;
  final DateTime scheduledAt;
  final int registrations;
  final int capacity;
  final List<String> assignedWorkers;
}

class CityVehicle {
  const CityVehicle({
    required this.id,
    required this.type,
    required this.ward,
    required this.driverName,
    required this.condition,
    required this.location,
    required this.maintenanceDue,
  });

  final String id;
  final String type;
  final String ward;
  final String driverName;
  final ResourceCondition condition;
  final MaduraiLocation location;
  final DateTime maintenanceDue;
}

class DustbinAsset {
  const DustbinAsset({
    required this.id,
    required this.ward,
    required this.location,
    required this.condition,
    required this.overflowReportsToday,
  });

  final String id;
  final String ward;
  final MaduraiLocation location;
  final ResourceCondition condition;
  final int overflowReportsToday;
}

class CitizenFeedback {
  const CitizenFeedback({
    required this.complaintId,
    required this.workerId,
    required this.ward,
    required this.rating,
    required this.comment,
    required this.createdAt,
    this.flagged = false,
  });

  final String complaintId;
  final String workerId;
  final String ward;
  final int rating;
  final String comment;
  final DateTime createdAt;
  final bool flagged;
}

class CityVendorLocation {
  const CityVendorLocation({
    required this.id,
    required this.name,
    required this.wasteType,
    required this.zone,
    required this.location,
    required this.phone,
    required this.rating,
  });

  final String id;
  final String name;
  final String wasteType;
  final String zone;
  final MaduraiLocation location;
  final String phone;
  final double rating;
}

class RecyclingCenter {
  const RecyclingCenter({
    required this.id,
    required this.name,
    required this.acceptedWasteTypes,
    required this.location,
    required this.ward,
    required this.zone,
    required this.phone,
    required this.operatingHours,
  });

  final String id;
  final String name;
  final String acceptedWasteTypes;
  final MaduraiLocation location;
  final String ward;
  final String zone;
  final String phone;
  final String operatingHours;
}

class WasteListing {
  const WasteListing({
    required this.id,
    required this.type,
    required this.status,
    required this.title,
    required this.quantityKg,
    required this.isFree,
    required this.price,
    required this.pickupWindow,
    required this.area,
    required this.location,
    required this.citizenName,
    required this.createdAt,
    this.photoPath,
    this.requestedBy = const [],
  });

  final String id;
  final WasteListingType type;
  final WasteListingStatus status;
  final String title;
  final double quantityKg;
  final bool isFree;
  final double price;
  final String pickupWindow;
  final String area;
  final MaduraiLocation location;
  final String citizenName;
  final DateTime createdAt;
  final String? photoPath;
  final List<String> requestedBy;

  WasteListing copyWith({
    WasteListingStatus? status,
    List<String>? requestedBy,
    String? photoPath,
  }) {
    return WasteListing(
      id: id,
      type: type,
      status: status ?? this.status,
      title: title,
      quantityKg: quantityKg,
      isFree: isFree,
      price: price,
      pickupWindow: pickupWindow,
      area: area,
      location: location,
      citizenName: citizenName,
      createdAt: createdAt,
      photoPath: photoPath ?? this.photoPath,
      requestedBy: requestedBy ?? this.requestedBy,
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'type': type.name,
        'status': status.name,
        'title': title,
        'quantityKg': quantityKg,
        'isFree': isFree,
        'price': price,
        'pickupWindow': pickupWindow,
        'area': area,
        'location': location.toMap(),
        'citizenName': citizenName,
        'createdAt': createdAt.toIso8601String(),
        'photoPath': photoPath,
        'requestedBy': requestedBy,
      };

  factory WasteListing.fromMap(Map<dynamic, dynamic> map) {
    return WasteListing(
      id: map['id']?.toString() ?? 'WL-0000',
      type: enumFromName(
        WasteListingType.values,
        map['type'],
        WasteListingType.kitchenWaste,
      ),
      status: enumFromName(
        WasteListingStatus.values,
        map['status'],
        WasteListingStatus.open,
      ),
      title: map['title']?.toString() ?? 'Organic waste',
      quantityKg: _asDouble(map['quantityKg']),
      isFree: map['isFree'] == true,
      price: _asDouble(map['price']),
      pickupWindow: map['pickupWindow']?.toString() ?? 'Today',
      area: map['area']?.toString() ?? 'Madurai',
      location: MaduraiLocation.fromMap(
        Map<dynamic, dynamic>.from(map['location'] as Map? ?? const {}),
      ),
      citizenName: map['citizenName']?.toString() ?? 'Citizen',
      createdAt: _asDate(map['createdAt']),
      photoPath: map['photoPath']?.toString(),
      requestedBy: _asStringList(map['requestedBy']),
    );
  }
}

class GreenPointEntry {
  const GreenPointEntry({
    required this.reason,
    required this.points,
    required this.createdAt,
  });

  final String reason;
  final int points;
  final DateTime createdAt;

  Map<String, dynamic> toMap() => {
        'reason': reason,
        'points': points,
        'createdAt': createdAt.toIso8601String(),
      };

  factory GreenPointEntry.fromMap(Map<dynamic, dynamic> map) {
    return GreenPointEntry(
      reason: map['reason']?.toString() ?? 'Green action',
      points: _asInt(map['points']),
      createdAt: _asDate(map['createdAt']),
    );
  }
}

class CommunityPost {
  const CommunityPost({
    required this.title,
    required this.author,
    required this.locality,
    required this.likes,
    required this.comments,
    required this.createdAt,
  });

  final String title;
  final String author;
  final String locality;
  final int likes;
  final int comments;
  final DateTime createdAt;
}

class Dustbin {
  const Dustbin({
    required this.id,
    required this.location,
    required this.fillLevel,
  });

  final String id;
  final MaduraiLocation location;
  final double fillLevel;

  String get statusLabel {
    if (fillLevel >= 0.8) {
      return 'Full';
    }
    if (fillLevel >= 0.55) {
      return 'Filling';
    }
    return 'Available';
  }
}

class VendorProfile {
  const VendorProfile({
    required this.businessName,
    required this.vendorType,
    required this.location,
    required this.contactNumber,
    required this.acceptedWasteTypes,
    required this.operatingHours,
    required this.radiusKm,
    required this.vehicleType,
    required this.trustScore,
    required this.verified,
  });

  final String businessName;
  final VendorType vendorType;
  final MaduraiLocation location;
  final String contactNumber;
  final List<WasteListingType> acceptedWasteTypes;
  final String operatingHours;
  final double radiusKm;
  final String vehicleType;
  final double trustScore;
  final bool verified;

  VendorProfile copyWith({
    String? businessName,
    VendorType? vendorType,
    String? contactNumber,
    List<WasteListingType>? acceptedWasteTypes,
    String? operatingHours,
    double? radiusKm,
    String? vehicleType,
  }) {
    return VendorProfile(
      businessName: businessName ?? this.businessName,
      vendorType: vendorType ?? this.vendorType,
      location: location,
      contactNumber: contactNumber ?? this.contactNumber,
      acceptedWasteTypes: acceptedWasteTypes ?? this.acceptedWasteTypes,
      operatingHours: operatingHours ?? this.operatingHours,
      radiusKm: radiusKm ?? this.radiusKm,
      vehicleType: vehicleType ?? this.vehicleType,
      trustScore: trustScore,
      verified: verified,
    );
  }

  Map<String, dynamic> toMap() => {
        'businessName': businessName,
        'vendorType': vendorType.name,
        'location': location.toMap(),
        'contactNumber': contactNumber,
        'acceptedWasteTypes':
            acceptedWasteTypes.map((type) => type.name).toList(),
        'operatingHours': operatingHours,
        'radiusKm': radiusKm,
        'vehicleType': vehicleType,
        'trustScore': trustScore,
        'verified': verified,
      };

  factory VendorProfile.fromMap(Map<dynamic, dynamic> map) {
    return VendorProfile(
      businessName: map['businessName']?.toString() ?? 'Madurai Green Compost',
      vendorType: enumFromName(
        VendorType.values,
        map['vendorType'],
        VendorType.compostMaker,
      ),
      location: MaduraiLocation.fromMap(
        Map<dynamic, dynamic>.from(map['location'] as Map? ?? const {}),
      ),
      contactNumber: map['contactNumber']?.toString() ?? '+91 98765 43210',
      acceptedWasteTypes: _asStringList(map['acceptedWasteTypes'])
          .map((name) => enumFromName(
              WasteListingType.values, name, WasteListingType.kitchenWaste))
          .toList(),
      operatingHours: map['operatingHours']?.toString() ?? '6 AM - 6 PM',
      radiusKm: _asDouble(map['radiusKm'], 8),
      vehicleType: map['vehicleType']?.toString() ?? 'Mini truck',
      trustScore: _asDouble(map['trustScore'], 4.8),
      verified: map['verified'] != false,
    );
  }
}

class CollectionStop {
  const CollectionStop({
    required this.listingId,
    required this.wasteType,
    required this.area,
    required this.quantityKg,
    required this.pickupWindow,
    required this.location,
    required this.collected,
  });

  final String listingId;
  final WasteListingType wasteType;
  final String area;
  final double quantityKg;
  final String pickupWindow;
  final MaduraiLocation location;
  final bool collected;

  CollectionStop copyWith({bool? collected}) {
    return CollectionStop(
      listingId: listingId,
      wasteType: wasteType,
      area: area,
      quantityKg: quantityKg,
      pickupWindow: pickupWindow,
      location: location,
      collected: collected ?? this.collected,
    );
  }

  Map<String, dynamic> toMap() => {
        'listingId': listingId,
        'wasteType': wasteType.name,
        'area': area,
        'quantityKg': quantityKg,
        'pickupWindow': pickupWindow,
        'location': location.toMap(),
        'collected': collected,
      };

  factory CollectionStop.fromMap(Map<dynamic, dynamic> map) {
    return CollectionStop(
      listingId: map['listingId']?.toString() ?? 'WL-0000',
      wasteType: enumFromName(
        WasteListingType.values,
        map['wasteType'],
        WasteListingType.kitchenWaste,
      ),
      area: map['area']?.toString() ?? 'Madurai',
      quantityKg: _asDouble(map['quantityKg']),
      pickupWindow: map['pickupWindow']?.toString() ?? 'Today',
      location: MaduraiLocation.fromMap(
        Map<dynamic, dynamic>.from(map['location'] as Map? ?? const {}),
      ),
      collected: map['collected'] == true,
    );
  }
}

class Tender {
  const Tender({
    required this.id,
    required this.title,
    required this.description,
    required this.quantityKg,
    required this.location,
    required this.schedule,
    required this.bids,
    required this.closesOn,
  });

  final String id;
  final String title;
  final String description;
  final double quantityKg;
  final String location;
  final String schedule;
  final int bids;
  final DateTime closesOn;
}

class Reward {
  const Reward({
    required this.title,
    required this.partner,
    required this.pointsRequired,
  });

  final String title;
  final String partner;
  final int pointsRequired;
}

class SegregationTopic {
  const SegregationTopic({
    required this.titleEn,
    required this.titleTa,
    required this.subtitleEn,
    required this.subtitleTa,
    required this.binColorHex,
  });

  final String titleEn;
  final String titleTa;
  final String subtitleEn;
  final String subtitleTa;
  final String binColorHex;
}
