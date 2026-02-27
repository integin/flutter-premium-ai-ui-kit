import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/repositories/settings_repository.dart';

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepository(Supabase.instance.client);
});

final adRewardAmountProvider = FutureProvider<int>((ref) async {
  final repository = ref.watch(settingsRepositoryProvider);
  return repository.getAdRewardAmount();
});
