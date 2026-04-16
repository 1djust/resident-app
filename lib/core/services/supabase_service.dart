import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart';
import 'dart:math';
import '../config/backend_config.dart';

/// Cryptographically secure random for security-sensitive operations.
final _secureRandom = Random.secure();

class SupabaseService {
  static final SupabaseService _instance = SupabaseService._internal();

  factory SupabaseService() => _instance;

  SupabaseService._internal();

  SupabaseClient get client => Supabase.instance.client;

  Future<void> initialize() async {
    await Supabase.initialize(
      url: BackendConfig.supabaseUrl,
      anonKey: BackendConfig.supabaseAnonKey,
    );
  }

  // Auth Methods
  Future<void> signInWithOtp(String phone) async {
    await client.auth.signInWithOtp(phone: phone);
  }

  Future<AuthResponse> verifyOtp(String phone, String token) async {
    return await client.auth.verifyOTP(
      type: OtpType.sms,
      token: token,
      phone: phone,
    );
  }

  Future<void> signOut() async {
    await client.auth.signOut();
  }

  Future<void> updatePassword(String newPassword) async {
    await client.auth.updateUser(
      UserAttributes(password: newPassword),
    );
  }

  // Test/debug account methods removed for security (CVE-JI-002).
  // Use Supabase dashboard or Admin API to manage test accounts.

  // Building Methods
  Future<List<Map<String, dynamic>>> getBuildings() async {
    try {
      final response = await client
          .from('buildings')
          .select()
          .order('building_name', ascending: true);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error fetching buildings: $e');
      return [];
    }
  }

  Future<void> addBuilding(String name) async {
    await client.from('buildings').insert({'building_name': name});
  }

  Future<void> updateBuilding(String id, String name) async {
    await client.from('buildings').update({'building_name': name}).eq('id', id);
  }

  Future<void> deleteBuilding(String id) async {
    await client.from('buildings').delete().eq('id', id);
  }

  // Emergency Methods
  Future<void> triggerPanic() async {
    final user = client.auth.currentUser;
    if (user == null) {
      debugPrint('[PANIC] Warning: Attempted to trigger panic without logged in user');
      return;
    }

    debugPrint('[PANIC] Triggering emergency SOS for user: ${user.id}');

    // 1. Log to emergency_alerts table for the Dashboard Stats tracking
    try {
      await client.from('emergency_alerts').insert({
        'user_id': user.id,
        'created_at': DateTime.now().toIso8601String(),
        'status': 'pending',
        'type': 'panic_button',
      });
      debugPrint('[PANIC] ✅ emergency_alerts insert successful');
    } catch (e) {
      debugPrint('[PANIC] ❌ emergency_alerts insert FAILED: $e');
      // Non-blocking — continue to incidents insert
    }

    // 2. Create a critical incident so Guards & Admins see it instantly
    try {
      await client.from('incidents').insert({
        'title': '🚨 EMERGENCY SOS (PANIC) 🚨',
        'description': 'Resident triggered the Emergency Panic Button! Immediate dispatch required.',
        'severity': 'critical',
        'status': 'new',
        'reported_by': user.id,
        'created_at': DateTime.now().toUtc().toIso8601String(),
      });
      debugPrint('[PANIC] ✅ incidents insert successful');
    } catch (e) {
      debugPrint('[PANIC] ❌ incidents insert FAILED: $e');
    }

    // 3. Notify all Guards and Admins
    try {
      final profile = await getProfile();
      final residentName = profile?['full_name'] ?? 'A resident';
      
      await notifyUsersByRoles(
        roles: [
          'security_guard',
          'security_supervisor',
          'admin',
          'property_manager',
          'estate_manager'
        ],
        title: '🚨 EMERGENCY SOS (PANIC) 🚨',
        message: '$residentName has triggered a panic alarm! Immediate dispatch required.',
        type: 'alert',
      );
      debugPrint('[PANIC] ✅ SOS notifications sent to all guards and admins');
    } catch (e) {
      debugPrint('[PANIC] ❌ SOS notifications failed: $e');
    }
  }

  // Profile Methods
  Future<Map<String, dynamic>?> getProfile() async {
    final user = client.auth.currentUser;
    if (user == null) return null;

    // Step 1: Fetch by auth user ID with relations
    try {
      final data = await client
          .from('profiles')
          .select('*, houses(house_number, streets(name, type))')
          .eq('id', user.id)
          .single();
      return data;
    } catch (e) {
      debugPrint('Profile not found by ID with relations: $e');
    }

    // Step 2: Fallback — try by ID without relations (simpler query)
    try {
      final data = await client
          .from('profiles')
          .select()
          .eq('id', user.id)
          .single();
      return data;
    } catch (fallbackError) {
      debugPrint('All profile lookups failed: $fallbackError');
      return null;
    }
  }

  Future<void> updateProfile(String fullName) async {
    final user = client.auth.currentUser;
    if (user == null) throw Exception('Not authenticated');

    await client
        .from('profiles')
        .update({'full_name': fullName})
        .eq('id', user.id);
  }

  // Street Methods
  Future<List<Map<String, dynamic>>> getStreets({
    bool onlyActive = true,
  }) async {
    try {
      var query = client.from('streets').select();
      if (onlyActive) {
        query = query.eq('is_active', true);
      }
      return List<Map<String, dynamic>>.from(
        await query.order('name', ascending: true),
      );
    } catch (e) {
      debugPrint('Error fetching streets: $e');
      return [];
    }
  }

  Future<String> addStreet(String name, String type) async {
    final response = await client
        .from('streets')
        .insert({'name': name, 'type': type, 'is_active': true})
        .select()
        .single();
    return response['id'] as String;
  }

  Future<void> updateStreet(String id, String name, String type) async {
    await client
        .from('streets')
        .update({'name': name, 'type': type})
        .eq('id', id);
  }

  Future<void> toggleStreetStatus(String id, bool isActive) async {
    await client.from('streets').update({'is_active': isActive}).eq('id', id);
  }

  // House Methods
  Future<List<Map<String, dynamic>>> getHouses(
    String streetId, {
    bool onlyActive = true,
  }) async {
    try {
      var query = client.from('houses').select().eq('street_id', streetId);

      if (onlyActive) {
        query = query.eq('is_active', true);
      }
      return List<Map<String, dynamic>>.from(
        await query.order('house_number', ascending: true),
      );
    } catch (e) {
      debugPrint('Error fetching houses: $e');
      return [];
    }
  }

  Future<void> addHouse(String streetId, String number) async {
    await client.from('houses').insert({
      'street_id': streetId,
      'house_number': number,
      'is_active': true,
    });
  }

  Future<void> updateHouse(String id, String number) async {
    await client.from('houses').update({'house_number': number}).eq('id', id);
  }

  Future<void> toggleHouseStatus(String id, bool isActive) async {
    await client.from('houses').update({'is_active': isActive}).eq('id', id);
  }

  // Helper method to generate UUID v4 (using secure random — CVE-JI-015)
  String _generateUuid() {
    final bytes = List<int>.generate(16, (_) => _secureRandom.nextInt(256));

    // Set version (4) and variant bits
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;

    return '${_bytesToHex(bytes.sublist(0, 4))}-'
        '${_bytesToHex(bytes.sublist(4, 6))}-'
        '${_bytesToHex(bytes.sublist(6, 8))}-'
        '${_bytesToHex(bytes.sublist(8, 10))}-'
        '${_bytesToHex(bytes.sublist(10, 16))}';
  }

  String _bytesToHex(List<int> bytes) {
    return bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }

  /// Generate a secure 8-character alphanumeric access code.
  /// 36^8 ≈ 2.8 trillion combinations vs previous 900K (6-digit numeric).
  static String _generateSecureAccessCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'; // No 0/O/1/I to avoid confusion
    return List.generate(8, (_) => chars[_secureRandom.nextInt(chars.length)]).join();
  }

  /// Generate a secure 6-character alphanumeric verification code for receipts.
  static String generateReceiptVerificationCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    return List.generate(6, (_) => chars[_secureRandom.nextInt(chars.length)]).join();
  }

  // Payment & Receipt Methods

  Future<String> uploadPaymentProof(Uint8List fileBytes, String fileName) async {
    final user = client.auth.currentUser;
    if (user == null) throw Exception('Not authenticated');

    final path = 'proofs/${user.id}/${DateTime.now().millisecondsSinceEpoch}_$fileName';
    await client.storage.from('payments').uploadBinary(path, fileBytes);
    return client.storage.from('payments').getPublicUrl(path);
  }

  Future<void> submitPaymentProof({
    required double amount,
    required String purpose,
    required String houseAddress,
    required String proofUrl,
    String? paymentId,
  }) async {
    final user = client.auth.currentUser;
    if (user == null) throw Exception('Not authenticated');

    await client.from('payment_submissions').insert({
      'resident_id': user.id,
      'amount': amount,
      'purpose': purpose,
      'house_address': houseAddress,
      'proof_url': proofUrl,
      'status': 'pending',
      'invoice_id': paymentId,
    });
  }

  Future<List<Map<String, dynamic>>> getPaymentSubmissions() async {
    final user = client.auth.currentUser;
    if (user == null) return [];

    try {
      final response = await client
          .from('payment_submissions')
          .select()
          .eq('resident_id', user.id)
          .order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error fetching payment submissions: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getReceipts() async {
    final user = client.auth.currentUser;
    if (user == null) return [];

    try {
      final response = await client
          .from('receipts')
          .select('*, payment_submissions(*)')
          .eq('resident_id', user.id)
          .order('generated_at', ascending: false);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error fetching receipts: $e');
      return [];
    }
  }

  Stream<List<Map<String, dynamic>>> streamPaymentSubmissions() {
    final user = client.auth.currentUser;
    if (user == null) return const Stream.empty();

    return client
        .from('payment_submissions')
        .stream(primaryKey: ['id'])
        .eq('resident_id', user.id)
        .order('created_at', ascending: false);
  }

  Stream<List<Map<String, dynamic>>> streamReceipts() {
    final user = client.auth.currentUser;
    if (user == null) return const Stream.empty();

    // Note: Supabase .stream() doesn't support joins directly.
    // We will stream the 'receipts' table and let the UI handle fetching submissions if needed,
    // or use a more complex logic. Given current architecture, we'll stream receipts
    // and provide a helper or rely on the fact that receipts are mostly static once generated.
    return client
        .from('receipts')
        .stream(primaryKey: ['id'])
        .eq('resident_id', user.id)
        .order('generated_at', ascending: false);
  }

  // Admin Payment Methods

  Future<List<Map<String, dynamic>>> getAllPendingSubmissions() async {
    try {
      final response = await client
          .from('payment_submissions')
          .select('*, resident:profiles!payment_submissions_resident_id_fkey(full_name)')
          .eq('status', 'pending')
          .order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error fetching all pending submissions: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getRecentApprovedSubmissions() async {
    try {
      final response = await client
          .from('payment_submissions')
          .select('*, resident:profiles!payment_submissions_resident_id_fkey(full_name), receipts(verification_code)')
          .inFilter('status', ['approved', 'rejected'])
          .order('updated_at', ascending: false)
          .limit(20);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error fetching recent approved submissions: $e');
      return [];
    }
  }

  /// Flexible payment history query with filters for the admin History tab.
  Future<List<Map<String, dynamic>>> getFilteredPaymentHistory({
    String? statusFilter,
    DateTime? startDate,
    DateTime? endDate,
    int limit = 50,
  }) async {
    try {
      var query = client
          .from('payment_submissions')
          .select('*, resident:profiles!payment_submissions_resident_id_fkey(full_name), receipts(verification_code)');

      // Status filter
      if (statusFilter != null) {
        query = query.eq('status', statusFilter);
      } else {
        query = query.inFilter('status', ['approved', 'rejected']);
      }

      // Date range filter (on updated_at since that's when admin acted)
      if (startDate != null) {
        query = query.gte('updated_at', startDate.toIso8601String());
      }
      if (endDate != null) {
        // Add 1 day to endDate to include the full end day
        final endOfDay = DateTime(endDate.year, endDate.month, endDate.day, 23, 59, 59);
        query = query.lte('updated_at', endOfDay.toIso8601String());
      }

      final response = await query
          .order('updated_at', ascending: false)
          .limit(limit);

      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error fetching filtered payment history: $e');
      return [];
    }
  }


  // --- Billing & Invoices ---

  Future<Map<String, dynamic>> getDashboardBillingStats(int month, int year) async {
    try {
      // Create date strings for the start and end of the month
      final startDate = DateTime(year, month, 1).toIso8601String();
      final endDate = DateTime(year, month + 1, 1).toIso8601String(); // Start of next month

      final response = await client
          .from('invoices')
          .select('amount, status')
          // Optional: filter by month they were created or due. E.g created_at
          .gte('created_at', startDate)
          .lt('created_at', endDate);
          
      final invoices = List<Map<String, dynamic>>.from(response);

      double totalBilled = 0;
      double collected = 0;
      double outstanding = 0;
      double overdue = 0;

      for (var invoice in invoices) {
        final amount = (invoice['amount'] as num).toDouble();
        totalBilled += amount;

        switch (invoice['status']) {
          case 'paid':
            collected += amount;
            break;
          case 'pending':
            outstanding += amount;
            break;
          case 'overdue':
            overdue += amount;
            break;
        }
      }

      return {
        'total_billed': totalBilled,
        'collected': collected,
        'outstanding': outstanding,
        'overdue': overdue,
      };
    } catch (e) {
      debugPrint('Error fetching billing stats: $e');
      return {
        'total_billed': 0.0,
        'collected': 0.0,
        'outstanding': 0.0,
        'overdue': 0.0,
      };
    }
  }

  Future<List<Map<String, dynamic>>> getAllReceipts() async {
    try {
      final response = await client
          .from('receipts')
          .select('*, payment_submissions(*), resident:profiles(full_name, houses(house_number, streets(name, type)))')
          .order('generated_at', ascending: false);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error fetching all receipts: $e');
      return [];
    }
  }

  Future<Map<String, dynamic>?> validateInvoice(String paymentId) async {
    try {
      final queryId = paymentId.toLowerCase();

      // 1. Try exact match on Receipt verification_code
      final receiptExact = await client
          .from('receipts')
          .select('*, payment_submissions(*), resident:profiles(full_name, houses(house_number, streets(name, type)))')
          .eq('verification_code', paymentId)
          .maybeSingle();

      if (receiptExact != null) {
        return _mapReceiptForValidation(receiptExact);
      }

      // 2. Try exact match on Invoice number
      final invoiceExact = await client
          .from('invoices')
          .select('*, resident:profiles(full_name, houses(house_number, streets(name, type)))')
          .eq('invoice_number', paymentId)
          .maybeSingle();
      
      if (invoiceExact != null) return invoiceExact;

      // 3. Search payment_submissions by UUID prefix (the 6-char Payment ID on receipts)
      final allSubmissions = await client
          .from('payment_submissions')
          .select('*, resident:profiles!payment_submissions_resident_id_fkey(full_name, houses(house_number, streets(name, type)))')
          .order('created_at', ascending: false);
      final submissions = List<Map<String, dynamic>>.from(allSubmissions);
      for (var s in submissions) {
        if ((s['id'] as String).toLowerCase().startsWith(queryId)) {
          return {
            'id': s['id'],
            'amount': s['amount'],
            'purpose': s['purpose'],
            'resident': s['resident'],
            'status': s['status'],
            'invoice_number': (s['id'] as String).substring(0, 6).toUpperCase(),
            'created_at': s['created_at'],
          };
        }
      }

      // 4. Fallback: Search receipts by UUID prefix
      final allReceipts = await getAllReceipts();
      for (var r in allReceipts) {
        if ((r['id'] as String).toLowerCase().startsWith(queryId)) {
          return _mapReceiptForValidation(r);
        }
      }

      // 5. Fallback: Search invoices by UUID prefix
      final allInvoices = await getAllInvoices();
      for (var inv in allInvoices) {
        if ((inv['id'] as String).toLowerCase().startsWith(queryId)) {
          return inv;
        }
      }

      return null;
    } catch (e) {
      debugPrint('Error validating payment: $e');
      return null;
    }
  }

  Map<String, dynamic> _mapReceiptForValidation(Map<String, dynamic> receipt) {
    final submission = receipt['payment_submissions'];
    return {
      'id': receipt['id'],
      'amount': submission?['amount'] ?? 0,
      'purpose': submission?['purpose'] ?? 'Payment Receipt',
      'resident': receipt['resident'],
      'status': 'paid',
      'invoice_number': receipt['verification_code'],
      'created_at': receipt['generated_at'],
    };
  }

  Future<List<Map<String, dynamic>>> getAllInvoices({int? limit}) async {
    try {
      var query = client
          .from('invoices')
          .select('*, resident:profiles(full_name, houses(house_number, streets(name, type)))')
          .order('created_at', ascending: false);
          
      if (limit != null) {
        query = query.limit(limit);
      }
      
      final response = await query;
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error fetching invoices: $e');
      return [];
    }
  }

  /*
  Future<void> createInvoice({
    required String residentId,
    required double amount,
    required String purpose,
    required DateTime dueDate,
  }) async {
    // Auto-generate invoice number
    final now = DateTime.now();
    final count = await client
        .from('invoices')
        .select('id')
        .gte('created_at', DateTime(now.year, now.month, 1).toIso8601String());
    final number = (count as List).length + 1;
    final invoiceNumber = 'INV-${now.year}-${number.toString().padLeft(3, '0')}';

    await client.from('invoices').insert({
      'invoice_number': invoiceNumber,
      'resident_id': residentId,
      'amount': amount,
      'purpose': purpose,
      'due_date': dueDate.toIso8601String().split('T')[0],
      'status': 'pending',
      'created_at': now.toIso8601String(),
      'updated_at': now.toIso8601String(),
    });

    // Notify the resident
    // ...
  }
  */

  /*
  Future<Map<String, dynamic>?> getInvoice(String id) async {
    try {
      final response = await client
          .from('invoices')
          .select('*, resident:profiles(full_name, email, phone, houses(house_number, streets(name, type))), payment_submissions(*)')
          .eq('id', id)
          .single();
      return response;
    } catch (e) {
      debugPrint('Error fetching invoice: $e');
      return null;
    }
  }
  */

  Future<void> recordOfflinePayment({
    required String paymentId,
    required double amount,
    required String paymentMethod,
    String? reference,
  }) async {
    final now = DateTime.now();
    
    try {
      debugPrint('[OFFLINE] Starting offline payment for invoice: $paymentId');
      
      // 1. Update invoice status
      await client.from('invoices').update({
        'status': 'paid',
        'paid_date': now.toIso8601String().split('T')[0],
        'updated_at': now.toIso8601String(),
      }).eq('id', paymentId);

      // 2. Add an "admin_recorded" payment submission for tracking
      final invoice = await client.from('invoices').select('resident_id, purpose').eq('id', paymentId).single();
      
      final verificationCode = generateReceiptVerificationCode();
      
      debugPrint('[OFFLINE] Inserting submission...');
      final submission = await client.from('payment_submissions').insert({
        'invoice_id': paymentId,
        'resident_id': invoice['resident_id'],
        'amount': amount,
        'purpose': 'Offline Payment: ${invoice['purpose']}',
        'payment_method': paymentMethod,
        'status': 'approved',
        'created_at': now.toIso8601String(),
        'admin_id': client.auth.currentUser?.id,
      }).select().single();

      // 3. Create receipt
      debugPrint('[OFFLINE] Creating receipt...');
      await client.from('receipts').insert({
        'payment_id': submission['id'],
        'resident_id': invoice['resident_id'],
        'verification_code': verificationCode,
        'receipt_url': 'https://placeholder.com/offline-receipt.png', // Placeholder for offline payment
        'generated_at': now.toIso8601String(),
      });

      // 4. Notify resident
      debugPrint('[OFFLINE] Sending notification...');
      try {
        await createNotification(
          title: 'Payment Recorded',
          message: 'An offline payment of ₦${amount.toStringAsFixed(0)} for "${invoice['purpose']}" has been recorded. Your receipt is now available.',
          userId: invoice['resident_id'] as String,
          type: 'info',
        ).timeout(const Duration(seconds: 5));
        debugPrint('[OFFLINE] Notification sent.');
      } catch (notifErr) {
        debugPrint('[OFFLINE] Notification failed (non-blocking): $notifErr');
      }
    } catch (e) {
      debugPrint('[OFFLINE] ERROR in recordOfflinePayment: $e');
      rethrow;
    }
  }

  /*
  Future<List<Map<String, dynamic>>> getMyInvoices() async {
    final user = client.auth.currentUser;
    if (user == null) return [];
    try {
      final response = await client
          .from('invoices')
          .select('*')
          .eq('resident_id', user.id)
          .order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error fetching my invoices: $e');
      return [];
    }
  }
  */

  Future<List<Map<String, dynamic>>> getAllResidents() async {
    try {
      final response = await client
          .from('profiles')
          .select('id, full_name, role, houses(house_number, streets(name, type))')
          .eq('role', 'resident')
          .eq('is_active', true)
          .order('full_name', ascending: true);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error fetching residents: $e');
      return [];
    }
  }

  Future<void> approvePayment(String submissionId) async {
    final admin = client.auth.currentUser;
    if (admin == null) throw Exception('Not authenticated');

    try {
      debugPrint('[APPROVE] Starting approval for submission: $submissionId');
      
      // 1. Get submission details to create receipt
      final submission = await client
          .from('payment_submissions')
          .select()
          .eq('id', submissionId)
          .single()
          .timeout(const Duration(seconds: 10));

      final verificationCode = generateReceiptVerificationCode();

      // 2. Update submission status
      debugPrint('[APPROVE] Updating submission status...');
      await client.from('payment_submissions').update({
        'status': 'approved',
        'admin_id': admin.id,
        'updated_at': DateTime.now().toIso8601String(),
      }).eq('id', submissionId).timeout(const Duration(seconds: 10));

      // 3. Create receipt
      debugPrint('[APPROVE] Creating receipt...');
      await client.from('receipts').insert({
        'payment_id': submissionId,
        'resident_id': submission['resident_id'],
        'verification_code': verificationCode,
        'receipt_url': submission['proof_url'], // Use proof of payment as receipt image
        'generated_at': DateTime.now().toIso8601String(),
      }).timeout(const Duration(seconds: 10));

      // 4. If linked to an invoice, mark invoice as paid
      if (submission['invoice_id'] != null) {
        debugPrint('[APPROVE] Updating linked invoice...');
        await client.from('invoices').update({
          'status': 'paid',
          'paid_date': DateTime.now().toIso8601String().split('T')[0],
          'updated_at': DateTime.now().toIso8601String(),
        }).eq('id', submission['invoice_id']).timeout(const Duration(seconds: 10));
      }

      // 5. Notify resident
      debugPrint('[APPROVE] Sending notification to resident...');
      try {
        await createNotification(
          title: 'Payment Approved',
          message:
              'Your payment of ₦${submission['amount']} for "${submission['purpose']}" has been verified. Your receipt is now available.',
          userId: submission['resident_id'] as String,
          type: 'info',
        ).timeout(const Duration(seconds: 5));
        debugPrint('[APPROVE] Notification sent.');
      } catch (notifErr) {
        debugPrint('[APPROVE] Notification failed (non-blocking): $notifErr');
        // We don't rethrow here because the payment is already approved and receipt created
      }
    } catch (e) {
      debugPrint('[APPROVE] ERROR during approval process: $e');
      rethrow;
    }
  }

  Future<void> rejectPayment(String submissionId, String reason) async {
    final admin = client.auth.currentUser;
    if (admin == null) throw Exception('Not authenticated');

    final submission = await client
        .from('payment_submissions')
        .select()
        .eq('id', submissionId)
        .single();

    // 1. Update submission status
    await client.from('payment_submissions').update({
      'status': 'rejected',
      'rejection_reason': reason,
      'admin_id': admin.id,
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', submissionId);

    // 2. Notify resident
    debugPrint('[REJECT] Sending notification to resident...');
    try {
      await createNotification(
        title: 'Payment Rejected',
        message: 'Your payment submission for "${submission['purpose']}" was rejected. Reason: $reason',
        userId: submission['resident_id'] as String,
        type: 'alert', // Changed from 'error' to avoid potential DB enum constraints
      ).timeout(const Duration(seconds: 5));
      debugPrint('[REJECT] Notification sent.');
    } catch (notifErr) {
      debugPrint('[REJECT] Notification failed: $notifErr');
      // We don't rethrow here because the payment is already rejected
    }
  }

  Future<void> createProfile(
    Map<String, dynamic> data, {
    String? userId,
    String? email,
  }) async {
    final user = client.auth.currentUser;

    final profileData = {
      'is_active': false, // Default to false (pending)
      'role': 'resident', // Default role if not provided
      'email': email ?? user?.email, // Ensure email is saved with profile
      ...data,
      'created_at': DateTime.now().toIso8601String(),
    };

    // Use passed userId, then authenticated user ID, otherwise generate UUID
    profileData['id'] = userId ?? user?.id ?? _generateUuid();

    await client.from('profiles').upsert(profileData);
  }

  Future<void> updateProfileStatus(String userId, String status) async {
    // Map status 'approved' to is_active: true
    // Map 'rejected' or 'pending' to is_active: false
    final bool isActive = status == 'approved';
    await client
        .from('profiles')
        .update({'is_active': isActive})
        .eq('id', userId);
  }

  Future<void> deleteProfile(String userId) async {
    await client.from('profiles').delete().eq('id', userId);
  }

  Future<List<Map<String, dynamic>>> getPendingProfiles() async {
    try {
      final response = await client
          .from('profiles')
          .select()
          .eq('is_active', false) // Use is_active: false as pending
          .order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error fetching pending profiles: $e');
      return [];
    }
  }

  Stream<List<Map<String, dynamic>>> streamPendingProfiles() {
    return client
        .from('profiles')
        .stream(primaryKey: ['id'])
        .eq('is_active', false)
        .order('created_at', ascending: false);
  }

  // Visitor Methods
  Future<List<Map<String, dynamic>>> getVisitors({String? status}) async {
    final user = client.auth.currentUser;
    if (user == null) return [];

    try {
      var query = client.from('visitors').select().eq('user_id', user.id);
      if (status != null) {
        query = query.eq('status', status);
      }

      var results = List<Map<String, dynamic>>.from(
        await query.order('created_at', ascending: false),
      );

      return results;
    } catch (e) {
      debugPrint('Error fetching visitors: $e');
      return [];
    }
  }

  Future<void> createVisitor(Map<String, dynamic> data) async {
    final user = client.auth.currentUser;
    if (user == null) throw Exception('User not logged in');

    final accessCode = _generateSecureAccessCode();

    await client.from('visitors').insert({
      ...data,
      'user_id': user.id,
      'status': 'pre_approved', // Default status
      'access_code': accessCode,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Stream<List<Map<String, dynamic>>> streamVisitors() {
    final user = client.auth.currentUser;
    if (user == null) return const Stream.empty();

    return client
        .from('visitors')
        .stream(primaryKey: ['id'])
        .eq('user_id', user.id)
        .order('created_at', ascending: false);
  }

  Future<List<Map<String, dynamic>>> getServiceProviders() async {
    try {
      final response = await client
          .from('service_providers')
          .select()
          .eq('is_active', true)
          .order('category', ascending: true);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error fetching service providers: $e');
      return [];
    }
  }

  Future<Map<String, dynamic>?> validateAccessCode(String code) async {
    try {
      final response = await client
          .from('visitors')
          .select(
            '*, profiles(full_name, houses(house_number, streets(name, type)))',
          )
          .eq('access_code', code)
          .maybeSingle();

      if (response == null) return null;

      // Check if status is valid for entry (e.g. pre_approved)
      if (response['status'] != 'pre_approved') {
        throw Exception(
          'Visitor is not in pre-approved state (Status: ${response['status']})',
        );
      }

      return response;
    } catch (e) {
      debugPrint('Error validating access code: $e');
      rethrow;
    }
  }

  // Notification Methods
  Future<void> createNotification({
    required String title,
    required String message,
    String type = 'info',
    String? userId,
  }) async {
    debugPrint('[NOTIF] Creating notification - title: "$title", user: $userId, type: $type');
    
    // Try RPC function first (bypasses RLS via SECURITY DEFINER)
    try {
      await client.rpc('create_notification', params: {
        'p_title': title,
        'p_message': message,
        'p_type': type,
        'p_user_id': userId,
      }).timeout(const Duration(seconds: 5));
      debugPrint('[NOTIF] ✅ Notification created via RPC successfully');
      return;
    } catch (rpcErr) {
      debugPrint('[NOTIF] RPC failed (trying direct insert): $rpcErr');
    }
    
    // Fallback: Direct insert
    try {
      await client.from('notifications').insert({
        'title': title,
        'message': message,
        'type': type,
        'user_id': userId,
        'is_read': false,
        'created_at': DateTime.now().toIso8601String(),
      }).timeout(const Duration(seconds: 5));
      debugPrint('[NOTIF] ✅ Notification created via direct insert');
    } catch (e) {
      debugPrint('[NOTIF] ❌ Direct insert also failed: $e');
    }
  }

  /// Sends a notification to all residents matching [targetAudience].
  /// If 'All Residents', notifies every active resident.
  /// Otherwise treats the audience as a street name.
  Future<void> notifyResidentsByAudience({
    required String title,
    required String message,
    required String targetAudience,
    String type = 'info',
  }) async {
    try {
      List<Map<String, dynamic>> residents;

      if (targetAudience == 'All Residents') {
        residents = List<Map<String, dynamic>>.from(
          await client
              .from('profiles')
              .select('id')
              .eq('role', 'resident'),
        );
      } else {
        residents = List<Map<String, dynamic>>.from(
          await client
              .from('profiles')
              .select('id, houses!inner(streets!inner(name))')
              .eq('role', 'resident')
              .eq('houses.streets.name', targetAudience),
        );
      }

      if (residents.isEmpty) {
        debugPrint('[NOTIF] No residents found for audience: $targetAudience');
        return;
      }

      final now = DateTime.now().toIso8601String();
      final notifications = residents.map((r) => {
        'title': title,
        'message': message,
        'type': type,
        'user_id': r['id'],
        'is_read': false,
        'created_at': now,
      }).toList();

      await client.from('notifications').insert(notifications);
      debugPrint('[NOTIF] Sent $type notification to ${residents.length} residents');
    } catch (e) {
      debugPrint('Error sending bulk notifications: $e');
    }
  }

  /// Sends a notification to all users matching any of the specified [roles].
  Future<void> notifyUsersByRoles({
    required List<String> roles,
    required String title,
    required String message,
    String type = 'info',
  }) async {
    try {
      debugPrint('[NOTIF] Sending role-based notification to: $roles');
      
      final users = List<Map<String, dynamic>>.from(
        await client
            .from('profiles')
            .select('id')
            .inFilter('role', roles)
            .eq('is_active', true),
      );

      if (users.isEmpty) {
        debugPrint('[NOTIF] No active users found for roles: $roles');
        return;
      }

      final now = DateTime.now().toIso8601String();
      final notifications = users.map((u) => {
        'title': title,
        'message': message,
        'type': type,
        'user_id': u['id'],
        'is_read': false,
        'created_at': now,
      }).toList();

      await client.from('notifications').insert(notifications);
      debugPrint('[NOTIF] Sent $type notification to ${users.length} users with roles: $roles');
    } catch (e) {
      debugPrint('Error sending role-based notifications: $e');
    }
  }

  Stream<List<Map<String, dynamic>>> streamNotifications() {
    final user = client.auth.currentUser;
    if (user == null) return const Stream.empty();

    return client
        .from('notifications')
        .stream(primaryKey: ['id'])
        .eq('user_id', user.id)
        .order('created_at', ascending: false);
  }

  Stream<int> streamUnreadNotificationsCount() {
    final user = client.auth.currentUser;
    if (user == null) return Stream.value(0);

    return client
        .from('notifications')
        .stream(primaryKey: ['id'])
        .eq('user_id', user.id)
        .order('created_at')
        .map((data) => data.where((n) => n['is_read'] == false).length);
  }

  Stream<List<Map<String, dynamic>>> streamActivityLogs() {
    final user = client.auth.currentUser;
    if (user == null) return const Stream.empty();

    return client
        .from('activity_logs')
        .stream(primaryKey: ['id'])
        .eq('user_id', user.id)
        .order('created_at', ascending: false)
        .limit(10);
  }

  // Security Dashboard Methods
  Future<Map<String, dynamic>> getSecurityStats() async {
    try {
      final guardsResponse = await client
          .from('profiles')
          .select('id')
          .eq('role', 'security_guard')
          .eq('is_active', true)
          .count(CountOption.exact);
      final guardsOnDuty = guardsResponse.count;

      // 2. Active Patrols
      final activePatrolsResponse = await client
          .from('patrols')
          .select('id')
          .eq('status', 'in_progress')
          .count(CountOption.exact);
      final activePatrols = activePatrolsResponse.count;

      // 3. Incidents Today
      final today = DateTime.now();
      final startOfDay = DateTime(today.year, today.month, today.day);
      final incidentsTodayResponse = await client
          .from('incidents')
          .select('id')
          .gte('created_at', startOfDay.toIso8601String())
          .count(CountOption.exact);
      final incidentsToday = incidentsTodayResponse.count;

      // 4. Open Incidents
      final openIncidentsResponse = await client
          .from('incidents')
          .select('id')
          .neq('status', 'resolved')
          .neq('status', 'closed')
          .count(CountOption.exact);
      final openIncidents = openIncidentsResponse.count;

      return {
        'guards_on_duty': guardsOnDuty,
        'total_guards': guardsOnDuty,
        'active_patrols': activePatrols,
        'incidents_today': incidentsToday,
        'incidents_open': openIncidents,
      };
    } catch (e) {
      debugPrint('Error fetching security stats: $e');
      return {
        'guards_on_duty': 0,
        'total_guards': 0,
        'active_patrols': 0,
        'incidents_today': 0,
        'incidents_open': 0,
      };
    }
  }

  Future<Map<String, dynamic>?> getCurrentPatrol(String guardId) async {
    try {
      final response = await client
          .from('patrols')
          .select()
          .eq('guard_id', guardId)
          .eq('status', 'in_progress')
          .maybeSingle();
      return response;
    } catch (e) {
      debugPrint('Error fetching current patrol: $e');
      return null;
    }
  }

  Future<void> startPatrol() async {
    final user = client.auth.currentUser;
    if (user == null) return;

    try {
      await client.from('patrols').insert({
        'guard_id': user.id,
        'status': 'in_progress',
        'started_at': DateTime.now().toIso8601String(),
      });
    } catch (e) {
      debugPrint('Error starting patrol: $e');
    }
  }

  Future<void> endPatrol(String patrolId) async {
    try {
      await client.from('patrols').update({
        'status': 'completed',
        'completed_at': DateTime.now().toIso8601String(),
      }).eq('id', patrolId);
    } catch (e) {
      debugPrint('Error ending patrol: $e');
      throw Exception('Failed to end patrol: $e');
    }
  }

  Future<void> markCheckpointComplete(String checkpointId) async {
    try {
      await client.from('checkpoints').update({
        'last_check': DateTime.now().toIso8601String(),
        'status': 'secure',
      }).eq('id', checkpointId);
    } catch (e) {
      debugPrint('Error marking checkpoint complete: $e');
    }
  }

  Future<List<Map<String, dynamic>>> getCheckpoints() async {
    try {
      final response = await client
          .from('checkpoints')
          .select()
          .order('name', ascending: true);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error fetching checkpoints: $e');
      return [];
    }
  }

  /// Updates the current user's GPS location (for guards)
  Future<void> updateLocation(double latitude, double longitude) async {
    final user = client.auth.currentUser;
    if (user == null) return;

    try {
      await client.from('profiles').update({
        'latitude': latitude,
        'longitude': longitude,
        'last_seen_at': DateTime.now().toUtc().toIso8601String(),
      }).eq('id', user.id);
    } catch (e) {
      debugPrint('Error updating location: $e');
    }
  }

  /// Streams real-time locations of all active guards
  Stream<List<Map<String, dynamic>>> streamGuardLocations() {
    return client
        .from('profiles')
        .stream(primaryKey: ['id'])
        .eq('role', 'security_guard');
  }

  // Guard Dashboard Specific Methods
  Future<Map<String, dynamic>> getGuardStats(String userId) async {
    try {
      // 1. Visitors Today (Assigned to this guard? Or just total check-ins handled?)
      // For now, let's count visitors created/handled today
      final today = DateTime.now();
      final startOfDay = DateTime(today.year, today.month, today.day);

      // Count visitors processed today (check-in/out)
      // Assuming 'updated_at' or 'entry_time' is tracked.
      // For simplicity, let's count visitors *created* today for now
      final visitorsResponse = await client
          .from('visitors')
          .select('id')
          .gte('created_at', startOfDay.toIso8601String())
          .count(CountOption.exact);

      // 2. Open Incidents (assigned to user?)
      // For now, count all open incidents (guard sees all)
      final incidentsResponse = await client
          .from('incidents')
          .select('id')
          .neq('status', 'resolved')
          .neq('status', 'closed')
          .count(CountOption.exact);

      // 3. Alerts (Panic buttons triggered today)
      final alertsResponse = await client
          .from('emergency_alerts')
          .select('id')
          .gte('created_at', startOfDay.toIso8601String())
          .count(CountOption.exact);

      return {
        'visitors': visitorsResponse.count,
        'incidents': incidentsResponse.count,
        'alerts': alertsResponse.count,
      };
    } catch (e) {
      debugPrint('Error fetching guard stats: $e');
      return {'visitors': 0, 'incidents': 0, 'alerts': 0};
    }
  }

/*
  Future<Map<String, dynamic>?> getCurrentPatrol(String userId) async {
...
  }
*/

  // Incident Methods
  Future<List<Map<String, dynamic>>> getIncidents() async {
    try {
      final response = await client
          .from('incidents')
          .select('*, profiles:reported_by(full_name, email)')
          .order('created_at', ascending: false);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error fetching incidents: $e');
      return [];
    }
  }

  Future<void> createIncident(Map<String, dynamic> data) async {
    final user = client.auth.currentUser;
    if (user == null) throw Exception('User not logged in');

    await client.from('incidents').insert({
      ...data,
      'reported_by': user.id,
    });
  }

  // Attendance Methods

  Future<Map<String, dynamic>?> getActiveAttendanceLog(String userId) async {
    try {
      final response = await client
          .from('attendance_logs')
          .select()
          .eq('user_id', userId)
          .eq('status', 'active')
          .maybeSingle();
      return response;
    } catch (e) {
      debugPrint('Error fetching active attendance log: $e');
      return null;
    }
  }

  Future<void> clockIn() async {
    final user = client.auth.currentUser;
    if (user == null) throw Exception('Not authenticated');

    await client.from('attendance_logs').insert({
      'user_id': user.id,
      'clock_in': DateTime.now().toIso8601String(),
      'status': 'active',
    });
  }

  Future<void> clockOut(String logId) async {
    await client.from('attendance_logs').update({
      'clock_out': DateTime.now().toIso8601String(),
      'status': 'completed',
    }).eq('id', logId);
  }

  Future<List<Map<String, dynamic>>> getAttendanceLogs() async {
    try {
      final response = await client
          .from('attendance_logs')
          .select('*, profiles(full_name)')
          .order('clock_in', ascending: false);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error fetching attendance logs: $e');
      return [];
    }
  }

  // Emergency Contact Methods
  Future<List<Map<String, dynamic>>> getEmergencyContacts() async {
    final user = client.auth.currentUser;
    if (user == null) return [];

    try {
      final response = await client
          .from('emergency_contacts')
          .select()
          .eq('user_id', user.id)
          .order('is_primary', ascending: false)
          .order('name', ascending: true);
      return List<Map<String, dynamic>>.from(response);
    } catch (e) {
      debugPrint('Error fetching emergency contacts: $e');
      return [];
    }
  }

  Future<void> addEmergencyContact(Map<String, dynamic> data) async {
    final user = client.auth.currentUser;
    if (user == null) throw Exception('Not authenticated');

    await client.from('emergency_contacts').insert({
      ...data,
      'user_id': user.id,
    });
  }

  Future<void> updateEmergencyContact(String id, Map<String, dynamic> data) async {
    await client
        .from('emergency_contacts')
        .update(data)
        .eq('id', id);
  }

  Future<void> deleteEmergencyContact(String id) async {
    await client.from('emergency_contacts').delete().eq('id', id);
  }

  // Maintenance Management Methods
  Future<void> updateMaintenanceRequestStatus(String requestId, String status) async {
    // Get the request details first to notify the resident
    final request = await client
        .from('maintenance_requests')
        .select('user_id, title')
        .eq('id', requestId)
        .maybeSingle();

    await client
        .from('maintenance_requests')
        .update({'status': status})
        .eq('id', requestId);

    // Notify the resident about the status change
    if (request != null && request['user_id'] != null) {
      final statusLabel = status.replaceAll('_', ' ');
      await createNotification(
        title: 'Maintenance Update',
        message: 'Your request "${request['title'] ?? 'Maintenance'}" has been updated to: $statusLabel.',
        userId: request['user_id'] as String,
        type: 'info',
      );
    }
  }

  Future<void> assignMaintenanceRequest(String requestId, String assignedTo) async {
    final response = await client
        .from('maintenance_requests')
        .update({
          'assigned_to': assignedTo,
          'status': 'assigned',
        })
        .eq('id', requestId)
        .select();
        
    if (response.isEmpty) {
      throw Exception('No maintenance request found with ID: $requestId');
    }
  }

  Future<void> updateMaintenanceRequest(String requestId, Map<String, dynamic> data) async {
    await client
        .from('maintenance_requests')
        .update(data)
        .eq('id', requestId);
  }

  Future<int> countRecipients(String audience) async {
    try {
      if (audience == 'All Residents') {
        final response = await client
            .from('profiles')
            .select('id')
            .eq('role', 'resident')
            .count(CountOption.exact);
        return response.count;
      } else {
        // Assume audience is a street name
        final response = await client
            .from('profiles')
            .select('id, houses!inner(streets!inner(name))')
            .eq('role', 'resident')
            .eq('houses.streets.name', audience)
            .count(CountOption.exact);
        return response.count;
      }
    } catch (e) {
      debugPrint('Error counting recipients: $e');
      return 0;
    }
  }

  /// Unified dashboard feed: latest 5 events across residents, payments, and tasks.
  Future<List<Map<String, dynamic>>> getRecentActivityFeed() async {
    List<Map<String, dynamic>> activities = [];

    try {
      // 1. New Residents (top 2)
      try {
        final residents = await client
            .from('profiles')
            .select('full_name, created_at, houses(house_number)')
            .eq('role', 'resident')
            .eq('is_active', true)
            .order('created_at', ascending: false)
            .limit(2);
        
        for (var r in residents) {
          final house = r['houses'] != null ? 'Unit ${r['houses']['house_number']}' : 'New Resident';
          activities.add({
            'type': 'resident_joined',
            'title': 'New resident moved in',
            'subtitle': '$house • ${r['full_name']}',
            'created_at': DateTime.parse(r['created_at']),
          });
        }
      } catch (e) {
        debugPrint('DashboardFeed Error (residents): $e');
      }

      // 2. Recent Payment Submissions (top 2)
      try {
        final payments = await client
            .from('payment_submissions')
            .select('amount, purpose, created_at, house_address')
            .order('created_at', ascending: false)
            .limit(2);

        for (var p in payments) {
          final amount = (p['amount'] as num).toDouble();
          final formattedAmount = '₦${(amount / 1000).toStringAsFixed(0)}k';
          activities.add({
            'type': 'payment_received',
            'title': 'Payment received',
            'subtitle': '$formattedAmount for ${p['purpose']} • ${p['house_address'] ?? "N/A"}',
            'created_at': DateTime.parse(p['created_at']),
          });
        }
      } catch (e) {
        debugPrint('DashboardFeed Error (payments): $e');
      }

      // 3. Maintenance Requests (top 2)
      try {
        final maintenance = await client
            .from('maintenance_requests')
            .select('title, created_at, house_address')
            .order('created_at', ascending: false)
            .limit(2);
        
        for (var m in maintenance) {
          activities.add({
            'type': 'maintenance_request',
            'title': 'Maintenance request',
            'subtitle': '${m['title']} • ${m['house_address'] ?? "N/A"}',
            'created_at': DateTime.parse(m['created_at']),
          });
        }
      } catch (e) {
        debugPrint('DashboardFeed Error (maintenance): $e');
      }

      // 4. Incidents (top 2)
      try {
        final incidents = await client
            .from('incidents')
            .select('title, created_at, location_desc')
            .order('created_at', ascending: false)
            .limit(2);

        for (var i in incidents) {
          activities.add({
            'type': 'incident_reported',
            'title': 'Incident reported',
            'subtitle': '${i['title']} • ${i['location_desc'] ?? "Security Hub"}',
            'created_at': DateTime.parse(i['created_at']),
          });
        }
      } catch (e) {
        debugPrint('DashboardFeed Error (incidents): $e');
      }

      // Sort all by date descending and take top 5
      activities.sort((a, b) => (b['created_at'] as DateTime).compareTo(a['created_at'] as DateTime));
      
      return activities.take(5).toList();
    } catch (e) {
      debugPrint('Global DashboardFeed Error: $e');
      return [];
    }
  }
}
