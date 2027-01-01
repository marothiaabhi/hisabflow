import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:uuid/uuid.dart';
import '../models/models.dart';
import '../state/app_store.dart';
import '../theme/app_theme.dart';

class ContactSyncResult {
  final bool granted;
  final bool permanentlyDenied;
  final int totalRead;
  final int newlyAdded;
  final int skippedDuplicates;

  const ContactSyncResult({
    required this.granted,
    this.permanentlyDenied = false,
    this.totalRead = 0,
    this.newlyAdded = 0,
    this.skippedDuplicates = 0,
  });
}

/// Play-Store compliant, 100% offline phone Contacts -> Parties sync service.
/// Always presents Google Play's required Prominent Disclosure before calling
/// the OS runtime READ_CONTACTS permission prompt.
class ContactsService {
  static const _uuid = Uuid();

  /// Normalizes phone strings to compare duplicates reliably across +91 / spaces / dashes.
  static String normalizePhone(String raw) {
    final digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.length > 10) {
      return digits.substring(digits.length - 10);
    }
    return digits;
  }

  /// Checks if READ_CONTACTS is already granted and imports any newly added contacts.
  static Future<ContactSyncResult> syncIfAlreadyGranted(AppStore store) async {
    if (kIsWeb) return const ContactSyncResult(granted: false);
    try {
      final has = await FlutterContacts.permissions.has(PermissionType.read);
      if (!has) return const ContactSyncResult(granted: false);
      return await _fetchAndImport(store);
    } catch (_) {
      return const ContactSyncResult(granted: false);
    }
  }

  /// Requests READ_CONTACTS (after user saw disclosure) and imports all contacts into Parties.
  static Future<ContactSyncResult> requestAndSync(AppStore store) async {
    if (kIsWeb) return const ContactSyncResult(granted: false);
    try {
      final status =
          await FlutterContacts.permissions.request(PermissionType.read);
      if (status != PermissionStatus.granted &&
          status != PermissionStatus.limited) {
        return ContactSyncResult(
          granted: false,
          permanentlyDenied: status == PermissionStatus.permanentlyDenied,
        );
      }
      return await _fetchAndImport(store);
    } catch (_) {
      return const ContactSyncResult(granted: false);
    }
  }

  static Future<ContactSyncResult> _fetchAndImport(AppStore store) async {
    final contacts = await FlutterContacts.getAll(
      properties: const {
        ContactProperty.name,
        ContactProperty.phone,
        ContactProperty.email,
        ContactProperty.organization,
      },
    );

    final incoming = <Party>[];
    for (final c in contacts) {
      final display = (c.displayName ?? '').trim();
      final org = c.organizations.isNotEmpty
          ? (c.organizations.first.name ?? '').trim()
          : '';
      final phone =
          c.phones.isNotEmpty ? c.phones.first.number.trim() : '';
      final email =
          c.emails.isNotEmpty ? c.emails.first.address.trim() : '';

      final name = display.isNotEmpty ? display : org;
      if (name.isEmpty && phone.isEmpty) continue;

      incoming.add(
        Party(
          id: _uuid.v4(),
          name: name.isNotEmpty ? name : phone,
          contactPerson: (org.isNotEmpty && org != name) ? name : '',
          type: PartyType.customer,
          phone: phone,
          email: email,
          state: store.profile.state,
          paymentTermDays: 15,
        ),
      );
    }

    final added = store.importPartiesBatch(incoming);
    return ContactSyncResult(
      granted: true,
      totalRead: incoming.length,
      newlyAdded: added,
      skippedDuplicates: incoming.length - added,
    );
  }

  /// Displays Google Play required Prominent Disclosure before requesting READ_CONTACTS.
  static Future<void> showDisclosureAndSync(
    BuildContext context,
    AppStore store, {
    bool markPromptShown = false,
  }) async {
    final s = store.s;
    final proceed = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => AlertDialog(
        icon: Container(
          padding: const EdgeInsets.all(10),
          decoration: const BoxDecoration(
            color: AppColors.primaryLight,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.contacts_rounded,
            color: AppColors.primary,
            size: 28,
          ),
        ),
        title: Text(
          s.t('Sync Phone Contacts to Parties?',
              'फ़ोन कॉन्टैक्ट्स को पार्टीज़ में जोड़ें?'),
          textAlign: TextAlign.center,
        ),
        content: Text(
          s.t(
            'KoraBill requests read-only access to your phone Contacts ONLY on this device so you can pick any contact directly to create a Bill, Invoice, or Quotation.\n\n• 100% Offline: ZERO internet permission\n• Contacts are NEVER uploaded or shared\n• Duplicate numbers are skipped automatically',
            'कोराबिल केवल आपके फ़ोन में ही कॉन्टैक्ट्स पढ़ने की अनुमति माँगता है ताकि सभी नाम पार्टीज़ लिस्ट में आ जाएँ और आप 1 टैप में बिल, इनवॉइस या कोटेशन बना सकें।\n\n• 100% ऑफ़लाइन: कोई इंटरनेट परमिशन नहीं\n• कॉन्टैक्ट्स कभी अपलोड या शेयर नहीं होते\n• डुप्लिकेट नंबर अपने-आप स्किप हो जाते हैं',
          ),
          style: const TextStyle(
            fontSize: 13,
            color: AppColors.textSecondary,
            height: 1.45,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(s.t('Not Now', 'अभी नहीं')),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.sync_rounded, size: 17),
            label: Text(s.t('Allow & Sync', 'अनुमति दें व जोड़ें')),
          ),
        ],
      ),
    );

    if (markPromptShown) {
      store.markContactsPromptShown();
    }
    if (proceed != true || !context.mounted) return;

    final result = await requestAndSync(store);
    if (!context.mounted) return;

    if (!result.granted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.permanentlyDenied
                ? s.t(
                    'Contacts permission denied. Enable it from App Settings to sync.',
                    'कॉन्टैक्ट्स परमिशन बंद है। ऐप सेटिंग्स से चालू करें।',
                  )
                : s.t(
                    'Contacts sync skipped. You can sync anytime from Parties.',
                    'कॉन्टैक्ट्स सिंक रद्द किया गया। आप कभी भी पार्टीज़ से सिंक कर सकते हैं।',
                  ),
          ),
          action: result.permanentlyDenied
              ? SnackBarAction(
                  label: s.t('Settings', 'सेटिंग्स'),
                  onPressed: () => FlutterContacts.permissions.openSettings(),
                )
              : null,
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          s.t(
            'Synced ${result.newlyAdded} contacts into Parties (${result.skippedDuplicates} duplicates skipped).',
            '${result.newlyAdded} कॉन्टैक्ट्स पार्टीज़ में जुड़ गए (${result.skippedDuplicates} पहले से मौजूद थे)।',
          ),
        ),
      ),
    );
  }
}
