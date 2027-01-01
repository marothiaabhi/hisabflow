import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisabflow/data/global_tech_catalog.dart';
import 'package:hisabflow/main.dart';
import 'package:hisabflow/models/models.dart';
import 'package:hisabflow/screens/tools_screen.dart';
import 'package:hisabflow/services/backup_service.dart';
import 'package:hisabflow/services/contacts_service.dart';
import 'package:hisabflow/state/app_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('v4.1.0 clean slate, contacts dedupe, 523 catalog, backups & calculators',
      () async {
    final store = AppStore();
    await store.init();

    expect(AppStore.appVersion, '4.1.0');
    expect(AppStore.appBuild, 5);
    expect(store.parties, isEmpty);
    expect(store.invoices, isEmpty);
    expect(store.expenses, isEmpty);

    // Contacts phone normalization & batch deduplication
    expect(ContactsService.normalizePhone('+91 98765-43210'), '9876543210');
    final added1 = store.importPartiesBatch([
      Party(
        id: 'c1',
        name: 'Sharma IT Solutions',
        type: PartyType.customer,
        phone: '+91 98765 43210',
        state: 'Karnataka (29)',
      ),
      Party(
        id: 'c2',
        name: 'Sharma Office Duplicate',
        type: PartyType.customer,
        phone: '9876543210',
        state: 'Karnataka (29)',
      ),
      Party(
        id: 'c3',
        name: 'TechVision Systems',
        type: PartyType.customer,
        phone: '9123456789',
        state: 'Maharashtra (27)',
      ),
    ]);
    expect(added1, 2);
    expect(store.parties.length, 2);

    // Re-syncing skips existing duplicates
    final added2 = store.importPartiesBatch([
      Party(
        id: 'c4',
        name: 'TechVision Duplicate',
        type: PartyType.customer,
        phone: '+919123456789',
        state: 'Maharashtra (27)',
      ),
    ]);
    expect(added2, 0);

    // Global Tech Catalog: 520+ text-only items, NO medicine/clothing
    expect(GlobalTechCatalog.all.length, greaterThanOrEqualTo(520));
    final lowerNames =
        GlobalTechCatalog.all.map((e) => e.name.toLowerCase()).toList();
    expect(lowerNames.any((n) => n.contains('paracetamol')), isFalse);
    expect(lowerNames.any((n) => n.contains('t-shirt')), isFalse);
    expect(lowerNames.any((n) => n.contains('macbook')), isTrue);
    expect(lowerNames.any((n) => n.contains('fusion splicer')), isTrue);

    // Auto-backup daily midnight rule
    final today = DateTime(2027, 1, 1, 10, 30);
    final yesterday = DateTime(2026, 12, 31, 23, 59);
    final earlierToday = DateTime(2027, 1, 1, 0, 5);
    expect(BackupService.shouldRunAutoBackup(null, now: today), isTrue);
    expect(BackupService.shouldRunAutoBackup(yesterday, now: today), isTrue);
    expect(BackupService.shouldRunAutoBackup(earlierToday, now: today), isFalse);

    // Backup roundtrip
    store.addFromGlobalCatalog(GlobalTechCatalog.all.first, salePrice: 0);
    final backupJson = store.exportBackupJson();
    final meta = BackupService.inspectBackupJson(backupJson);
    expect(meta!['app'], 'KoraBill');
    expect((jsonDecode(backupJson) as Map<String, dynamic>)['version'], '4.1.0');

    // Calculators
    expect(
      CalcMath.gst(amount: 10000, rate: 18, inclusive: false)['total'],
      closeTo(11800, 0.01),
    );
    expect(
      CalcMath.emi(principal: 100000, annualRatePct: 12, tenureMonths: 12)['emi'],
      closeTo(8884.88, 0.5),
    );
  });

  testWidgets('v4.1.0 onboarding, direct bill editor, parties sync CTA & 1-tap billing',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const KoraBillApp());
    await tester.pumpAndSettle();

    expect(find.textContaining('KoraBill v4.1.0'), findsOneWidget);
    expect(find.text('Restore from File Manager'), findsOneWidget);

    await tester.ensureVisible(find.text('Skip for now (set up later)'));
    await tester.tap(find.text('Skip for now (set up later)'));
    await tester.pumpAndSettle();

    // Google Play Prominent Disclosure appears automatically on first launch!
    expect(find.text('Sync Phone Contacts to Parties?'), findsOneWidget);
    await tester.tap(find.text('Not Now'));
    await tester.pumpAndSettle();

    // Bills -> Create Bill opens InvoiceEditorScreen directly
    await tester.tap(find.text('Bills'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create Bill').first);
    await tester.pumpAndSettle();
    expect(find.text('Choose Document Type'), findsNothing);
    expect(find.text('Document Type'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Parties -> crisp EmptyState + Sync All Phone Contacts button + full-screen PartyEditorScreen
    await tester.tap(find.text('Parties'));
    await tester.pumpAndSettle();
    expect(find.text('No parties added yet'), findsOneWidget);
    expect(find.text('Sync All Phone Contacts'), findsOneWidget);
    await tester.tap(find.text('Add Party').first);
    await tester.pumpAndSettle();
    expect(find.text('Add Customer / Vendor'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // More -> Backup, Calculators, Privacy & Settings v4.1.0
    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.text('Backup & Auto-Backup (12 AM)'), findsOneWidget);
    expect(find.text('Business Calculators'), findsOneWidget);
    expect(find.text('Privacy & Play Protect'), findsOneWidget);

    await tester.tap(find.text('Settings & Firm Profile'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -1800));
    await tester.pumpAndSettle();
    expect(find.textContaining('KoraBill v4.1.0 (Build 5)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
