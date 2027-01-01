import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/app_store.dart';
import '../theme/app_theme.dart';

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppStore>().s;
    return Scaffold(
      appBar: AppBar(
        title: Text(s.t('Privacy & Play Protect', 'प्राइवेसी और सुरक्षा')),
      ),
      body: ListView(
        padding: const EdgeInsets.all(14),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.successLight,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.successBorder),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.verified_user_rounded,
                    color: AppColors.success, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.t('100% Offline • Zero Tracking',
                            '100% ऑफ़लाइन • कोई ट्रैकिंग नहीं'),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.success,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        s.t(
                          'KoraBill v${AppStore.appVersion} (com.korabill.app) is engineered for Google Play Store & Play Protect compliance with zero risky permissions.',
                          'कोराबिल v${AppStore.appVersion} (com.korabill.app) को Google Play Store और Play Protect के सुरक्षा नियमों के अनुसार बिना किसी रिस्की परमिशन के बनाया गया है।',
                        ),
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _policyCard(
            icon: Icons.wifi_off_rounded,
            title: s.t('No INTERNET Permission', 'इंटरनेट परमिशन नहीं'),
            body: s.t(
              'KoraBill does not request Android INTERNET access. Your invoices, client lists, bank details, and business ledgers never leave your device.',
              'कोराबिल इंटरनेट परमिशन नहीं माँगता। आपके बिल, क्लाइंट, बैंक डिटेल और खाते कभी आपके फ़ोन से बाहर नहीं जाते।',
            ),
          ),
          _policyCard(
            icon: Icons.folder_special_outlined,
            title: s.t('Play-Safe Storage Access', 'सुरक्षित स्टोरेज एक्सेस'),
            body: s.t(
              'Backups stay inside app-managed scoped storage, and importing backups uses Android\'s native Storage Access Framework (SAF) picker. Zero broad storage permissions are requested.',
              'बैकअप सुरक्षित ऐप स्टोरेज में सेव होते हैं और रीस्टोर के लिए Android का सुरक्षित फ़ाइल पिकर (SAF) उपयोग होता है।',
            ),
          ),
          _policyCard(
            icon: Icons.contacts_outlined,
            title: s.t('On-Device Contacts Sync (READ_CONTACTS)',
                'फ़ोन में ही कॉन्टैक्ट्स सिंक (READ_CONTACTS)'),
            body: s.t(
              'KoraBill asks read-only Contacts access (with Prominent Disclosure) solely to import your contacts into Parties for 1-tap Invoice & Quotation creation. Contacts NEVER leave your device.',
              'कोराबिल केवल पार्टीज़ में नाम जोड़ने और 1-टैप बिल/कोटेशन बनाने के लिए read-only कॉन्टैक्ट्स अनुमति माँगता है। कॉन्टैक्ट्स कभी आपके फ़ोन से बाहर नहीं जाते।',
            ),
          ),
          _policyCard(
            icon: Icons.shield_outlined,
            title: s.t('Google Play Data Safety', 'Google Play डेटा सुरक्षा'),
            body: s.t(
              '• Data Uploaded / Shared: None (NO INTERNET permission)\n• Contacts: Read-only, on-device only, optional\n• Ads / Analytics SDKs: None\n• SMS / Call Log / Location / Camera: Not requested\n• Release Build: R8-shrunk, signed with dedicated upload key',
              '• अपलोड / शेयर डेटा: कोई नहीं (इंटरनेट परमिशन नहीं)\n• कॉन्टैक्ट्स: केवल फ़ोन में, वैकल्पिक, read-only\n• विज्ञापन / ट्रैकर: कोई नहीं\n• SMS / कॉल लॉग / लोकेशन / कैमरा: नहीं माँगे जाते\n• रिलीज़ बिल्ड: R8 ऑप्टिमाइज़्ड व रिलीज़-साइन्ड',
            ),
          ),
          _policyCard(
            icon: Icons.delete_sweep_outlined,
            title: s.t('Full User Control & Deletion', 'डेटा पर आपका पूरा नियंत्रण'),
            body: s.t(
              'You can export a JSON backup, move it to another phone, or permanently erase all records anytime via Settings → Reset All Data.',
              'आप कभी भी JSON बैकअप ले सकते हैं, दूसरे फ़ोन में रीस्टोर कर सकते हैं या सेटिंग्स से पूरा डेटा स्थायी रूप से हटा सकते हैं।',
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _policyCard({
    required IconData icon,
    required String title,
    required String body,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: AppColors.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              body,
              style: const TextStyle(
                fontSize: 12.2,
                color: AppColors.textSecondary,
                height: 1.45,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
