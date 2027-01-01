import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/backup_service.dart';
import '../services/contacts_service.dart';
import '../state/app_store.dart';
import '../theme/app_theme.dart';
import 'dashboard_screen.dart';
import 'invoices_screen.dart';
import 'items_screen.dart';
import 'more_screen.dart';
import 'onboarding_screen.dart';
import 'parties_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  int _index = 0;
  final _pinController = TextEditingController();
  String? _pinError;
  Timer? _midnightTimer;
  bool _contactsPromptTriggered = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scheduleMidnightBackup();
  }

  void _maybePromptContacts(AppStore store) {
    if (kIsWeb || _contactsPromptTriggered) return;
    if (!store.loaded || !store.isOnboarded || !store.pinUnlocked) return;
    _contactsPromptTriggered = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      if (!store.contactsPromptShown) {
        await ContactsService.showDisclosureAndSync(
          context,
          store,
          markPromptShown: true,
        );
      } else {
        await ContactsService.syncIfAlreadyGranted(store);
      }
    });
  }

  void _scheduleMidnightBackup() {
    _midnightTimer?.cancel();
    final wait = BackupService.nextMidnightDuration() +
        const Duration(seconds: 3);
    _midnightTimer = Timer(wait, () async {
      if (!mounted) return;
      final store = context.read<AppStore>();
      if (store.isOnboarded && store.autoBackupEnabled) {
        await store.runAutoBackupIfDue();
      }
      _scheduleMidnightBackup();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      final store = context.read<AppStore>();
      if (store.isOnboarded && store.autoBackupEnabled) {
        store.runAutoBackupIfDue();
      }
      _scheduleMidnightBackup();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _midnightTimer?.cancel();
    _pinController.dispose();
    super.dispose();
  }

  void _switchTab(int i) => setState(() => _index = i);

  @override
  Widget build(BuildContext context) {
    final store = context.watch<AppStore>();
    final s = store.s;

    if (!store.loaded) {
      return const Scaffold(
        backgroundColor: AppColors.background,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (!store.isOnboarded) {
      return const OnboardingScreen();
    }

    if (!store.pinUnlocked) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 360),
            margin: const EdgeInsets.all(24),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.lock_rounded,
                      size: 30, color: AppColors.primary),
                ),
                const SizedBox(height: 14),
                Text(
                  s.appName,
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                Text(
                  s.t('Enter your 4-digit PIN to unlock',
                      'अनलॉक करने के लिए 4-अंकों का पिन डालें'),
                  style: const TextStyle(
                      fontSize: 13, color: AppColors.textSecondary),
                ),
                const SizedBox(height: 18),
                TextField(
                  controller: _pinController,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  maxLength: 4,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 22,
                    letterSpacing: 10,
                    fontWeight: FontWeight.w700,
                  ),
                  decoration: InputDecoration(
                    counterText: '',
                    hintText: '••••',
                    errorText: _pinError,
                  ),
                  onSubmitted: (_) => _tryUnlock(store),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => _tryUnlock(store),
                    child: Text(s.t('Unlock', 'अनलॉक करें')),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    _maybePromptContacts(store);

    final screens = [
      DashboardScreen(onNavigateTab: _switchTab),
      const InvoicesScreen(),
      const PartiesScreen(),
      const ItemsScreen(),
      const MoreScreen(),
    ];

    final wide = MediaQuery.sizeOf(context).width >= 860;

    if (wide) {
      return Scaffold(
        body: Row(
          children: [
            NavigationRail(
              backgroundColor: AppColors.surface,
              selectedIndex: _index,
              onDestinationSelected: _switchTab,
              labelType: NavigationRailLabelType.all,
              leading: Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppColors.primary, AppColors.primaryDark],
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.receipt_long_rounded,
                          color: Colors.white, size: 22),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      s.appName,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ],
                ),
              ),
              destinations: [
                NavigationRailDestination(
                  icon: const Icon(Icons.dashboard_outlined),
                  selectedIcon: const Icon(Icons.dashboard_rounded),
                  label: Text(s.navDashboard),
                ),
                NavigationRailDestination(
                  icon: const Icon(Icons.receipt_long_outlined),
                  selectedIcon: const Icon(Icons.receipt_long_rounded),
                  label: Text(s.navBills),
                ),
                NavigationRailDestination(
                  icon: const Icon(Icons.people_outline_rounded),
                  selectedIcon: const Icon(Icons.people_rounded),
                  label: Text(s.navParties),
                ),
                NavigationRailDestination(
                  icon: const Icon(Icons.layers_outlined),
                  selectedIcon: const Icon(Icons.layers_rounded),
                  label: Text(s.navItems),
                ),
                NavigationRailDestination(
                  icon: const Icon(Icons.grid_view_outlined),
                  selectedIcon: const Icon(Icons.grid_view_rounded),
                  label: Text(s.navMore),
                ),
              ],
            ),
            const VerticalDivider(width: 1),
            Expanded(
              child: IndexedStack(index: _index, children: screens),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      body: IndexedStack(index: _index, children: screens),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: _switchTab,
          height: 64,
          destinations: [
            NavigationDestination(
              icon: const Icon(Icons.dashboard_outlined),
              selectedIcon: const Icon(Icons.dashboard_rounded),
              label: s.navDashboard,
            ),
            NavigationDestination(
              icon: const Icon(Icons.receipt_long_outlined),
              selectedIcon: const Icon(Icons.receipt_long_rounded),
              label: s.navBills,
            ),
            NavigationDestination(
              icon: const Icon(Icons.people_outline_rounded),
              selectedIcon: const Icon(Icons.people_rounded),
              label: s.navParties,
            ),
            NavigationDestination(
              icon: const Icon(Icons.layers_outlined),
              selectedIcon: const Icon(Icons.layers_rounded),
              label: s.navItems,
            ),
            NavigationDestination(
              icon: const Icon(Icons.grid_view_outlined),
              selectedIcon: const Icon(Icons.grid_view_rounded),
              label: s.navMore,
            ),
          ],
        ),
      ),
    );
  }

  void _tryUnlock(AppStore store) {
    final pin = _pinController.text.trim();
    if (pin == store.profile.pinCode) {
      _pinController.clear();
      setState(() => _pinError = null);
      store.unlockWithPin(pin);
    } else {
      setState(() => _pinError = store.s.t('Incorrect PIN', 'गलत पिन'));
    }
  }
}
