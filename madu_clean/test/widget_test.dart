import 'package:flutter_test/flutter_test.dart';
import 'package:madu_clean/app/namma_madurai_app.dart';
import 'package:madu_clean/domain/entities/namma_models.dart';
import 'package:madu_clean/domain/repositories/namma_madurai_repository.dart';
import 'package:madu_clean/presentation/state/app_state.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('NammaMadurai opens with branded splash', (tester) async {
    final state = AppState(_FakeRepository());
    await state.load();

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: state,
        child: const NammaMaduraiApp(),
      ),
    );

    expect(find.text('NammaMadurai'), findsOneWidget);
    expect(find.text('Building a Cleaner Madurai, Together'), findsOneWidget);
  });
}

class _FakeRepository implements NammaMaduraiRepository {
  @override
  Future<SeedData> loadSeedData() async {
    final now = DateTime(2026, 5, 22);
    const location = MaduraiLocation(
      latitude: 9.9252,
      longitude: 78.1198,
      label: 'Madurai',
    );
    const vendorProfile = VendorProfile(
      businessName: 'Test Compost',
      vendorType: VendorType.compostMaker,
      location: location,
      contactNumber: '+91 90000 00000',
      acceptedWasteTypes: [WasteListingType.kitchenWaste],
      operatingHours: '6 AM - 6 PM',
      radiusKm: 8,
      vehicleType: 'Mini truck',
      trustScore: 4.8,
      verified: true,
    );

    return SeedData(
      complaints: [
        WasteComplaint(
          id: 'MM-1',
          category: ComplaintCategory.garbage,
          status: ComplaintStatus.submitted,
          description: 'Garbage near street corner.',
          location: location,
          ward: 'Ward 1',
          createdAt: now,
        ),
      ],
      listings: [
        WasteListing(
          id: 'WL-1',
          type: WasteListingType.kitchenWaste,
          status: WasteListingStatus.open,
          title: 'Kitchen waste',
          quantityKg: 10,
          isFree: true,
          price: 0,
          pickupWindow: 'Today',
          area: 'Madurai',
          location: location,
          citizenName: 'Citizen',
          createdAt: now,
        ),
      ],
      points: [
        GreenPointEntry(reason: 'Test action', points: 10, createdAt: now),
      ],
      communityPosts: const [],
      dustbins: const [],
      vendorProfile: vendorProfile,
      collectionStops: const [],
      tenders: const [],
      rewards: const [],
      segregationTopics: const [],
    );
  }

  @override
  Future<OfflineSnapshot?> loadOfflineSnapshot() async => null;

  @override
  Future<Map<String, Object?>> loadSettings() async => const {};

  @override
  Future<void> saveOfflineSnapshot(OfflineSnapshot snapshot) async {}

  @override
  Future<void> saveSetting(String key, Object? value) async {}
}
