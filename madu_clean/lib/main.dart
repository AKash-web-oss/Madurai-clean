import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app/namma_madurai_app.dart';
import 'data/repositories/local_first_namma_repository.dart';
import 'presentation/state/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  final cache = await Hive.openBox<dynamic>('madu_clean_cache');
  final preferences = await SharedPreferences.getInstance();
  final repository = LocalFirstNammaRepository(
    cache: cache,
    preferences: preferences,
  );
  final state = AppState(repository);
  await state.load();
  state.startSmartCitySync();

  runApp(
    ChangeNotifierProvider.value(
      value: state,
      child: const NammaMaduraiApp(),
    ),
  );
}

class MaduraiCleanApp extends StatelessWidget {
  const MaduraiCleanApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const NammaMaduraiApp();
  }
}
