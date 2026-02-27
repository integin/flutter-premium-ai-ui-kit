import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../config/supabase_config.dart';
import '../models/motto_model.dart';

abstract class MottoRepository {
  Future<MottoModel?> getDailyMotto();
}

class MottoRepositoryImpl implements MottoRepository {
  final SupabaseClient _supabase;

  MottoRepositoryImpl({SupabaseClient? supabase})
      : _supabase = supabase ?? SupabaseConfig.client;

  @override
  Future<MottoModel?> getDailyMotto() async {
    try {
      final now = DateTime.now();
      // Format date as YYYY-MM-DD to match database date column
      final dateStr = "${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";

      final data = await _supabase
          .from('gunluk_mottolar')
          .select()
          .lte('tarih', dateStr) // Less than or equal to today
          .order('tarih', ascending: false) // Newest first
          .limit(1)
          .maybeSingle();

      if (data == null) return null;

      return MottoModel.fromJson(data);
    } catch (e) {
      // If error occurs or no motto found, return null
      return null;
    }
  }
}
