import 'package:supabase/supabase.dart';
import '../lib/core/config/backend_config.dart';

Future<void> main() async {
  print('Initializing Supabase...');
  final client = SupabaseClient(
    BackendConfig.supabaseUrl,
    BackendConfig.supabaseAnonKey,
  );

  // 1. Create Streets
  final streets = [
    {'name': 'Main', 'type': 'Street'},
    {'name': 'Oak', 'type': 'Avenue'},
    {'name': 'Pine', 'type': 'Close'},
    {'name': 'Sunset', 'type': 'Boulevard'},
  ];

  print('Seeding Streets...');
  for (final street in streets) {
    try {
      // Check if exists
      final existing = await client
          .from('streets')
          .select()
          .eq('name', street['name']!)
          .eq('type', street['type']!)
          .maybeSingle();

      if (existing == null) {
        await client.from('streets').insert({
          'name': street['name'],
          'type': street['type'],
          'is_active': true,
        });
        print('Created ${street['name']} ${street['type']}');
      } else {
        print('Skipped ${street['name']} ${street['type']} (Exists)');
      }
    } catch (e) {
      print('Error processing street ${street['name']}: $e');
    }
  }

  // 2. Create Houses
  print('\nSeeding Houses...');
  final streetRecords = await client.from('streets').select();

  for (final street in streetRecords) {
    final streetId = street['id'];
    final streetName = street['name'];

    // Generate some house numbers
    final houseNumbers = List.generate(10, (index) => '${index + 1}');
    if (streetName == 'Main') {
      houseNumbers.addAll(['12A', '12B', '15C']);
    }

    for (final number in houseNumbers) {
      try {
        final existing = await client
            .from('houses')
            .select()
            .eq('street_id', streetId)
            .eq('house_number', number)
            .maybeSingle();

        if (existing == null) {
          await client.from('houses').insert({
            'street_id': streetId,
            'house_number': number,
            'is_active': true,
          });
          print('Created $number on $streetName');
        }
      } catch (e) {
        print('Error processing house $number on $streetName: $e');
      }
    }
  }

  print('\nSeeding Complete!');
}
