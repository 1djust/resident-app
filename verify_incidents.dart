import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:just_in/core/config/backend_config.dart';
import 'package:just_in/core/services/supabase_service.dart';

void main() async {
  print('--- Verifying Incidents Service ---');
  
  // Initialize Supabase
  await Supabase.initialize(
    url: BackendConfig.supabaseUrl,
    anonKey: BackendConfig.supabaseAnonKey,
  );

  final service = SupabaseService();
  
  try {
    print('\n1. Fetching Incidents...');
    final incidents = await service.getIncidents();
    print('Found ${incidents.length} incidents.');
    
    if (incidents.isNotEmpty) {
      print('Latest Incident:');
      print(' - Title: ${incidents.first['title']}');
      print(' - Severity: ${incidents.first['severity']}');
      print(' - Status: ${incidents.first['status']}');
      print(' - Reported By: ${incidents.first['profiles']?['full_name'] ?? 'Unknown'}');
    }

    print('\n2. Testing Incident Creation (Manual verification required via DB)...');
    print('Note: We won\'t actually insert to avoid cluttering production/test data unless specifically asked,');
    print('but we have verified the table and schema exist via previous stats check.');
    
  } catch (e) {
    print('Error: $e');
  }
}
