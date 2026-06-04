import 'package:hive/hive.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/namma_models.dart';
import '../../domain/repositories/namma_madurai_repository.dart';

class LocalFirstNammaRepository implements NammaMaduraiRepository {
  LocalFirstNammaRepository({
    required Box<dynamic> cache,
    required SharedPreferences preferences,
  })  : _cache = cache,
        _preferences = preferences;

  final Box<dynamic> _cache;
  final SharedPreferences _preferences;

  static const _snapshotKey = 'offline_snapshot_v1';

  @override
  Future<SeedData> loadSeedData() async {
    final now = DateTime.now();
    const meenakshi = MaduraiLocation(
      latitude: 9.9195,
      longitude: 78.1193,
      label: 'Meenakshi Amman Temple Zone',
    );
    const annaNagar = MaduraiLocation(
      latitude: 9.9301,
      longitude: 78.1476,
      label: 'Anna Nagar',
    );
    const kkNagar = MaduraiLocation(
      latitude: 9.9344,
      longitude: 78.1376,
      label: 'KK Nagar',
    );
    const goripalayam = MaduraiLocation(
      latitude: 9.9348,
      longitude: 78.1236,
      label: 'Goripalayam',
    );

    return SeedData(
      complaints: [
        WasteComplaint(
          id: 'MM-2401',
          category: ComplaintCategory.garbage,
          status: ComplaintStatus.inProgress,
          description: 'Garbage pile near bus stop needs clearing.',
          location: annaNagar,
          ward: 'Ward 22',
          createdAt: now.subtract(const Duration(hours: 8)),
          beforeImage: 'before-mm2401.jpg',
        ),
        WasteComplaint(
          id: 'MM-2398',
          category: ComplaintCategory.drain,
          status: ComplaintStatus.assigned,
          description: 'Drain is blocked after rain.',
          location: goripalayam,
          ward: 'Ward 18',
          createdAt: now.subtract(const Duration(days: 1, hours: 3)),
          beforeImage: 'before-mm2398.jpg',
        ),
        WasteComplaint(
          id: 'MM-2387',
          category: ComplaintCategory.openBurning,
          status: ComplaintStatus.resolved,
          description: 'Open burning reported behind market lane.',
          location: meenakshi,
          ward: 'Ward 14',
          createdAt: now.subtract(const Duration(days: 3)),
          beforeImage: 'before-mm2387.jpg',
          afterImage: 'after-mm2387.jpg',
          completedAt: now.subtract(const Duration(days: 2, hours: 19)),
          assignedWorkerName: 'R. Kumar',
        ),
      ],
      listings: [
        WasteListing(
          id: 'WL-810',
          type: WasteListingType.leftoverFood,
          status: WasteListingStatus.open,
          title: 'Leftover cooked rice and vegetables',
          quantityKg: 18,
          isFree: true,
          price: 0,
          pickupWindow: 'Today, 5 PM - 7 PM',
          area: 'Tallakulam',
          location: goripalayam,
          citizenName: 'Household cluster',
          createdAt: now.subtract(const Duration(minutes: 30)),
        ),
        WasteListing(
          id: 'WL-809',
          type: WasteListingType.gardenWaste,
          status: WasteListingStatus.requested,
          title: 'Dry leaves and garden trimmings',
          quantityKg: 25,
          isFree: false,
          price: 90,
          pickupWindow: 'Tomorrow morning',
          area: 'KK Nagar',
          location: kkNagar,
          citizenName: 'Residents association',
          requestedBy: const ['Madurai Green Compost'],
          createdAt: now.subtract(const Duration(hours: 4)),
        ),
      ],
      points: [
        GreenPointEntry(
          reason: 'Waste segregation confirmed',
          points: 15,
          createdAt: now.subtract(const Duration(days: 1)),
        ),
        GreenPointEntry(
          reason: 'Completed waste quiz',
          points: 5,
          createdAt: now.subtract(const Duration(days: 2)),
        ),
        GreenPointEntry(
          reason: 'Reported complaint MM-2401',
          points: 10,
          createdAt: now.subtract(const Duration(hours: 8)),
        ),
      ],
      communityPosts: [
        CommunityPost(
          title: 'Before and after clean-up near Teppakulam',
          author: 'Ward 17 volunteers',
          locality: 'Teppakulam',
          likes: 126,
          comments: 18,
          createdAt: now.subtract(const Duration(hours: 5)),
        ),
        CommunityPost(
          title: 'Cleanliness drive registration opens this Sunday',
          author: 'Madurai Corporation',
          locality: 'City-wide',
          likes: 92,
          comments: 11,
          createdAt: now.subtract(const Duration(days: 1)),
        ),
      ],
      dustbins: [
        const Dustbin(id: 'DB-01', location: meenakshi, fillLevel: 0.42),
        const Dustbin(id: 'DB-02', location: annaNagar, fillLevel: 0.71),
        const Dustbin(id: 'DB-03', location: kkNagar, fillLevel: 0.91),
      ],
      vendorProfile: const VendorProfile(
        businessName: 'Madurai Green Compost',
        vendorType: VendorType.compostMaker,
        location: annaNagar,
        contactNumber: '+91 98765 43210',
        acceptedWasteTypes: [
          WasteListingType.vegetables,
          WasteListingType.kitchenWaste,
          WasteListingType.fruitPeels,
          WasteListingType.gardenWaste,
        ],
        operatingHours: '6 AM - 6 PM',
        radiusKm: 8,
        vehicleType: 'Mini truck',
        trustScore: 4.8,
        verified: true,
      ),
      collectionStops: [
        const CollectionStop(
          listingId: 'WL-809',
          wasteType: WasteListingType.gardenWaste,
          area: 'KK Nagar',
          quantityKg: 25,
          pickupWindow: 'Tomorrow morning',
          location: kkNagar,
          collected: false,
        ),
        const CollectionStop(
          listingId: 'WL-811',
          wasteType: WasteListingType.vegetables,
          area: 'Mattuthavani Market',
          quantityKg: 60,
          pickupWindow: 'Today, 8 PM',
          location: MaduraiLocation(
            latitude: 9.9505,
            longitude: 78.1612,
            label: 'Mattuthavani Market',
          ),
          collected: false,
        ),
      ],
      tenders: [
        Tender(
          id: 'TN-500',
          title: 'Collect vegetable waste from central market',
          description: '500kg every Monday for composting or biogas use.',
          quantityKg: 500,
          location: 'Central Market',
          schedule: 'Every Monday, 6 AM',
          bids: 4,
          closesOn: now.add(const Duration(days: 2)),
        ),
        Tender(
          id: 'TN-320',
          title: 'Bulk paper and plastic recycling drive',
          description: 'Ward office collection after school awareness drive.',
          quantityKg: 320,
          location: 'Ward 21 Office',
          schedule: 'Next Friday',
          bids: 2,
          closesOn: now.add(const Duration(days: 5)),
        ),
      ],
      rewards: const [
        Reward(
          title: 'Bus pass discount',
          partner: 'Madurai Transport',
          pointsRequired: 150,
        ),
        Reward(
          title: 'Utility bill coupon',
          partner: 'Madurai Corporation',
          pointsRequired: 250,
        ),
        Reward(
          title: 'Local shop offer',
          partner: 'Mavericks partners',
          pointsRequired: 100,
        ),
      ],
      segregationTopics: const [
        SegregationTopic(
          titleEn: 'Wet Waste',
          titleTa: 'ஈரக் கழிவு',
          subtitleEn: 'Food scraps, peels, tea dust, garden waste',
          subtitleTa: 'உணவு மீதம், தோல்கள், தேயிலை தூள், தோட்டக் கழிவு',
          binColorHex: '#1B8A5A',
        ),
        SegregationTopic(
          titleEn: 'Dry Waste',
          titleTa: 'உலர் கழிவு',
          subtitleEn: 'Paper, plastic, glass, clean packaging',
          subtitleTa: 'காகிதம், பிளாஸ்டிக், கண்ணாடி, சுத்தமான பொதிகள்',
          binColorHex: '#0D6E8A',
        ),
        SegregationTopic(
          titleEn: 'Hazardous',
          titleTa: 'ஆபத்தான கழிவு',
          subtitleEn: 'Batteries, sanitary waste, chemicals',
          subtitleTa: 'பேட்டரி, சுகாதாரக் கழிவு, ரசாயனங்கள்',
          binColorHex: '#D64545',
        ),
        SegregationTopic(
          titleEn: 'E-Waste',
          titleTa: 'மின் கழிவு',
          subtitleEn: 'Chargers, phones, wires, small electronics',
          subtitleTa: 'சார்ஜர், கைபேசி, கம்பி, சிறிய மின்சாதனங்கள்',
          binColorHex: '#F4A300',
        ),
      ],
    );
  }

  @override
  Future<OfflineSnapshot?> loadOfflineSnapshot() async {
    final raw = _cache.get(_snapshotKey);
    if (raw is! Map) {
      return null;
    }
    final map = Map<dynamic, dynamic>.from(raw);
    final vendorRaw =
        Map<dynamic, dynamic>.from(map['vendorProfile'] as Map? ?? const {});
    if (vendorRaw.isEmpty) {
      return null;
    }

    return OfflineSnapshot(
      complaints:
          _mapList(map['complaints']).map(WasteComplaint.fromMap).toList(),
      listings: _mapList(map['listings']).map(WasteListing.fromMap).toList(),
      points: _mapList(map['points']).map(GreenPointEntry.fromMap).toList(),
      vendorProfile: VendorProfile.fromMap(vendorRaw),
      collectionStops:
          _mapList(map['collectionStops']).map(CollectionStop.fromMap).toList(),
    );
  }

  @override
  Future<void> saveOfflineSnapshot(OfflineSnapshot snapshot) async {
    await _cache.put(_snapshotKey, {
      'complaints': snapshot.complaints.map((item) => item.toMap()).toList(),
      'listings': snapshot.listings.map((item) => item.toMap()).toList(),
      'points': snapshot.points.map((item) => item.toMap()).toList(),
      'vendorProfile': snapshot.vendorProfile.toMap(),
      'collectionStops':
          snapshot.collectionStops.map((item) => item.toMap()).toList(),
    });
  }

  @override
  Future<Map<String, Object?>> loadSettings() async {
    return {
      'locale': _preferences.getString('locale'),
      'themeMode': _preferences.getString('themeMode'),
      'highContrast': _preferences.getBool('highContrast') ?? false,
    };
  }

  @override
  Future<void> saveSetting(String key, Object? value) async {
    if (value == null) {
      await _preferences.remove(key);
    } else if (value is bool) {
      await _preferences.setBool(key, value);
    } else {
      await _preferences.setString(key, value.toString());
    }
  }

  List<Map<dynamic, dynamic>> _mapList(Object? value) {
    if (value is Iterable) {
      return value
          .whereType<Map>()
          .map((item) => Map<dynamic, dynamic>.from(item))
          .toList();
    }
    return const [];
  }
}
