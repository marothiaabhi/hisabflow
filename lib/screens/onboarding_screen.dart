import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../state/app_store.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _nameCtrl = TextEditingController();
  final _ownerCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _gstCtrl = TextEditingController();
  final _panCtrl = TextEditingController();
  final _upiCtrl = TextEditingController();
  final _prefixCtrl = TextEditingController(text: 'INV');
  String _state = 'Karnataka (29)';

  @override
  void dispose() {
    _nameCtrl.dispose();
    _ownerCtrl.dispose();
    _phoneCtrl.dispose();
    _gstCtrl.dispose();
    _panCtrl.dispose();
    _upiCtrl.dispose();
    _prefixCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final s = store.s;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [AppColors.primary, AppColors.primaryDark],
                          ),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: const Icon(Icons.receipt_long_rounded,
                            color: Colors.white, size: 24),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${s.appName} v${AppStore.appVersion}',
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              s.t('100% Offline • Zero Ads • Clean Start',
                                  '100% ऑफ़लाइन • कोई विज्ञापन नहीं • नया डेटा'),
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.success,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      LanguageTogglePill(store: store),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.t('Quick Business Setup',
                                'अपनी फ़र्म का त्वरित सेटअप'),
                            style: const TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            s.t(
                              'All data stays privately on your phone — no internet required.',
                              'आपका सारा डेटा आपके फ़ोन में सुरक्षित रहता है — इंटरनेट ज़रूरी नहीं।',
                            ),
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextField(
                            controller: _nameCtrl,
                            decoration: InputDecoration(
                              labelText: s.t(
                                  'Business / Firm Name *', 'फ़र्म / बिज़नेस नाम *'),
                              hintText: 'e.g. Sharma IT Solutions',
                              prefixIcon: const Icon(Icons.business_outlined, size: 19),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _ownerCtrl,
                                  decoration: InputDecoration(
                                    labelText: s.t('Owner Name', 'मालिक का नाम'),
                                    isDense: true,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  controller: _phoneCtrl,
                                  keyboardType: TextInputType.phone,
                                  decoration: InputDecoration(
                                    labelText: s.t('Phone', 'फ़ोन'),
                                    isDense: true,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _gstCtrl,
                            textCapitalization: TextCapitalization.characters,
                            decoration: InputDecoration(
                              labelText: s.t('GSTIN (Optional — auto-fills State & PAN)',
                                  'GSTIN (वैकल्पिक — राज्य व PAN अपने-आप भरेगा)'),
                              isDense: true,
                            ),
                            onChanged: (v) {
                              final st = GstHelper.stateFromGstin(v);
                              final pan = GstHelper.panFromGstin(v);
                              setState(() {
                                if (st != null) _state = st;
                                if (pan != null) _panCtrl.text = pan;
                              });
                            },
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _panCtrl,
                                  textCapitalization:
                                      TextCapitalization.characters,
                                  decoration: const InputDecoration(
                                    labelText: 'PAN',
                                    isDense: true,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  controller: _prefixCtrl,
                                  textCapitalization:
                                      TextCapitalization.characters,
                                  decoration: InputDecoration(
                                    labelText:
                                        s.t('Bill Prefix', 'बिल प्रीफ़िक्स'),
                                    isDense: true,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          DropdownButtonFormField<String>(
                            initialValue: _state,
                            isExpanded: true,
                            decoration: InputDecoration(
                              labelText: s.t('Business State', 'बिज़नेस राज्य'),
                              isDense: true,
                            ),
                            items: indianStates
                                .map((st) => DropdownMenuItem(
                                      value: st,
                                      child: Text(st),
                                    ))
                                .toList(),
                            onChanged: (v) {
                              if (v != null) setState(() => _state = v);
                            },
                          ),
                          const SizedBox(height: 10),
                          TextField(
                            controller: _upiCtrl,
                            decoration: InputDecoration(
                              labelText: s.t('UPI ID for Invoice QR (Optional)',
                                  'बिल QR के लिए UPI ID (वैकल्पिक)'),
                              hintText: 'name@bank',
                              prefixIcon: const Icon(Icons.qr_code_2_rounded, size: 19),
                              isDense: true,
                            ),
                          ),
                          const SizedBox(height: 18),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: () => _finish(store, skip: false),
                              icon: const Icon(Icons.arrow_forward_rounded,
                                  size: 18),
                              label: Text(
                                  s.t('Start Billing Offline', 'ऑफ़लाइन बिलिंग शुरू करें')),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Center(
                            child: TextButton(
                              onPressed: () => _finish(store, skip: true),
                              child: Text(
                                s.t('Skip for now (set up later)',
                                    'अभी छोड़ें (बाद में सेट करें)'),
                                style: const TextStyle(
                                    fontSize: 12.5,
                                    color: AppColors.textSecondary),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _finish(AppStore store, {required bool skip}) {
    if (skip) {
      store.completeOnboarding();
      return;
    }
    final name = _nameCtrl.text.trim();
    final p = store.profile;
    store.completeOnboarding(
      updatedProfile: BusinessProfile(
        name: name.isEmpty ? 'My Business' : name,
        tagline: p.tagline,
        ownerName: _ownerCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
        email: p.email,
        website: p.website,
        address: p.address,
        state: _state,
        gstin: _gstCtrl.text.trim().toUpperCase(),
        pan: _panCtrl.text.trim().toUpperCase(),
        lutNumber: p.lutNumber,
        upiId: _upiCtrl.text.trim(),
        bankName: p.bankName,
        accountNumber: p.accountNumber,
        ifscCode: p.ifscCode,
        bankBranch: p.bankBranch,
        invoicePrefix: _prefixCtrl.text.trim().isEmpty
            ? 'INV'
            : _prefixCtrl.text.trim().toUpperCase(),
        financialYear: p.financialYear,
        defaultTerms: p.defaultTerms,
        signatoryName: _ownerCtrl.text.trim().isEmpty
            ? 'Authorized Signatory'
            : _ownerCtrl.text.trim(),
        defaultTheme: p.defaultTheme,
      ),
    );
  }
}
