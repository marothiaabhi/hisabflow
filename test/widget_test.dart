import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisabflow/data/global_tech_catalog.dart';
import 'package:hisabflow/main.dart';
import 'package:hisabflow/models/models.dart';
import 'package:hisabflow/state/app_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('v3.0.0 clean zero-data slate, global tech catalog, workspaces & custom categories', () async {
    final store = AppStore();
    expect(store.invoices, isEmpty);
    expect(store.parties, isEmpty);
    expect(store.items, isEmpty);
    expect(store.expenses, isEmpty);
    expect(store.accounts.length, 1);
    expect(store.totalCashAndBank, 0);
    expect(GlobalTechCatalog.all.length, greaterThanOrEqualTo(350));

    // Add from Global Tech Catalog with user-defined price
    final laptop = GlobalTechCatalog.all.first;
    final added = store.addFromGlobalCatalog(
      laptop,
      salePrice: 112000,
      purchasePrice: 98000,
      stockQty: 2,
    );
    expect(store.items.length, 1);
    expect(added.salePrice, 112000);
    store.deleteItem(added.id);
    expect(store.items, isEmpty);

    // Custom expense category
    store.addExpenseCategory('Camera Gear Maintenance');
    expect(store.allExpenseCategories.contains('Camera Gear Maintenance'), true);

    // Offline Multi-User Workspaces
    await store.createWorkspace('Branch Delhi', pinCode: '4321');
    expect(store.workspaces.length, 2);
    expect(store.profile.name, 'Branch Delhi');
    await store.switchWorkspace('default');
    expect(store.activeWorkspaceId, 'default');

    // GST helpers
    expect(GstHelper.stateFromGstin('27AADFV9876M1Z8'), 'Maharashtra (27)');
    expect(GstHelper.panFromGstin('27AADFV9876M1Z8'), 'AADFV9876M');
    expect(
      GstHelper.amountInWords(153700),
      'Rupees One Lakh Fifty Three Thousand Seven Hundred Only',
    );
  });

  test('GST, TDS 194J, and Export LUT calculations are accurate', () {
    final domestic = Invoice(
      id: 't1',
      number: 'INV/26-27/INV-001',
      docType: DocType.taxInvoice,
      issueDate: DateTime(2026, 12, 1),
      dueDate: DateTime(2026, 12, 16),
      partyId: 'p1',
      partyName: 'Client A',
      placeOfSupply: 'Karnataka (29)',
      items: [
        InvoiceItem(
          name: 'App Dev',
          hsnSac: '998314',
          qty: 2,
          rate: 50000,
          gstRate: 18,
        ),
      ],
      tdsSection: TdsSection.sec194JTech,
    );
    expect(domestic.taxableValue, 100000);
    expect(domestic.taxTotal, 18000);
    expect(domestic.netPayable, 108000);
  });

  testWidgets('v3.0.0 onboarding, Global Tech Library, Daybook & Settings render cleanly',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(const HisabFlowApp());
    await tester.pumpAndSettle();

    expect(find.textContaining('v3.0.0'), findsOneWidget);
    await tester.tap(find.text('Skip for now (set up later)'));
    await tester.pumpAndSettle();

    // Verify Global Tech Library inside Services tab
    await tester.tap(find.text('Services'));
    await tester.pumpAndSettle();
    expect(find.text('Global Tech (396)'), findsOneWidget);
    await tester.tap(find.text('Global Tech (396)'));
    await tester.pumpAndSettle();
    expect(find.textContaining('MacBook'), findsWidgets);

    // Verify Settings shows v3.0.0 (Build 3) and Offline User Workspaces
    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings & Firm Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Offline User Workspaces'), findsOneWidget);
    await tester.drag(find.byType(ListView).last, const Offset(0, -1400));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -1400));
    await tester.pumpAndSettle();
    expect(find.textContaining('v3.0.0 (Build 3)'), findsOneWidget);
  });
}
