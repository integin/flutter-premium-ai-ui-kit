import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/motto_repository.dart';
import '../../data/models/motto_model.dart';

final mottoRepositoryProvider = Provider<MottoRepository>((ref) {
  return MottoRepositoryImpl();
});

final dailyMottoProvider = FutureProvider<MottoModel?>((ref) async {
  final repository = ref.watch(mottoRepositoryProvider);
  return repository.getDailyMotto();
});
