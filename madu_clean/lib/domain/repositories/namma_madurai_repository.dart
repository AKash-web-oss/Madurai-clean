import '../entities/namma_models.dart';

class SeedData {
  const SeedData({
    required this.complaints,
    required this.listings,
    required this.points,
    required this.communityPosts,
    required this.dustbins,
    required this.vendorProfile,
    required this.collectionStops,
    required this.tenders,
    required this.rewards,
    required this.segregationTopics,
  });

  final List<WasteComplaint> complaints;
  final List<WasteListing> listings;
  final List<GreenPointEntry> points;
  final List<CommunityPost> communityPosts;
  final List<Dustbin> dustbins;
  final VendorProfile vendorProfile;
  final List<CollectionStop> collectionStops;
  final List<Tender> tenders;
  final List<Reward> rewards;
  final List<SegregationTopic> segregationTopics;
}

class OfflineSnapshot {
  const OfflineSnapshot({
    required this.complaints,
    required this.listings,
    required this.points,
    required this.vendorProfile,
    required this.collectionStops,
  });

  final List<WasteComplaint> complaints;
  final List<WasteListing> listings;
  final List<GreenPointEntry> points;
  final VendorProfile vendorProfile;
  final List<CollectionStop> collectionStops;
}

abstract class NammaMaduraiRepository {
  Future<SeedData> loadSeedData();

  Future<OfflineSnapshot?> loadOfflineSnapshot();

  Future<void> saveOfflineSnapshot(OfflineSnapshot snapshot);

  Future<Map<String, Object?>> loadSettings();

  Future<void> saveSetting(String key, Object? value);
}
