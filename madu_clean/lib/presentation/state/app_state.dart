import 'dart:async';

import 'package:flutter/material.dart';

import '../../agentic/agentic.dart';
import '../../data/services/smart_city_sync_service.dart';
import '../../domain/entities/namma_models.dart';
import '../../domain/repositories/namma_madurai_repository.dart';

class AppState extends ChangeNotifier {
  AppState(this._repository);

  final NammaMaduraiRepository _repository;
  final SmartCitySyncService _syncService = SmartCitySyncService();
  final AgentExecutionSystem _agentExecution = AgentExecutionSystem.clean();
  Timer? _syncTimer;
  bool _syncing = false;
  int _syncGeneration = 0;
  String _realtimeCursor = '';

  bool _loaded = false;
  AppRole? _selectedRole;
  String _selectedDemoProfileName = 'Akash';
  int _citizenIndex = 0;
  int _vendorIndex = 0;
  int _adminIndex = 0;
  Locale _locale = const Locale('en');
  ThemeMode _themeMode = ThemeMode.system;
  bool _highContrast = false;

  List<WasteComplaint> _complaints = [];
  List<WasteListing> _listings = [];
  List<GreenPointEntry> _points = [];
  List<CommunityPost> _communityPosts = [];
  List<Dustbin> _dustbins = [];
  List<CollectionStop> _collectionStops = [];
  List<Tender> _tenders = [];
  List<Reward> _rewards = [];
  List<SegregationTopic> _segregationTopics = [];
  List<OpsWorker> _workers = [];
  List<WardOpsSummary> _wards = [];
  List<OpsVendor> _opsVendors = [];
  List<OpsAlert> _opsAlerts = [];
  List<CleanlinessDrive> _cleanlinessDrives = [];
  List<CityVehicle> _vehicles = [];
  List<DustbinAsset> _dustbinAssets = [];
  List<CitizenFeedback> _citizenFeedback = [];
  List<CityVendorLocation> _vendorLocations = [];
  List<RecyclingCenter> _recyclingCenters = [];
  List<String> _broadcastLog = [];
  VendorProfile? _vendorProfile;

  bool get loaded => _loaded;

  AppRole? get selectedRole => _selectedRole;

  String get selectedDemoProfileName => _selectedDemoProfileName;

  int get citizenIndex => _citizenIndex;

  int get vendorIndex => _vendorIndex;

  int get adminIndex => _adminIndex;

  Locale get locale => _locale;

  ThemeMode get themeMode => _themeMode;

  bool get highContrast => _highContrast;

  List<WasteComplaint> get complaints => List.unmodifiable(_complaints);

  List<WasteListing> get listings => List.unmodifiable(_listings);

  List<GreenPointEntry> get points => List.unmodifiable(_points);

  List<CommunityPost> get communityPosts => List.unmodifiable(_communityPosts);

  List<Dustbin> get dustbins => List.unmodifiable(_dustbins);

  List<CollectionStop> get collectionStops =>
      List.unmodifiable(_collectionStops);

  List<Tender> get tenders => List.unmodifiable(_tenders);

  List<Reward> get rewards => List.unmodifiable(_rewards);

  List<SegregationTopic> get segregationTopics =>
      List.unmodifiable(_segregationTopics);

  List<OpsWorker> get workers => List.unmodifiable(_workers);

  List<WardOpsSummary> get wards => List.unmodifiable(_wards);

  List<OpsVendor> get opsVendors => List.unmodifiable(_opsVendors);

  List<OpsAlert> get opsAlerts => List.unmodifiable(_opsAlerts);

  List<CleanlinessDrive> get cleanlinessDrives =>
      List.unmodifiable(_cleanlinessDrives);

  List<CityVehicle> get vehicles => List.unmodifiable(_vehicles);

  List<DustbinAsset> get dustbinAssets => List.unmodifiable(_dustbinAssets);

  List<CitizenFeedback> get citizenFeedback =>
      List.unmodifiable(_citizenFeedback);

  List<CityVendorLocation> get vendorLocations =>
      List.unmodifiable(_vendorLocations);

  List<RecyclingCenter> get recyclingCenters =>
      List.unmodifiable(_recyclingCenters);

  List<String> get broadcastLog => List.unmodifiable(_broadcastLog);

  VendorProfile get vendorProfile => _vendorProfile!;

  int get greenPointsBalance =>
      _points.fold(0, (sum, entry) => sum + entry.points);

  double get totalCollectedKg => _collectionStops
      .where((stop) => stop.collected)
      .fold<double>(0, (sum, stop) => sum + stop.quantityKg);

  double get co2SavedKg => totalCollectedKg * 0.42;

  int get unresolvedComplaints => _complaints
      .where((complaint) => complaint.status != ComplaintStatus.resolved)
      .length;

  int get breachedSlaCount =>
      _complaints.where((complaint) => complaint.isSlaBreached).length;

  double get averageCitizenRating {
    final ratings = _complaints
        .map((complaint) => complaint.citizenRating)
        .whereType<int>()
        .toList();
    if (ratings.isEmpty) {
      return 4.4;
    }
    return ratings.fold<int>(0, (sum, rating) => sum + rating) / ratings.length;
  }

  WardOpsSummary? get topCleanlinessWard {
    if (_wards.isEmpty) {
      return null;
    }
    final ranked = [..._wards]
      ..sort((a, b) => b.cleanlinessScore.compareTo(a.cleanlinessScore));
    return ranked.first;
  }

  String get ecoBadge {
    final points = greenPointsBalance;
    if (points >= 500) {
      return 'Platinum Eco Warrior';
    }
    if (points >= 300) {
      return 'Gold Eco Warrior';
    }
    if (points >= 150) {
      return 'Silver Eco Warrior';
    }
    return 'Bronze Eco Warrior';
  }

  Future<void> load() async {
    _agentExecution.start();
    final settings = await _repository.loadSettings();
    final localeCode = settings['locale']?.toString();
    if (localeCode == 'ta' || localeCode == 'en') {
      _locale = Locale(localeCode!);
    }

    _themeMode = switch (settings['themeMode']?.toString()) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    _highContrast = settings['highContrast'] == true;

    final seed = await _repository.loadSeedData();
    final snapshot = await _repository.loadOfflineSnapshot();

    _complaints = snapshot?.complaints.isNotEmpty == true
        ? snapshot!.complaints
        : seed.complaints;
    _listings = snapshot?.listings.isNotEmpty == true
        ? snapshot!.listings
        : seed.listings;
    _points =
        snapshot?.points.isNotEmpty == true ? snapshot!.points : seed.points;
    _vendorProfile = snapshot?.vendorProfile ?? seed.vendorProfile;
    _collectionStops = snapshot?.collectionStops.isNotEmpty == true
        ? snapshot!.collectionStops
        : seed.collectionStops;

    _communityPosts = seed.communityPosts;
    _dustbins = seed.dustbins;
    _tenders = seed.tenders;
    _rewards = seed.rewards;
    _segregationTopics = seed.segregationTopics;
    _hydrateOpsSeedComplaints();
    _loadOpsSeedData();
    _loadMapSeedData();
    _loaded = true;
    notifyListeners();
  }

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
        } catch (_) {
          // The app remains usable offline; sync retries on the next tick.
        }
      }
      final snapshot = await _syncService.fetchSnapshot();
      final nextCursor = snapshot['realtime_cursor']?.toString();
      if (nextCursor != null && nextCursor.isNotEmpty) {
        _realtimeCursor = nextCursor;
      }
      _applyBackendSnapshot(snapshot);
    } catch (_) {
      // Local-first app: keep cached state when XAMPP/FastAPI is unavailable.
    } finally {
      _syncing = false;
    }
  }

  void stopSmartCitySync() {
    _syncGeneration += 1;
    _syncTimer?.cancel();
    _syncTimer = null;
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

  @override
  void dispose() {
    stopSmartCitySync();
    unawaited(_agentExecution.dispose());
    super.dispose();
  }

  void selectRole(AppRole role) {
    _selectedRole = role;
    notifyListeners();
  }

  void selectDemoProfile(String name) {
    _selectedDemoProfileName = name;
    notifyListeners();
  }

  void clearRole() {
    _selectedRole = null;
    _citizenIndex = 0;
    _vendorIndex = 0;
    _adminIndex = 0;
    notifyListeners();
  }

  void setCitizenIndex(int index) {
    _citizenIndex = index;
    notifyListeners();
  }

  void setVendorIndex(int index) {
    _vendorIndex = index;
    notifyListeners();
  }

  void setAdminIndex(int index) {
    _adminIndex = index;
    notifyListeners();
  }

  Future<void> setLocale(Locale locale) async {
    _locale = locale;
    notifyListeners();
    await _repository.saveSetting('locale', locale.languageCode);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    await _repository.saveSetting('themeMode', mode.name);
  }

  Future<void> setHighContrast(bool enabled) async {
    _highContrast = enabled;
    notifyListeners();
    await _repository.saveSetting('highContrast', enabled);
  }

  WasteComplaint submitComplaint({
    required ComplaintCategory category,
    required String description,
    String? photoPath,
    ComplaintPriority priority = ComplaintPriority.normal,
  }) {
    final now = DateTime.now();
    final complaint = WasteComplaint(
      id: 'MM-${now.millisecondsSinceEpoch.toString().substring(7)}',
      category: category,
      status: ComplaintStatus.submitted,
      description: description.trim().isEmpty
          ? 'Waste issue reported by citizen.'
          : description.trim(),
      location: const MaduraiLocation(
        latitude: 9.9252,
        longitude: 78.1198,
        label: 'Current GPS location, Madurai',
      ),
      ward: 'Ward 16',
      createdAt: now,
      priority: priority,
      photoPath: photoPath,
      beforeImage: photoPath,
    );
    _complaints = [complaint, ..._complaints];
    _addPoints(
      priority == ComplaintPriority.high
          ? 'Emergency waste alert submitted'
          : 'Reported complaint ${complaint.id}',
      priority == ComplaintPriority.high ? 20 : 10,
    );
    _persist();
    notifyListeners();
    unawaited(_pushComplaintToBackend(complaint));
    unawaited(
      _agentExecution.publish(
        AgentEvent(
          type: AgentEventType.complaintCreated,
          sourceApp: 'madu_clean',
          sourceRef: complaint.id,
          complaintId: complaint.id,
          payload: <String, Object?>{
            'complaint_id': complaint.id,
            'user_id': _selectedDemoProfileName,
            'description': complaint.description,
            'category': complaint.category.name,
            'priority': complaint.priority.name,
            'lat': complaint.location.latitude,
            'lng': complaint.location.longitude,
            'ward': complaint.ward,
          },
        ),
      ),
    );
    return complaint;
  }

  WasteListing addOrganicWasteListing({
    required WasteListingType type,
    required double quantityKg,
    required bool isFree,
    required double price,
    required String pickupWindow,
    String? photoPath,
  }) {
    final now = DateTime.now();
    final listing = WasteListing(
      id: 'WL-${now.millisecondsSinceEpoch.toString().substring(8)}',
      type: type,
      status: WasteListingStatus.open,
      title: type.label,
      quantityKg: quantityKg,
      isFree: isFree,
      price: isFree ? 0 : price,
      pickupWindow:
          pickupWindow.trim().isEmpty ? 'Today evening' : pickupWindow.trim(),
      area: 'Near South Masi Street',
      location: const MaduraiLocation(
        latitude: 9.9179,
        longitude: 78.1197,
        label: 'South Masi Street',
      ),
      citizenName: 'Citizen listing',
      createdAt: now,
      photoPath: photoPath,
    );
    _listings = [listing, ..._listings];
    _addPoints('Listed organic waste for vendors', 20);
    _persist();
    notifyListeners();
    unawaited(_pushListingToBackend(listing));
    unawaited(
      _agentExecution.publish(
        AgentEvent(
          type: AgentEventType.wasteListed,
          sourceApp: 'madu_clean',
          sourceRef: listing.id,
          payload: <String, Object?>{
            'listing_ref': listing.id,
            'user_id': _selectedDemoProfileName,
            'title': listing.title,
            'description':
                '${listing.title}, ${listing.quantityKg} kg, ${listing.pickupWindow}',
            'waste_type': listing.type.name,
            'quantity_kg': listing.quantityKg,
            'area': listing.area,
            'lat': listing.location.latitude,
            'lng': listing.location.longitude,
          },
        ),
      ),
    );
    return listing;
  }

  void sendCollectionRequest(WasteListing listing) {
    final vendorName = vendorProfile.businessName;
    _listings = _listings.map((item) {
      if (item.id != listing.id) {
        return item;
      }
      final requestedBy = {...item.requestedBy, vendorName}.toList();
      return item.copyWith(
        status: WasteListingStatus.requested,
        requestedBy: requestedBy,
      );
    }).toList();

    if (!_collectionStops.any((stop) => stop.listingId == listing.id)) {
      _collectionStops = [
        CollectionStop(
          listingId: listing.id,
          wasteType: listing.type,
          area: listing.area,
          quantityKg: listing.quantityKg,
          pickupWindow: listing.pickupWindow,
          location: listing.location,
          collected: false,
        ),
        ..._collectionStops,
      ];
    }
    _persist();
    notifyListeners();
    unawaited(_syncService
        .updateWasteListingStatus(
          listingId: listing.id,
          status: 'requested',
        )
        .catchError((_) => <String, dynamic>{}));
  }

  void acceptVendorRequest(String listingId) {
    _listings = _listings.map((item) {
      if (item.id == listingId) {
        return item.copyWith(status: WasteListingStatus.matched);
      }
      return item;
    }).toList();
    _persist();
    notifyListeners();
    unawaited(_syncService
        .updateWasteListingStatus(
          listingId: listingId,
          status: 'matched',
        )
        .catchError((_) => <String, dynamic>{}));
  }

  void markCollected(String listingId) {
    _collectionStops = _collectionStops.map((stop) {
      if (stop.listingId == listingId) {
        return stop.copyWith(collected: true);
      }
      return stop;
    }).toList();
    _listings = _listings.map((item) {
      if (item.id == listingId) {
        return item.copyWith(status: WasteListingStatus.collected);
      }
      return item;
    }).toList();
    _persist();
    notifyListeners();
    unawaited(_syncService
        .updateWasteListingStatus(
          listingId: listingId,
          status: 'collected',
        )
        .catchError((_) => <String, dynamic>{}));
  }

  void markWasteReady() {
    _addPoints('Confirmed waste is ready for collection', 15);
    _persist();
    notifyListeners();
  }

  void completeQuiz() {
    _addPoints('Completed waste quiz', 5);
    _persist();
    notifyListeners();
  }

  void reportDustbinOverflow(Dustbin dustbin) {
    submitComplaint(
      category: ComplaintCategory.garbage,
      description:
          'Public dustbin ${dustbin.id} is overflowing at ${dustbin.location.label}.',
    );
  }

  void triggerEmergencyAlert() {
    final complaint = submitComplaint(
      category: ComplaintCategory.other,
      description: 'Critical waste issue escalated with high priority.',
      priority: ComplaintPriority.high,
    );
    _opsAlerts = [
      OpsAlert(
        id: 'AL-${DateTime.now().millisecondsSinceEpoch}',
        title: 'Emergency complaint filed',
        detail: '${complaint.id} requires immediate admin dispatch.',
        priority: OpsAlertPriority.critical,
        createdAt: DateTime.now(),
        actionLabel: 'Dispatch',
      ),
      ..._opsAlerts,
    ];
    notifyListeners();
  }

  void updateVendorProfile(VendorProfile profile) {
    _vendorProfile = profile;
    _persist();
    notifyListeners();
  }

  OpsWorker? workerById(String? id) {
    if (id == null) {
      return null;
    }
    for (final worker in _workers) {
      if (worker.id == id) {
        return worker;
      }
    }
    return null;
  }

  OpsWorker? dispatchNearestWorker(WasteComplaint complaint) {
    final sameWard = _workers
        .where((worker) =>
            worker.available &&
            (worker.ward == complaint.ward ||
                worker.zone == _zoneForWard(complaint.ward)))
        .toList();
    final candidates = sameWard.isEmpty
        ? _workers.where((worker) => worker.available)
        : sameWard;
    final ranked = candidates.toList()
      ..sort((a, b) => a
          .distanceKmTo(complaint.location)
          .compareTo(b.distanceKmTo(complaint.location)));
    if (ranked.isEmpty) {
      return null;
    }
    assignComplaintToWorker(complaint.id, ranked.first.id);
    return ranked.first;
  }

  void assignComplaintToWorker(String complaintId, String workerId) {
    final worker = workerById(workerId);
    if (worker == null) {
      return;
    }
    final now = DateTime.now();
    _complaints = _complaints.map((complaint) {
      if (complaint.id != complaintId) {
        return complaint;
      }
      return complaint.copyWith(
        status: complaint.status == ComplaintStatus.submitted
            ? ComplaintStatus.assigned
            : complaint.status,
        assignedWorkerId: workerId,
        slaDeadline:
            complaint.slaDeadline ?? now.add(const Duration(hours: 24)),
        adminNote:
            'Assigned to ${worker.name} from MaduraiOps at ${_shortTime(now)}.',
      );
    }).toList();
    _workers = _workers.map((item) {
      if (item.id != workerId) {
        return item;
      }
      return item.copyWith(
        status: WorkerDutyStatus.busy,
        todayTasks: item.todayTasks + 1,
      );
    }).toList();
    _opsAlerts = [
      OpsAlert(
        id: 'AL-${now.millisecondsSinceEpoch}',
        title: 'Dispatch sent to ${worker.name}',
        detail: '$complaintId is now assigned with a 24 hour SLA.',
        priority: OpsAlertPriority.medium,
        createdAt: now,
        actionLabel: 'Track',
        resolved: true,
      ),
      ..._opsAlerts,
    ];
    _persist();
    notifyListeners();
  }

  void bulkAssignComplaints(Iterable<String> complaintIds, String workerId) {
    for (final complaintId in complaintIds) {
      assignComplaintToWorker(complaintId, workerId);
    }
  }

  void addAdminNote(String complaintId, String note) {
    final cleaned = note.trim();
    if (cleaned.isEmpty) {
      return;
    }
    _complaints = _complaints.map((complaint) {
      if (complaint.id != complaintId) {
        return complaint;
      }
      final previous = complaint.adminNote;
      return complaint.copyWith(
        adminNote: previous == null || previous.isEmpty
            ? cleaned
            : '$previous\n$cleaned',
      );
    }).toList();
    _persist();
    notifyListeners();
  }

  void toggleRecurringIssue(String complaintId) {
    _complaints = _complaints.map((complaint) {
      if (complaint.id != complaintId) {
        return complaint;
      }
      return complaint.copyWith(recurringIssue: !complaint.recurringIssue);
    }).toList();
    _persist();
    notifyListeners();
  }

  void setComplaintSla(String complaintId, Duration duration) {
    final deadline = DateTime.now().add(duration);
    _complaints = _complaints.map((complaint) {
      if (complaint.id != complaintId) {
        return complaint;
      }
      return complaint.copyWith(slaDeadline: deadline);
    }).toList();
    _persist();
    notifyListeners();
  }

  void acknowledgeAlert(String alertId) {
    _opsAlerts = _opsAlerts.map((alert) {
      if (alert.id != alertId) {
        return alert;
      }
      return alert.copyWith(resolved: true);
    }).toList();
    notifyListeners();
  }

  void markWorkerAttendance(String workerId, WorkerDutyStatus status) {
    _workers = _workers.map((worker) {
      if (worker.id != workerId) {
        return worker;
      }
      return worker.copyWith(status: status);
    }).toList();
    notifyListeners();
    unawaited(_syncService
        .updateWorker(
          workerId: workerId,
          availabilityStatus: _workerStatusToBackend(status),
        )
        .catchError((_) => <String, dynamic>{}));
  }

  void updateVendorApproval(String vendorId, VendorApprovalStatus status) {
    _opsVendors = _opsVendors.map((vendor) {
      if (vendor.id != vendorId) {
        return vendor;
      }
      return vendor.copyWith(status: status);
    }).toList();
    notifyListeners();
    unawaited(_syncService
        .updateVendor(
          vendorId: vendorId,
          active: status == VendorApprovalStatus.approved,
        )
        .catchError((_) => <String, dynamic>{}));
  }

  void postBroadcast(String message) {
    final cleaned = message.trim();
    if (cleaned.isEmpty) {
      return;
    }
    _broadcastLog = [
      '${_shortTime(DateTime.now())}  $cleaned',
      ..._broadcastLog,
    ];
    notifyListeners();
  }

  void publishTopWardToFeed() {
    final ward = topCleanlinessWard;
    if (ward == null) {
      return;
    }
    _communityPosts = [
      CommunityPost(
        title:
            '${ward.ward} leads this week with cleanliness score ${ward.cleanlinessScore}',
        author: 'Madurai Corporation',
        locality: ward.zone,
        likes: 0,
        comments: 0,
        createdAt: DateTime.now(),
      ),
      ..._communityPosts,
    ];
    notifyListeners();
  }

  void _addPoints(String reason, int points) {
    _points = [
      GreenPointEntry(
        reason: reason,
        points: points,
        createdAt: DateTime.now(),
      ),
      ..._points,
    ];
  }

  Future<void> _pushComplaintToBackend(WasteComplaint complaint) async {
    try {
      await _syncService.createComplaint(<String, Object?>{
        'id': complaint.id,
        'citizen_id': _selectedDemoProfileName,
        'category': complaint.category.name,
        'description': complaint.description,
        'lat': complaint.location.latitude,
        'lng': complaint.location.longitude,
        'status': 'pending',
        'severity':
            complaint.priority == ComplaintPriority.high ? 'high' : 'medium',
        'waste_type': 'mixed',
        'ward': complaint.ward,
        'zone': _zoneForWard(complaint.ward),
        'before_image': complaint.originalImage,
      });
      await syncWithBackend(runAutomation: true);
    } catch (_) {
      // Offline-first behavior: retry through periodic sync when backend returns.
    }
  }

  Future<void> _pushListingToBackend(WasteListing listing) async {
    try {
      await _syncService.createWasteListing(<String, Object?>{
        'id': listing.id,
        'citizen_id': _selectedDemoProfileName,
        'waste_type': listing.type.name,
        'title': listing.title,
        'quantity_kg': listing.quantityKg,
        'is_free': listing.isFree,
        'price': listing.price,
        'pickup_window': listing.pickupWindow,
        'area': listing.area,
        'lat': listing.location.latitude,
        'lng': listing.location.longitude,
      });
      await syncWithBackend(runAutomation: true);
    } catch (_) {
      // Keep local listing until the next successful backend sync.
    }
  }

  void _applyBackendSnapshot(Map<String, dynamic> snapshot) {
    final complaints = _asList(snapshot['complaints'])
        .map(_backendComplaint)
        .whereType<WasteComplaint>()
        .toList();
    if (complaints.isNotEmpty) {
      final localOnly = _complaints
          .where((item) => !complaints.any((backend) => backend.id == item.id))
          .toList();
      _complaints = [...complaints, ...localOnly];
    }

    final listings = _asList(snapshot['waste_listings'])
        .map(_backendListing)
        .whereType<WasteListing>()
        .toList();
    if (listings.isNotEmpty) {
      final localOnly = _listings
          .where((item) => !listings.any((backend) => backend.id == item.id))
          .toList();
      _listings = [...listings, ...localOnly];
      _mergeBackendCollectionStops(listings);
    }

    final smartBins = _asList(snapshot['smart_bins'])
        .map(_backendDustbin)
        .whereType<Dustbin>()
        .toList();
    if (smartBins.isNotEmpty) {
      _dustbins = smartBins;
    }

    final workers = _asList(snapshot['workers'])
        .map(_backendOpsWorker)
        .whereType<OpsWorker>()
        .toList();
    if (workers.isNotEmpty) {
      final localOnly = _workers
          .where((item) => !workers.any((backend) => backend.id == item.id))
          .toList();
      _workers = [...workers, ...localOnly];
    }

    final vendors = _asList(snapshot['vendors'])
        .map(_backendVendorLocation)
        .whereType<CityVendorLocation>()
        .toList();
    if (vendors.isNotEmpty) {
      _vendorLocations = vendors;
    }

    final opsVendors = _asList(snapshot['vendors'])
        .map(_backendOpsVendor)
        .whereType<OpsVendor>()
        .toList();
    if (opsVendors.isNotEmpty) {
      final localOnly = _opsVendors
          .where((item) => !opsVendors.any((backend) => backend.id == item.id))
          .toList();
      _opsVendors = [...opsVendors, ...localOnly];
    }

    final notifications = _asList(snapshot['notifications'])
        .map(_backendNotification)
        .whereType<OpsAlert>()
        .toList();
    if (notifications.isNotEmpty) {
      final localOnly = _opsAlerts
          .where(
              (item) => !notifications.any((backend) => backend.id == item.id))
          .toList();
      _opsAlerts = [...notifications, ...localOnly];
    }

    final centers = _asList(snapshot['recycling_centers'])
        .map(_backendRecyclingCenter)
        .whereType<RecyclingCenter>()
        .toList();
    if (centers.isNotEmpty) {
      _recyclingCenters = centers;
    }

    final areaInsights = _asList(snapshot['area_insights'])
        .map(_backendWardInsight)
        .whereType<WardOpsSummary>()
        .toList();
    if (areaInsights.isNotEmpty) {
      _wards = areaInsights;
    }

    _persist();
    notifyListeners();
  }

  void _mergeBackendCollectionStops(List<WasteListing> listings) {
    final eligible = listings.where((listing) =>
        listing.status == WasteListingStatus.requested ||
        listing.status == WasteListingStatus.matched);
    final existingIds = _collectionStops.map((stop) => stop.listingId).toSet();
    final newStops = <CollectionStop>[];
    for (final listing in eligible) {
      if (existingIds.contains(listing.id)) {
        continue;
      }
      newStops.add(CollectionStop(
        listingId: listing.id,
        wasteType: listing.type,
        area: listing.area,
        quantityKg: listing.quantityKg,
        pickupWindow: listing.pickupWindow,
        location: listing.location,
        collected: false,
      ));
    }
    if (newStops.isNotEmpty) {
      _collectionStops = [...newStops, ..._collectionStops];
    }
  }

  WasteComplaint? _backendComplaint(Map<String, dynamic> map) {
    final lat = _doubleValue(map['lat'], 9.9252);
    final lng = _doubleValue(map['lng'], 78.1198);
    return WasteComplaint(
      id: (map['external_ref']?.toString().isNotEmpty == true)
          ? map['external_ref'].toString()
          : 'MM-${map['id']}',
      category: _complaintCategoryFromBackend(map['category']),
      status: _complaintStatusFromBackend(map['status']),
      description: map['description']?.toString() ?? 'Waste issue reported.',
      location: MaduraiLocation(
        latitude: lat,
        longitude: lng,
        label: map['location_name']?.toString() ??
            map['area']?.toString() ??
            'Madurai',
      ),
      ward: map['ward']?.toString() ?? 'Ward 16',
      createdAt: _dateValue(map['created_at']),
      priority: _priorityFromBackend(map['severity'] ?? map['task_priority']),
      photoPath: map['before_image']?.toString(),
      beforeImage: map['before_image']?.toString(),
      afterImage: map['after_image']?.toString(),
      assignedWorkerId: map['assigned_worker_id']?.toString(),
      assignedWorkerName: map['assigned_worker_name']?.toString(),
      completedAt:
          map['completed_at'] == null ? null : _dateValue(map['completed_at']),
      adminNote: map['assigned_worker_name'] == null
          ? null
          : 'Assigned to ${map['assigned_worker_name']} by Ops AI.',
      statusTimeline: _timelineFromBackend(
          map['status_timeline'], _dateValue(map['created_at'])),
    );
  }

  List<ComplaintTimelineEntry> _timelineFromBackend(
    Object? value,
    DateTime createdAt,
  ) {
    final entries = <ComplaintTimelineEntry>[
      ComplaintTimelineEntry(
        status: ComplaintStatus.submitted,
        createdAt: createdAt,
        note: 'Complaint submitted by citizen.',
      ),
    ];
    if (value is Iterable) {
      for (final item in value) {
        if (item is! Map) {
          continue;
        }
        final entry = ComplaintTimelineEntry.fromMap(item);
        if (!entries.any((existing) =>
            existing.status == entry.status &&
            existing.createdAt.toIso8601String() ==
                entry.createdAt.toIso8601String())) {
          entries.add(entry);
        }
      }
    }
    entries.sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return entries;
  }

  WasteListing? _backendListing(Map<String, dynamic> map) {
    return WasteListing(
      id: (map['external_ref']?.toString().isNotEmpty == true)
          ? map['external_ref'].toString()
          : 'WL-${map['id']}',
      type: _listingTypeFromBackend(map['waste_type']),
      status: _listingStatusFromBackend(map['status']),
      title: map['title']?.toString() ?? 'Waste donation',
      quantityKg: _doubleValue(map['quantity_kg']),
      isFree: map['is_free'] == 1 || map['is_free'] == true,
      price: _doubleValue(map['price']),
      pickupWindow: map['pickup_window']?.toString() ?? 'Today',
      area: map['area']?.toString() ?? 'Madurai',
      location: MaduraiLocation(
        latitude: _doubleValue(map['lat'], 9.9252),
        longitude: _doubleValue(map['lng'], 78.1198),
        label: map['area']?.toString() ?? 'Madurai',
      ),
      citizenName: map['citizen_name']?.toString() ?? 'Citizen',
      createdAt: _dateValue(map['created_at']),
      requestedBy: [
        if (map['matched_vendor_name'] != null)
          map['matched_vendor_name'].toString(),
      ],
    );
  }

  Dustbin? _backendDustbin(Map<String, dynamic> map) {
    return Dustbin(
      id: 'DB-${map['id']}',
      location: MaduraiLocation(
        latitude: _doubleValue(map['lat'], 9.9252),
        longitude: _doubleValue(map['lng'], 78.1198),
        label: map['location_name']?.toString() ?? 'Smart bin',
      ),
      fillLevel: (_doubleValue(map['fill_level']) / 100).clamp(0.0, 1.0),
    );
  }

  OpsWorker? _backendOpsWorker(Map<String, dynamic> map) {
    final lat = _doubleValue(map['current_lat'] ?? map['lat'], 9.9252);
    final lng = _doubleValue(map['current_lng'] ?? map['lng'], 78.1198);
    final status =
        _workerStatusFromBackend(map['availability_status'] ?? map['status']);
    return OpsWorker(
      id: map['id']?.toString() ?? 'worker',
      name: map['name']?.toString() ?? 'Worker',
      phone: map['phone']?.toString() ?? '',
      ward: map['ward']?.toString() ?? 'Ward 16',
      zone: map['zone']?.toString() ?? 'Madurai',
      shift: WorkerShift.morning,
      status: status,
      location: MaduraiLocation(
        latitude: lat,
        longitude: lng,
        label: map['zone']?.toString() ?? 'Worker location',
      ),
      todayTasks: _doubleValue(map['today_tasks']).round(),
      completedToday: _doubleValue(map['completed_today']).round(),
      completionRate: _doubleValue(map['on_time_rate']),
      lastMovedAt: _dateValue(map['updated_at']),
    );
  }

  CityVendorLocation? _backendVendorLocation(Map<String, dynamic> map) {
    final lat = _doubleValue(map['lat'], 9.9252);
    final lng = _doubleValue(map['lng'], 78.1198);
    final id = map['id']?.toString() ?? 'vendor';
    return CityVendorLocation(
      id: id.startsWith('VN-') ? id : 'VN-$id',
      name: map['name']?.toString() ?? 'Vendor',
      wasteType: map['waste_type']?.toString() ?? 'mixed',
      zone: map['zone']?.toString() ?? 'Madurai',
      location: MaduraiLocation(
        latitude: lat,
        longitude: lng,
        label: map['name']?.toString() ?? 'Vendor location',
      ),
      phone: map['phone']?.toString() ?? '',
      rating: _doubleValue(map['rating'], 4.5),
    );
  }

  OpsVendor? _backendOpsVendor(Map<String, dynamic> map) {
    return OpsVendor(
      id: map['id']?.toString() ?? 'vendor',
      businessName: map['name']?.toString() ?? 'Vendor',
      vendorType: _vendorTypeFromBackend(map['waste_type']),
      ward: map['zone']?.toString() ?? 'Madurai',
      status: _vendorStatusFromBackend(map['status'] ?? map['is_active']),
      collectionsMade: _doubleValue(map['collections_made']).round(),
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
      actionLabel: 'Review',
      resolved: map['is_read'] == 1 || map['is_read'] == true,
    );
  }

  RecyclingCenter? _backendRecyclingCenter(Map<String, dynamic> map) {
    return RecyclingCenter(
      id: 'RC-${map['id']}',
      name: map['name']?.toString() ?? 'Recycling center',
      acceptedWasteTypes:
          map['accepted_waste_types']?.toString() ?? 'plastic,paper,metal',
      location: MaduraiLocation(
        latitude: _doubleValue(map['lat'], 9.9252),
        longitude: _doubleValue(map['lng'], 78.1198),
        label: map['name']?.toString() ?? 'Recycling center',
      ),
      ward: map['ward']?.toString() ?? 'Ward 16',
      zone: map['zone']?.toString() ?? 'Central Zone',
      phone: map['phone']?.toString() ?? '',
      operatingHours: map['operating_hours']?.toString() ?? '8 AM - 6 PM',
    );
  }

  WardOpsSummary? _backendWardInsight(Map<String, dynamic> map) {
    return WardOpsSummary(
      ward: map['ward']?.toString() ?? 'Ward 16',
      zone: map['zone']?.toString() ?? 'Central Zone',
      supervisor: 'Ops AI',
      cleanlinessScore: _doubleValue(map['cleanliness_score'], 70).round(),
      openComplaints: _doubleValue(map['open_complaints']).round(),
      resolvedToday: _doubleValue(map['resolved_today']).round(),
      averageResolutionHours: 0,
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
      WorkerDutyStatus.busy => 'busy',
      WorkerDutyStatus.offDuty || WorkerDutyStatus.leave => 'off_duty',
    };
  }

  WorkerDutyStatus _workerStatusFromBackend(Object? value) {
    final normalized = (value?.toString() ?? '').toLowerCase();
    if (normalized.contains('busy')) {
      return WorkerDutyStatus.busy;
    }
    if (normalized.contains('off') ||
        normalized.contains('offline') ||
        normalized.contains('leave')) {
      return WorkerDutyStatus.offDuty;
    }
    return WorkerDutyStatus.onDuty;
  }

  VendorType _vendorTypeFromBackend(Object? value) {
    final normalized = (value?.toString() ?? '').toLowerCase();
    if (normalized.contains('organic') || normalized.contains('compost')) {
      return VendorType.compostMaker;
    }
    if (normalized.contains('bio')) {
      return VendorType.biogasPlant;
    }
    if (normalized.contains('fodder')) {
      return VendorType.animalFodderCollector;
    }
    if (normalized.contains('pig')) {
      return VendorType.pigFarm;
    }
    if (normalized.contains('fertilizer')) {
      return VendorType.fertilizerMaker;
    }
    return VendorType.recycler;
  }

  VendorApprovalStatus _vendorStatusFromBackend(Object? value) {
    final normalized = (value?.toString() ?? '').toLowerCase();
    if (normalized == 'pending') {
      return VendorApprovalStatus.pending;
    }
    if (normalized == 'verified' || normalized == 'approved') {
      return VendorApprovalStatus.approved;
    }
    if (value == 1 || value == true || value?.toString() == '1') {
      return VendorApprovalStatus.approved;
    }
    return VendorApprovalStatus.rejected;
  }

  OpsAlertPriority _alertPriorityFromText(String value) {
    final normalized = value.toLowerCase();
    if (normalized.contains('critical') ||
        normalized.contains('emergency') ||
        normalized.contains('escalated')) {
      return OpsAlertPriority.critical;
    }
    if (normalized.contains('high') || normalized.contains('urgent')) {
      return OpsAlertPriority.high;
    }
    return OpsAlertPriority.medium;
  }

  ComplaintCategory _complaintCategoryFromBackend(Object? value) {
    final normalized = (value?.toString() ?? '').toLowerCase();
    if (normalized.contains('drain')) {
      return ComplaintCategory.drain;
    }
    if (normalized.contains('construction')) {
      return ComplaintCategory.constructionWaste;
    }
    if (normalized.contains('animal')) {
      return ComplaintCategory.deadAnimal;
    }
    if (normalized.contains('defecation')) {
      return ComplaintCategory.openDefecation;
    }
    if (normalized.contains('water')) {
      return ComplaintCategory.stagnantWater;
    }
    if (normalized.contains('burn')) {
      return ComplaintCategory.openBurning;
    }
    if (normalized.contains('other')) {
      return ComplaintCategory.other;
    }
    return ComplaintCategory.garbage;
  }

  ComplaintStatus _complaintStatusFromBackend(Object? value) {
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

  ComplaintPriority _priorityFromBackend(Object? value) {
    final normalized = (value?.toString() ?? '').toLowerCase();
    return normalized == 'high' || normalized == 'critical'
        ? ComplaintPriority.high
        : ComplaintPriority.normal;
  }

  WasteListingType _listingTypeFromBackend(Object? value) {
    final normalized = (value?.toString() ?? '').toLowerCase();
    if (normalized.contains('vegetable')) {
      return WasteListingType.vegetables;
    }
    if (normalized.contains('fruit')) {
      return WasteListingType.fruitPeels;
    }
    if (normalized.contains('garden')) {
      return WasteListingType.gardenWaste;
    }
    if (normalized.contains('food')) {
      return WasteListingType.leftoverFood;
    }
    if (normalized.contains('paper')) {
      return WasteListingType.paper;
    }
    if (normalized.contains('plastic')) {
      return WasteListingType.plastic;
    }
    if (normalized.contains('metal')) {
      return WasteListingType.metal;
    }
    if (normalized.contains('elect')) {
      return WasteListingType.eWaste;
    }
    return WasteListingType.kitchenWaste;
  }

  WasteListingStatus _listingStatusFromBackend(Object? value) {
    return enumFromName(
      WasteListingStatus.values,
      value?.toString().replaceAll('-', '_'),
      WasteListingStatus.open,
    );
  }

  void _hydrateOpsSeedComplaints() {
    final now = DateTime.now();
    final extras = [
      WasteComplaint(
        id: 'MM-2412',
        category: ComplaintCategory.stagnantWater,
        status: ComplaintStatus.submitted,
        description: 'Mosquito risk near school compound after rain.',
        location: const MaduraiLocation(
          latitude: 9.9442,
          longitude: 78.1278,
          label: 'Sellur school road',
        ),
        ward: 'Ward 12',
        createdAt: now.subtract(const Duration(hours: 2)),
        priority: ComplaintPriority.high,
        slaDeadline: now.subtract(const Duration(minutes: 20)),
        beforeImage: 'before-mm2412.jpg',
      ),
      WasteComplaint(
        id: 'MM-2411',
        category: ComplaintCategory.constructionWaste,
        status: ComplaintStatus.assigned,
        description: 'Debris dumped next to corporation park wall.',
        location: const MaduraiLocation(
          latitude: 9.9189,
          longitude: 78.1452,
          label: 'Anna Nagar park',
        ),
        ward: 'Ward 22',
        createdAt: now.subtract(const Duration(hours: 5)),
        assignedWorkerId: 'WK-01',
        assignedWorkerName: 'R. Kumar',
        slaDeadline: now.add(const Duration(hours: 18)),
        beforeImage: 'before-mm2411.jpg',
      ),
      WasteComplaint(
        id: 'MM-2409',
        category: ComplaintCategory.garbage,
        status: ComplaintStatus.inProgress,
        description: 'Same corner reported repeatedly after market hours.',
        location: const MaduraiLocation(
          latitude: 9.9505,
          longitude: 78.1612,
          label: 'Mattuthavani Market',
        ),
        ward: 'Ward 31',
        createdAt: now.subtract(const Duration(hours: 7)),
        assignedWorkerId: 'WK-04',
        assignedWorkerName: 'P. Selvi',
        recurringIssue: true,
        slaDeadline: now.add(const Duration(hours: 6)),
        beforeImage: 'before-mm2409.jpg',
      ),
      WasteComplaint(
        id: 'MM-2406',
        category: ComplaintCategory.openBurning,
        status: ComplaintStatus.resolved,
        description: 'Open burning stopped after field inspection.',
        location: const MaduraiLocation(
          latitude: 9.9026,
          longitude: 78.1111,
          label: 'Thiruparankundram service road',
        ),
        ward: 'Ward 44',
        createdAt: now.subtract(const Duration(days: 1)),
        assignedWorkerId: 'WK-03',
        assignedWorkerName: 'A. Rahman',
        beforeImage: 'before-mm2406.jpg',
        afterImage: 'after-mm2406.jpg',
        completedAt: now.subtract(const Duration(hours: 8)),
        citizenRating: 5,
        citizenFeedback: 'Resolved quickly and worker explained next steps.',
      ),
    ];
    final existingIds = _complaints.map((complaint) => complaint.id).toSet();
    _complaints = [
      ..._complaints,
      for (final complaint in extras)
        if (!existingIds.contains(complaint.id)) complaint,
    ];
  }

  void _loadOpsSeedData() {
    final now = DateTime.now();
    _workers = [
      OpsWorker(
        id: 'WK-01',
        name: 'R. Kumar',
        phone: '+91 90031 12001',
        ward: 'Ward 22',
        zone: 'North Zone',
        shift: WorkerShift.morning,
        status: WorkerDutyStatus.onDuty,
        location: const MaduraiLocation(
          latitude: 9.9301,
          longitude: 78.1476,
          label: 'Anna Nagar depot',
        ),
        todayTasks: 7,
        completedToday: 5,
        completionRate: 0.86,
        lastMovedAt: now.subtract(const Duration(minutes: 18)),
        supervisor: true,
      ),
      OpsWorker(
        id: 'WK-02',
        name: 'S. Meena',
        phone: '+91 90031 12002',
        ward: 'Ward 16',
        zone: 'Central Zone',
        shift: WorkerShift.afternoon,
        status: WorkerDutyStatus.onDuty,
        location: const MaduraiLocation(
          latitude: 9.9252,
          longitude: 78.1198,
          label: 'Town Hall Road',
        ),
        todayTasks: 5,
        completedToday: 4,
        completionRate: 0.9,
        lastMovedAt: now.subtract(const Duration(minutes: 36)),
      ),
      OpsWorker(
        id: 'WK-03',
        name: 'A. Rahman',
        phone: '+91 90031 12003',
        ward: 'Ward 44',
        zone: 'South Zone',
        shift: WorkerShift.night,
        status: WorkerDutyStatus.offDuty,
        location: const MaduraiLocation(
          latitude: 9.9026,
          longitude: 78.1111,
          label: 'Thiruparankundram',
        ),
        todayTasks: 4,
        completedToday: 4,
        completionRate: 0.94,
        lastMovedAt: now.subtract(const Duration(hours: 1, minutes: 20)),
      ),
      OpsWorker(
        id: 'WK-04',
        name: 'P. Selvi',
        phone: '+91 90031 12004',
        ward: 'Ward 31',
        zone: 'East Zone',
        shift: WorkerShift.morning,
        status: WorkerDutyStatus.busy,
        location: const MaduraiLocation(
          latitude: 9.9505,
          longitude: 78.1612,
          label: 'Mattuthavani Market',
        ),
        todayTasks: 9,
        completedToday: 6,
        completionRate: 0.78,
        lastMovedAt: now.subtract(const Duration(hours: 2, minutes: 15)),
      ),
    ];
    _wards = [
      const WardOpsSummary(
        ward: 'Ward 16',
        zone: 'Central Zone',
        supervisor: 'S. Meena',
        cleanlinessScore: 88,
        openComplaints: 3,
        resolvedToday: 9,
        averageResolutionHours: 7.2,
        satisfaction: 4.7,
        greenPoints: 1280,
        vendorKg: 420,
      ),
      const WardOpsSummary(
        ward: 'Ward 22',
        zone: 'North Zone',
        supervisor: 'R. Kumar',
        cleanlinessScore: 82,
        openComplaints: 5,
        resolvedToday: 7,
        averageResolutionHours: 8.8,
        satisfaction: 4.4,
        greenPoints: 910,
        vendorKg: 260,
      ),
      const WardOpsSummary(
        ward: 'Ward 31',
        zone: 'East Zone',
        supervisor: 'P. Selvi',
        cleanlinessScore: 61,
        openComplaints: 12,
        resolvedToday: 4,
        averageResolutionHours: 18.5,
        satisfaction: 3.8,
        greenPoints: 540,
        vendorKg: 610,
      ),
      const WardOpsSummary(
        ward: 'Ward 44',
        zone: 'South Zone',
        supervisor: 'A. Rahman',
        cleanlinessScore: 75,
        openComplaints: 6,
        resolvedToday: 6,
        averageResolutionHours: 10.1,
        satisfaction: 4.2,
        greenPoints: 760,
        vendorKg: 310,
      ),
    ];
    _opsVendors = [
      const OpsVendor(
        id: 'VN-01',
        businessName: 'Madurai Green Compost',
        vendorType: VendorType.compostMaker,
        ward: 'Ward 22',
        status: VendorApprovalStatus.approved,
        collectionsMade: 34,
        kgCollected: 1820,
        rating: 4.8,
      ),
      const OpsVendor(
        id: 'VN-02',
        businessName: 'Vaigai Biogas Collective',
        vendorType: VendorType.biogasPlant,
        ward: 'Ward 31',
        status: VendorApprovalStatus.pending,
        collectionsMade: 18,
        kgCollected: 960,
        rating: 4.1,
      ),
      const OpsVendor(
        id: 'VN-03',
        businessName: 'South Masi Recyclers',
        vendorType: VendorType.recycler,
        ward: 'Ward 16',
        status: VendorApprovalStatus.approved,
        collectionsMade: 51,
        kgCollected: 2260,
        rating: 4.6,
      ),
    ];
    _opsAlerts = [
      OpsAlert(
        id: 'AL-SLA-1',
        title: 'SLA breached',
        detail: 'MM-2412 has crossed the 24 hour response window.',
        priority: OpsAlertPriority.critical,
        createdAt: now.subtract(const Duration(minutes: 20)),
        actionLabel: 'Dispatch',
      ),
      OpsAlert(
        id: 'AL-MOVE-1',
        title: 'Worker stationary',
        detail: 'P. Selvi has not moved for 2h 15m while on active route.',
        priority: OpsAlertPriority.high,
        createdAt: now.subtract(const Duration(minutes: 32)),
        actionLabel: 'Call',
      ),
      OpsAlert(
        id: 'AL-WARD-1',
        title: 'Ward complaint spike',
        detail: 'Ward 31 is 38% above its normal complaint volume.',
        priority: OpsAlertPriority.high,
        createdAt: now.subtract(const Duration(hours: 1)),
        actionLabel: 'Review',
      ),
      OpsAlert(
        id: 'AL-BIN-1',
        title: 'Dustbin overflow repeated',
        detail: 'DB-03 has 3 reports today near KK Nagar.',
        priority: OpsAlertPriority.medium,
        createdAt: now.subtract(const Duration(hours: 2)),
        actionLabel: 'Assign',
      ),
    ];
    _cleanlinessDrives = [
      CleanlinessDrive(
        id: 'DR-01',
        title: 'Vaigai riverbank cleanup',
        ward: 'Ward 16',
        location: 'Goripalayam river stretch',
        scheduledAt: now.add(const Duration(days: 3, hours: 2)),
        registrations: 86,
        capacity: 120,
        assignedWorkers: const ['WK-02', 'WK-04'],
      ),
      CleanlinessDrive(
        id: 'DR-02',
        title: 'Market waste segregation camp',
        ward: 'Ward 31',
        location: 'Mattuthavani Market',
        scheduledAt: now.add(const Duration(days: 6)),
        registrations: 42,
        capacity: 80,
        assignedWorkers: const ['WK-04'],
      ),
    ];
    _vehicles = [
      CityVehicle(
        id: 'VH-18',
        type: 'Compactor truck',
        ward: 'Ward 16',
        driverName: 'M. Balan',
        condition: ResourceCondition.good,
        location: const MaduraiLocation(
          latitude: 9.9252,
          longitude: 78.1198,
          label: 'Central depot',
        ),
        maintenanceDue: now.add(const Duration(days: 12)),
      ),
      CityVehicle(
        id: 'VH-22',
        type: 'Mini truck',
        ward: 'Ward 31',
        driverName: 'K. Prakash',
        condition: ResourceCondition.dueMaintenance,
        location: const MaduraiLocation(
          latitude: 9.9505,
          longitude: 78.1612,
          label: 'Mattuthavani route',
        ),
        maintenanceDue: now.add(const Duration(days: 2)),
      ),
    ];
    _dustbinAssets = [
      const DustbinAsset(
        id: 'DB-01',
        ward: 'Ward 16',
        location: MaduraiLocation(
          latitude: 9.9195,
          longitude: 78.1193,
          label: 'Meenakshi Amman Temple Zone',
        ),
        condition: ResourceCondition.good,
        overflowReportsToday: 1,
      ),
      const DustbinAsset(
        id: 'DB-03',
        ward: 'Ward 31',
        location: MaduraiLocation(
          latitude: 9.9344,
          longitude: 78.1376,
          label: 'KK Nagar',
        ),
        condition: ResourceCondition.damaged,
        overflowReportsToday: 3,
      ),
    ];
    _citizenFeedback = [
      CitizenFeedback(
        complaintId: 'MM-2406',
        workerId: 'WK-03',
        ward: 'Ward 44',
        rating: 5,
        comment: 'Fast response and complete cleanup.',
        createdAt: now.subtract(const Duration(hours: 8)),
      ),
      CitizenFeedback(
        complaintId: 'MM-2398',
        workerId: 'WK-01',
        ward: 'Ward 18',
        rating: 2,
        comment: 'Drain was partially cleared but smell remains.',
        createdAt: now.subtract(const Duration(days: 1)),
        flagged: true,
      ),
    ];
    _broadcastLog = const [
      '08:00 AM  Garbage collection tomorrow at 8AM in Ward 12',
      'Yesterday  Cleanliness drive registration opened city-wide',
    ];
  }

  void _loadMapSeedData() {
    _vendorLocations = const [
      CityVendorLocation(
        id: 'VN-01',
        name: 'Madurai Green Compost',
        wasteType: 'organic',
        zone: 'North Zone',
        location: MaduraiLocation(
          latitude: 9.9301,
          longitude: 78.1476,
          label: 'Madurai Green Compost',
        ),
        phone: '+91 98765 43210',
        rating: 4.8,
      ),
      CityVendorLocation(
        id: 'VN-02',
        name: 'South Masi Recyclers',
        wasteType: 'plastic,paper,metal',
        zone: 'Central Zone',
        location: MaduraiLocation(
          latitude: 9.9252,
          longitude: 78.1198,
          label: 'South Masi Recyclers',
        ),
        phone: '+91 90031 20103',
        rating: 4.7,
      ),
    ];
    _recyclingCenters = const [
      RecyclingCenter(
        id: 'RC-01',
        name: 'Dry Waste Center',
        acceptedWasteTypes: 'plastic,paper,metal,glass',
        location: MaduraiLocation(
          latitude: 9.9252,
          longitude: 78.1198,
          label: 'Dry Waste Center',
        ),
        ward: 'Ward 16',
        zone: 'Central Zone',
        phone: '+91 90031 30101',
        operatingHours: '8 AM - 6 PM',
      ),
      RecyclingCenter(
        id: 'RC-02',
        name: 'E-Waste Drop Point',
        acceptedWasteTypes: 'electronic,battery,metal',
        location: MaduraiLocation(
          latitude: 9.9505,
          longitude: 78.1612,
          label: 'E-Waste Drop Point',
        ),
        ward: 'Ward 31',
        zone: 'East Zone',
        phone: '+91 90031 30103',
        operatingHours: '9 AM - 5 PM',
      ),
    ];
  }

  String _zoneForWard(String ward) {
    for (final summary in _wards) {
      if (summary.ward == ward) {
        return summary.zone;
      }
    }
    return 'Central Zone';
  }

  String _shortTime(DateTime dateTime) {
    final hour = dateTime.hour.toString().padLeft(2, '0');
    final minute = dateTime.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  void _persist() {
    if (!_loaded || _vendorProfile == null) {
      return;
    }
    unawaited(
      _repository.saveOfflineSnapshot(
        OfflineSnapshot(
          complaints: _complaints,
          listings: _listings,
          points: _points,
          vendorProfile: _vendorProfile!,
          collectionStops: _collectionStops,
        ),
      ),
    );
  }
}
