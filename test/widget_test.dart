import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisabflow/data/global_tech_catalog.dart';
import 'package:hisabflow/main.dart';
import 'package:hisabflow/models/models.dart';
import 'package:hisabflow/screens/tools_screen.dart';
import 'package:hisabflow/services/backup_service.dart';
import 'package:hisabflow/state/app_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('v4.0.0 clean zero-data slate, 520+ global tech catalog, backups & calculators', () async {
    final store = AppStore();
    await store.init();

    expect(AppStore.appVersion, '4.0.0');
    expect(AppStore.appBuild, 4);
    expect(store.parties, isEmpty);
    expect(store.invoices, isEmpty);
    expect(store.expenses, isEmpty);

    // Global Tech Catalog: 520+ text-only items, NO medicine/clothing
    expect(GlobalTechCatalog.all.length, greaterThanOrEqualTo(520));
    final lowerNames =
        GlobalTechCatalog.all.map((e) => e.name.toLowerCase()).toList();
    expect(lowerNames.any((n) => n.contains('paracetamol')), isFalse);
    expect(lowerNames.any((n) => n.contains('tablet medicine')), isFalse);
    expect(lowerNames.any((n) => n.contains('t-shirt')), isFalse);
    expect(lowerNames.any((n) => n.contains('saree')), isFalse);
    expect(lowerNames.any((n) => n.contains('macbook')), isTrue);
    expect(lowerNames.any((n) => n.contains('ptz')), isTrue);
    expect(lowerNames.any((n) => n.contains('fusion splicer')), isTrue);
    expect(lowerNames.any((n) => n.contains('3d printer')), isTrue);

    // Auto-backup daily midnight rule
    final today = DateTime(2027, 1, 1, 10, 30);
    final yesterday = DateTime(2026, 12, 31, 23, 59);
    final earlierToday = DateTime(2027, 1, 1, 0, 5);
    expect(BackupService.shouldRunAutoBackup(null, now: today), isTrue);
    expect(BackupService.shouldRunAutoBackup(yesterday, now: today), isTrue);
    expect(BackupService.shouldRunAutoBackup(earlierToday, now: today), isFalse);
    final toMidnight = BackupService.nextMidnightDuration(now: today);
    expect(toMidnight.inMinutes, 13 * 60 + 30);

    // Export / inspect / restore roundtrip
    store.addFromGlobalCatalog(GlobalTechCatalog.all.first, salePrice: 0);
    expect(store.items.first.salePrice, 0);
    final backupJson = store.exportBackupJson();
    final meta = BackupService.inspectBackupJson(backupJson);
    expect(meta, isNotNull);
    expect(meta!['app'], 'KoraBill');
    expect(meta['items'], 1);

    // Verify JSON encodes cleanly with KoraBill branding
    final decoded = jsonDecode(backupJson) as Map<String, dynamic>;
    expect(decoded['version'], '4.0.0');

    // GST, Margin & EMI calculators
    final gstExcl = CalcMath.gst(amount: 10000, rate: 18, inclusive: false);
    expect(gstExcl['tax'], closeTo(1800, 0.01));
    expect(gstExcl['total'], closeTo(11800, 0.01));
    final gstIncl = CalcMath.gst(amount: 11800, rate: 18, inclusive: true);
    expect(gstIncl['base'], closeTo(10000, 0.01));
    expect(gstIncl['tax'], closeTo(1800, 0.01));
    final m = CalcMath.margin(costPrice: 800, sellingPrice: 1000);
    expect(m['profit'], closeTo(200, 0.01));
    expect(m['marginPct'], closeTo(20, 0.01));
    expect(m['markupPct'], closeTo(25, 0.01));
    final emi = CalcMath.emi(principal: 100000, annualRatePct: 12, tenureMonths: 12);
    expect(emi['emi'], closeTo(8884.88, 0.5));
  });

  testWidgets('v4.0.0 KoraBill onboarding restore card, direct bill editor, parties empty state & settings',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const KoraBillApp());
    await tester.pumpAndSettle();

    // Onboarding shows KoraBill v4.0.0 + File Manager restore card
    expect(find.textContaining('KoraBill v4.0.0'), findsOneWidget);
    expect(find.text('Restore from File Manager'), findsOneWidget);

    // Skip onboarding
    await tester.ensureVisible(find.text('Skip for now (set up later)'));
    await tester.tap(find.text('Skip for now (set up later)'));
    await tester.pumpAndSettle();

    // Navigate to Bills -> tap Create Bill -> MUST open InvoiceEditorScreen directly (no popup sheet!)
    await tester.tap(find.text('Bills'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Create Bill').first);
    await tester.pumpAndSettle();
    // Should be inside full InvoiceEditorScreen (not "Choose Document Type" popup!)
    expect(find.text('Choose Document Type'), findsNothing);
    expect(find.text('Document Type'), findsOneWidget);
    expect(find.text('Save'), findsWidgets);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Navigate to Parties -> must show crisp EmptyState (NOT blank screen!) & open full-screen PartyEditorScreen
    await tester.tap(find.text('Parties'));
    await tester.pumpAndSettle();
    expect(find.text('No parties added yet'), findsOneWidget);
    await tester.tap(find.text('Add Party').first);
    await tester.pumpAndSettle();
    expect(find.text('Add Customer / Vendor'), findsOneWidget);
    expect(find.text('Save Party'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // Navigate to More -> verify Backup, Business Calculators & Privacy cards
    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -600));
    await tester.pumpAndSettle();
    expect(find.text('Backup & Auto-Backup (12 AM)'), findsOneWidget);
    expect(find.text('Business Calculators'), findsOneWidget);
    expect(find.text('Privacy & Play Protect'), findsOneWidget);

    // Open Settings -> check KoraBill v4.0.0 (Build 4) and 5 Free Accent Themes
    await tester.tap(find.text('Settings & Firm Profile'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -1800));
    await tester.pumpAndSettle();
    expect(find.textContaining('KoraBill v4.0.0 (Build 4)'), findsOneWidget);
    expect(find.text('App Accent Theme (5 Free)'), findsOneWidget);

    // Ensure zero Flutter exceptions
    expect(tester.takeException(), isNull);
  });
}
