import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hisabflow/main.dart';
import 'package:hisabflow/models/models.dart';
import 'package:hisabflow/state/app_store.dart';

void main() {
  test('GST, TDS 194J, and Export LUT invoice calculations are accurate', () {
    final domestic = Invoice(
      id: 't1',
      number: 'HF/26-27/INV-100',
      docType: DocType.taxInvoice,
      issueDate: DateTime(2026, 12, 1),
      dueDate: DateTime(2026, 12, 16),
      partyId: 'p1',
      partyName: 'Test Client',
      placeOfSupply: 'Karnataka (29)',
      items: [
        InvoiceItem(
          name: 'Dev Sprint',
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
    expect(domestic.grandTotal, 118000);
    expect(domestic.tdsAmount, 10000);
    expect(domestic.netPayable, 108000);
    expect(domestic.isInterState('Karnataka (29)'), false);
    expect(domestic.isInterState('Maharashtra (27)'), true);

    final exportInv = Invoice(
      id: 't2',
      number: 'HF/26-27/EXP-101',
      docType: DocType.taxInvoice,
      issueDate: DateTime(2026, 12, 1),
      dueDate: DateTime(2026, 12, 16),
      partyId: 'p2',
      partyName: 'US Client',
      placeOfSupply: 'Outside India (Export - 96)',
      currency: 'USD',
      exchangeRate: 84.5,
      isExportLut: true,
      items: [
        InvoiceItem(
          name: 'Cloud SRE',
          hsnSac: '998315',
          qty: 1,
          rate: 1000,
          gstRate: 18,
        ),
      ],
    );
    expect(exportInv.taxTotal, 0);
    expect(exportInv.grandTotal, 1000);
    expect(exportInv.grandTotalInr, 84500);
  });

  test('AppStore generates invoice from recurring retainer and updates exports', () {
    final store = AppStore();
    final beforeCount = store.invoices.length;
    final ret = store.retainers.first;
    final created = store.generateInvoiceFromRetainer(ret);
    expect(store.invoices.length, beforeCount + 1);
    expect(created.docType, DocType.taxInvoice);
    expect(store.exportGstr1Json().contains(created.number), true);
    expect(store.exportInvoicesCsv().contains(created.number), true);
  });

  testWidgets('HisabFlow renders and toggles EN to Hindi smoothly',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(const HisabFlowApp());
    await tester.pumpAndSettle();

    expect(find.text('HisabFlow'), findsOneWidget);
    await tester.tap(find.text('हिं'));
    await tester.pumpAndSettle();
    expect(find.text('हिसाबफ़्लो'), findsOneWidget);
  });
}
