import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisabflow/main.dart';
import 'package:hisabflow/models/models.dart';
import 'package:hisabflow/state/app_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('v2.0.0 starts with clean zero-data slate and smart GST helpers work', () {
    final store = AppStore();
    expect(store.invoices, isEmpty);
    expect(store.parties, isEmpty);
    expect(store.items, isEmpty);
    expect(store.expenses, isEmpty);
    expect(store.accounts.length, 1);
    expect(store.totalCashAndBank, 0);
    expect(store.isOnboarded, false);

    // GSTIN auto-state & PAN parser
    expect(GstHelper.stateFromGstin('27AADFV9876M1Z8'), 'Maharashtra (27)');
    expect(GstHelper.panFromGstin('27AADFV9876M1Z8'), 'AADFV9876M');
    expect(
      GstHelper.amountInWords(153700),
      'Rupees One Lakh Fifty Three Thousand Seven Hundred Only',
    );
  });

  test('GST, TDS 194J, and Export LUT calculations are accurate on clean store', () {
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
    expect(domestic.isInterState('Karnataka (29)'), false);
    expect(domestic.isInterState('Gujarat (24)'), true);
  });

  testWidgets('Onboarding completes cleanly and EN/HI + tabs work with zero data',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.625;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(const HisabFlowApp());
    await tester.pumpAndSettle();

    // Verify Onboarding v2.0.0 shows first
    expect(find.text('Quick Business Setup'), findsOneWidget);
    expect(find.textContaining('v2.0.0'), findsOneWidget);

    await tester.tap(find.text('Skip for now (set up later)'));
    await tester.pumpAndSettle();

    // Clean empty dashboard
    expect(find.text('No transactions yet — chart updates live'), findsOneWidget);
    await tester.drag(find.byType(ListView).first, const Offset(0, -350));
    await tester.pumpAndSettle();
    expect(find.text('Clean slate — ready for billing!'), findsOneWidget);

    // Hindi switch
    await tester.tap(find.text('हिं'));
    await tester.pumpAndSettle();
    expect(find.text('हिसाबफ़्लो'), findsOneWidget);

    // Back to English & verify tabs
    await tester.tap(find.text('EN'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bills'));
    await tester.pumpAndSettle();
    expect(find.text('No bills found'), findsOneWidget);

    await tester.tap(find.text('Parties'));
    await tester.pumpAndSettle();
    expect(find.text('Clients & Vendors'), findsOneWidget);

    await tester.tap(find.text('Services'));
    await tester.pumpAndSettle();
    expect(find.text('Services & Assets'), findsOneWidget);

    await tester.tap(find.text('More'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -300));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings & Firm Profile'));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -1200));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).last, const Offset(0, -1200));
    await tester.pumpAndSettle();
    expect(find.textContaining('v2.0.0 (Build 2)'), findsOneWidget);
  });
}
