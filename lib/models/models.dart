enum DocType {
  taxInvoice,
  nonGstBill,
  quotation,
  proforma,
  deliveryChallan,
  creditNote,
  debitNote,
  purchaseBill,
  purchaseOrder,
}

extension DocTypeExt on DocType {
  String label(bool isHi) {
    switch (this) {
      case DocType.taxInvoice:
        return isHi ? 'GST टैक्स बिल' : 'Tax Invoice';
      case DocType.nonGstBill:
        return isHi ? 'नॉन-GST बिल' : 'Bill of Supply';
      case DocType.quotation:
        return isHi ? 'कोटेशन / प्रपोज़ल' : 'Quotation';
      case DocType.proforma:
        return isHi ? 'प्रोफ़ॉर्मा बिल' : 'Proforma';
      case DocType.deliveryChallan:
        return isHi ? 'डिलीवरी चालान' : 'Delivery Challan';
      case DocType.creditNote:
        return isHi ? 'क्रेडिट नोट' : 'Credit Note';
      case DocType.debitNote:
        return isHi ? 'डेबिट नोट' : 'Debit Note';
      case DocType.purchaseBill:
        return isHi ? 'खरीद बिल' : 'Purchase Bill';
      case DocType.purchaseOrder:
        return isHi ? 'परचेज़ ऑर्डर' : 'Purchase Order';
    }
  }

  String shortCode() {
    switch (this) {
      case DocType.taxInvoice:
        return 'INV';
      case DocType.nonGstBill:
        return 'BOS';
      case DocType.quotation:
        return 'QT';
      case DocType.proforma:
        return 'PI';
      case DocType.deliveryChallan:
        return 'DC';
      case DocType.creditNote:
        return 'CN';
      case DocType.debitNote:
        return 'DN';
      case DocType.purchaseBill:
        return 'PB';
      case DocType.purchaseOrder:
        return 'PO';
    }
  }

  bool get isSaleLike =>
      this == DocType.taxInvoice ||
      this == DocType.nonGstBill ||
      this == DocType.creditNote;

  bool get isPurchaseLike =>
      this == DocType.purchaseBill || this == DocType.debitNote;

  bool get affectsReceivables =>
      this == DocType.taxInvoice ||
      this == DocType.nonGstBill ||
      this == DocType.creditNote;

  bool get affectsPayables =>
      this == DocType.purchaseBill || this == DocType.debitNote;

  bool get supportsGst => this != DocType.nonGstBill;
}

enum InvoiceThemeStyle { classicIndigo, modernExecutive, minimalGst, thermal80 }

extension InvoiceThemeStyleExt on InvoiceThemeStyle {
  String label(bool isHi) {
    switch (this) {
      case InvoiceThemeStyle.classicIndigo:
        return isHi ? 'क्लासिक इंडिगो' : 'Classic Indigo';
      case InvoiceThemeStyle.modernExecutive:
        return isHi ? 'मॉडर्न एग्ज़ीक्यूटिव' : 'Modern Executive';
      case InvoiceThemeStyle.minimalGst:
        return isHi ? 'मिनिमल GST' : 'Minimal GST';
      case InvoiceThemeStyle.thermal80:
        return isHi ? 'थर्मल 80mm' : 'Thermal 80mm';
    }
  }
}

enum PartyType { customer, vendor }

enum ItemCategory { itService, saasHosting, hardwareAsset, softwareLicense }

extension ItemCategoryExt on ItemCategory {
  String label(bool isHi) {
    switch (this) {
      case ItemCategory.itService:
        return isHi ? 'IT सेवाएँ' : 'IT Services';
      case ItemCategory.saasHosting:
        return isHi ? 'SaaS / होस्टिंग' : 'SaaS / Hosting';
      case ItemCategory.hardwareAsset:
        return isHi ? 'हार्डवेयर / एसेट' : 'Hardware';
      case ItemCategory.softwareLicense:
        return isHi ? 'लाइसेंस' : 'Licenses';
    }
  }
}

enum PaymentMode { upi, bankTransfer, cash, card, cheque }

extension PaymentModeExt on PaymentMode {
  String label(bool isHi) {
    switch (this) {
      case PaymentMode.upi:
        return 'UPI';
      case PaymentMode.bankTransfer:
        return isHi ? 'बैंक ट्रांसफर / NEFT' : 'Bank / NEFT';
      case PaymentMode.cash:
        return isHi ? 'कैश' : 'Cash';
      case PaymentMode.card:
        return isHi ? 'कार्ड' : 'Card';
      case PaymentMode.cheque:
        return isHi ? 'चेक' : 'Cheque';
    }
  }
}

enum TdsSection { none, sec194JTech, sec194JFts, sec194CInd, sec194CComp }

extension TdsSectionExt on TdsSection {
  String label() {
    switch (this) {
      case TdsSection.none:
        return 'No TDS';
      case TdsSection.sec194JTech:
        return '194J Tech/Prof (10%)';
      case TdsSection.sec194JFts:
        return '194J FTS (2%)';
      case TdsSection.sec194CInd:
        return '194C Ind (1%)';
      case TdsSection.sec194CComp:
        return '194C Co (2%)';
    }
  }

  double get rate {
    switch (this) {
      case TdsSection.none:
        return 0;
      case TdsSection.sec194JTech:
        return 10;
      case TdsSection.sec194JFts:
        return 2;
      case TdsSection.sec194CInd:
        return 1;
      case TdsSection.sec194CComp:
        return 2;
    }
  }
}

enum BillingCycle { monthly, quarterly, halfYearly, yearly }

extension BillingCycleExt on BillingCycle {
  String label(bool isHi) {
    switch (this) {
      case BillingCycle.monthly:
        return isHi ? 'मासिक' : 'Monthly';
      case BillingCycle.quarterly:
        return isHi ? 'तिमाही' : 'Quarterly';
      case BillingCycle.halfYearly:
        return isHi ? 'छमाही' : 'Half-Yearly';
      case BillingCycle.yearly:
        return isHi ? 'वार्षिक' : 'Yearly';
    }
  }

  int get months {
    switch (this) {
      case BillingCycle.monthly:
        return 1;
      case BillingCycle.quarterly:
        return 3;
      case BillingCycle.halfYearly:
        return 6;
      case BillingCycle.yearly:
        return 12;
    }
  }
}

const List<String> indianStates = [
  'Andhra Pradesh (37)',
  'Assam (18)',
  'Bihar (10)',
  'Chhattisgarh (22)',
  'Delhi (07)',
  'Goa (30)',
  'Gujarat (24)',
  'Haryana (06)',
  'Himachal Pradesh (02)',
  'Jammu & Kashmir (01)',
  'Jharkhand (20)',
  'Karnataka (29)',
  'Kerala (32)',
  'Madhya Pradesh (23)',
  'Maharashtra (27)',
  'Odisha (21)',
  'Punjab (03)',
  'Rajasthan (08)',
  'Tamil Nadu (33)',
  'Telangana (36)',
  'Uttar Pradesh (09)',
  'Uttarakhand (05)',
  'West Bengal (19)',
  'Outside India (Export - 96)',
];

const List<String> expenseCategories = [
  'Cloud & Hosting (AWS/GCP)',
  'Salaries & Payroll',
  'Software & SaaS Tools',
  'Office Rent & Utilities',
  'Freelancer / Subcontract',
  'Hardware & Repairs',
  'Marketing & Ads',
  'Travel & Client Meeting',
  'Legal & CA Fees',
  'Internet & Telecom',
  'Other',
];

const Map<String, String> currencySymbols = {
  'INR': '₹',
  'USD': r'$',
  'EUR': '€',
  'GBP': '£',
};

class BusinessProfile {
  String name;
  String tagline;
  String ownerName;
  String phone;
  String email;
  String website;
  String address;
  String state;
  String gstin;
  String pan;
  String lutNumber;
  String upiId;
  String bankName;
  String accountNumber;
  String ifscCode;
  String bankBranch;
  String invoicePrefix;
  String financialYear;
  String defaultTerms;
  String signatoryName;
  InvoiceThemeStyle defaultTheme;
  String? pinCode;

  BusinessProfile({
    required this.name,
    required this.tagline,
    required this.ownerName,
    required this.phone,
    required this.email,
    required this.website,
    required this.address,
    required this.state,
    required this.gstin,
    required this.pan,
    required this.lutNumber,
    required this.upiId,
    required this.bankName,
    required this.accountNumber,
    required this.ifscCode,
    required this.bankBranch,
    required this.invoicePrefix,
    required this.financialYear,
    required this.defaultTerms,
    required this.signatoryName,
    this.defaultTheme = InvoiceThemeStyle.classicIndigo,
    this.pinCode,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'tagline': tagline,
        'ownerName': ownerName,
        'phone': phone,
        'email': email,
        'website': website,
        'address': address,
        'state': state,
        'gstin': gstin,
        'pan': pan,
        'lutNumber': lutNumber,
        'upiId': upiId,
        'bankName': bankName,
        'accountNumber': accountNumber,
        'ifscCode': ifscCode,
        'bankBranch': bankBranch,
        'invoicePrefix': invoicePrefix,
        'financialYear': financialYear,
        'defaultTerms': defaultTerms,
        'signatoryName': signatoryName,
        'defaultTheme': defaultTheme.name,
        'pinCode': pinCode,
      };

  factory BusinessProfile.fromJson(Map<String, dynamic> j) => BusinessProfile(
        name: j['name'] ?? '',
        tagline: j['tagline'] ?? '',
        ownerName: j['ownerName'] ?? '',
        phone: j['phone'] ?? '',
        email: j['email'] ?? '',
        website: j['website'] ?? '',
        address: j['address'] ?? '',
        state: j['state'] ?? 'Karnataka (29)',
        gstin: j['gstin'] ?? '',
        pan: j['pan'] ?? '',
        lutNumber: j['lutNumber'] ?? '',
        upiId: j['upiId'] ?? '',
        bankName: j['bankName'] ?? '',
        accountNumber: j['accountNumber'] ?? '',
        ifscCode: j['ifscCode'] ?? '',
        bankBranch: j['bankBranch'] ?? '',
        invoicePrefix: j['invoicePrefix'] ?? 'HF',
        financialYear: j['financialYear'] ?? '26-27',
        defaultTerms: j['defaultTerms'] ?? '',
        signatoryName: j['signatoryName'] ?? '',
        defaultTheme: InvoiceThemeStyle.values.firstWhere(
          (e) => e.name == j['defaultTheme'],
          orElse: () => InvoiceThemeStyle.classicIndigo,
        ),
        pinCode: j['pinCode'],
      );
}

class Party {
  final String id;
  String name;
  String contactPerson;
  PartyType type;
  String phone;
  String email;
  String gstin;
  String pan;
  String state;
  String address;
  double openingBalance; // + receivable for customer, + payable for vendor
  double creditLimit;
  int paymentTermDays;
  String notes;

  Party({
    required this.id,
    required this.name,
    this.contactPerson = '',
    required this.type,
    this.phone = '',
    this.email = '',
    this.gstin = '',
    this.pan = '',
    required this.state,
    this.address = '',
    this.openingBalance = 0,
    this.creditLimit = 0,
    this.paymentTermDays = 15,
    this.notes = '',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'contactPerson': contactPerson,
        'type': type.name,
        'phone': phone,
        'email': email,
        'gstin': gstin,
        'pan': pan,
        'state': state,
        'address': address,
        'openingBalance': openingBalance,
        'creditLimit': creditLimit,
        'paymentTermDays': paymentTermDays,
        'notes': notes,
      };

  factory Party.fromJson(Map<String, dynamic> j) => Party(
        id: j['id'],
        name: j['name'] ?? '',
        contactPerson: j['contactPerson'] ?? '',
        type: PartyType.values.firstWhere(
          (e) => e.name == j['type'],
          orElse: () => PartyType.customer,
        ),
        phone: j['phone'] ?? '',
        email: j['email'] ?? '',
        gstin: j['gstin'] ?? '',
        pan: j['pan'] ?? '',
        state: j['state'] ?? 'Karnataka (29)',
        address: j['address'] ?? '',
        openingBalance: (j['openingBalance'] ?? 0).toDouble(),
        creditLimit: (j['creditLimit'] ?? 0).toDouble(),
        paymentTermDays: (j['paymentTermDays'] ?? 15).toInt(),
        notes: j['notes'] ?? '',
      );
}

class CatalogItem {
  final String id;
  String name;
  String description;
  ItemCategory category;
  String hsnSac;
  String unit;
  double salePrice;
  double purchasePrice;
  double mrp;
  double gstRate;
  double stockQty;
  double lowStockAlert;
  bool trackStock;
  String serialOrKey;
  String godown;
  String batchNo;
  DateTime? expiryDate;

  CatalogItem({
    required this.id,
    required this.name,
    this.description = '',
    required this.category,
    required this.hsnSac,
    required this.unit,
    required this.salePrice,
    this.purchasePrice = 0,
    this.mrp = 0,
    this.gstRate = 18,
    this.stockQty = 0,
    this.lowStockAlert = 3,
    this.trackStock = false,
    this.serialOrKey = '',
    this.godown = 'Main Office',
    this.batchNo = '',
    this.expiryDate,
  });

  bool get isLowStock => trackStock && stockQty <= lowStockAlert;

  bool get isExpiringSoon {
    if (expiryDate == null) return false;
    final diff = expiryDate!.difference(DateTime.now()).inDays;
    return diff <= 30;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'category': category.name,
        'hsnSac': hsnSac,
        'unit': unit,
        'salePrice': salePrice,
        'purchasePrice': purchasePrice,
        'mrp': mrp,
        'gstRate': gstRate,
        'stockQty': stockQty,
        'lowStockAlert': lowStockAlert,
        'trackStock': trackStock,
        'serialOrKey': serialOrKey,
        'godown': godown,
        'batchNo': batchNo,
        'expiryDate': expiryDate?.toIso8601String(),
      };

  factory CatalogItem.fromJson(Map<String, dynamic> j) => CatalogItem(
        id: j['id'],
        name: j['name'] ?? '',
        description: j['description'] ?? '',
        category: ItemCategory.values.firstWhere(
          (e) => e.name == j['category'],
          orElse: () => ItemCategory.itService,
        ),
        hsnSac: j['hsnSac'] ?? '998314',
        unit: j['unit'] ?? 'Project',
        salePrice: (j['salePrice'] ?? 0).toDouble(),
        purchasePrice: (j['purchasePrice'] ?? 0).toDouble(),
        mrp: (j['mrp'] ?? 0).toDouble(),
        gstRate: (j['gstRate'] ?? 18).toDouble(),
        stockQty: (j['stockQty'] ?? 0).toDouble(),
        lowStockAlert: (j['lowStockAlert'] ?? 3).toDouble(),
        trackStock: j['trackStock'] ?? false,
        serialOrKey: j['serialOrKey'] ?? '',
        godown: j['godown'] ?? 'Main Office',
        batchNo: j['batchNo'] ?? '',
        expiryDate: j['expiryDate'] != null
            ? DateTime.tryParse(j['expiryDate'])
            : null,
      );
}

class InvoiceItem {
  String? itemId;
  String name;
  String description;
  String hsnSac;
  double qty;
  String unit;
  double rate;
  double discountPercent;
  double gstRate;
  double purchaseCost;

  InvoiceItem({
    this.itemId,
    required this.name,
    this.description = '',
    required this.hsnSac,
    this.qty = 1,
    this.unit = 'Project',
    required this.rate,
    this.discountPercent = 0,
    this.gstRate = 18,
    this.purchaseCost = 0,
  });

  double get grossAmount => qty * rate;
  double get discountAmount => grossAmount * (discountPercent / 100);
  double get taxableValue => grossAmount - discountAmount;
  double get taxAmount => taxableValue * (gstRate / 100);
  double get lineTotal => taxableValue + taxAmount;
  double get estimatedCost => qty * purchaseCost;

  InvoiceItem copyWith({
    String? itemId,
    String? name,
    String? description,
    String? hsnSac,
    double? qty,
    String? unit,
    double? rate,
    double? discountPercent,
    double? gstRate,
    double? purchaseCost,
  }) =>
      InvoiceItem(
        itemId: itemId ?? this.itemId,
        name: name ?? this.name,
        description: description ?? this.description,
        hsnSac: hsnSac ?? this.hsnSac,
        qty: qty ?? this.qty,
        unit: unit ?? this.unit,
        rate: rate ?? this.rate,
        discountPercent: discountPercent ?? this.discountPercent,
        gstRate: gstRate ?? this.gstRate,
        purchaseCost: purchaseCost ?? this.purchaseCost,
      );

  Map<String, dynamic> toJson() => {
        'itemId': itemId,
        'name': name,
        'description': description,
        'hsnSac': hsnSac,
        'qty': qty,
        'unit': unit,
        'rate': rate,
        'discountPercent': discountPercent,
        'gstRate': gstRate,
        'purchaseCost': purchaseCost,
      };

  factory InvoiceItem.fromJson(Map<String, dynamic> j) => InvoiceItem(
        itemId: j['itemId'],
        name: j['name'] ?? '',
        description: j['description'] ?? '',
        hsnSac: j['hsnSac'] ?? '998314',
        qty: (j['qty'] ?? 1).toDouble(),
        unit: j['unit'] ?? 'Project',
        rate: (j['rate'] ?? 0).toDouble(),
        discountPercent: (j['discountPercent'] ?? 0).toDouble(),
        gstRate: (j['gstRate'] ?? 18).toDouble(),
        purchaseCost: (j['purchaseCost'] ?? 0).toDouble(),
      );
}

class Invoice {
  final String id;
  String number;
  DocType docType;
  DateTime issueDate;
  DateTime dueDate;
  String partyId;
  String partyName;
  String partyGstin;
  String placeOfSupply;
  String projectName;
  String poNumber;
  String currency;
  double exchangeRate; // 1 for INR, e.g. 84.5 for USD
  bool isExportLut;
  List<InvoiceItem> items;
  double extraDiscount;
  TdsSection tdsSection;
  bool roundOffEnabled;
  String notes;
  String terms;
  bool isCancelled;
  String? referenceInvoiceId;

  Invoice({
    required this.id,
    required this.number,
    required this.docType,
    required this.issueDate,
    required this.dueDate,
    required this.partyId,
    required this.partyName,
    this.partyGstin = '',
    required this.placeOfSupply,
    this.projectName = '',
    this.poNumber = '',
    this.currency = 'INR',
    this.exchangeRate = 1.0,
    this.isExportLut = false,
    required this.items,
    this.extraDiscount = 0,
    this.tdsSection = TdsSection.none,
    this.roundOffEnabled = true,
    this.notes = '',
    this.terms = '',
    this.isCancelled = false,
    this.referenceInvoiceId,
  });

  bool isInterState(String businessState) =>
      isExportLut || placeOfSupply != businessState;

  double get itemsTaxable =>
      items.fold(0.0, (s, e) => s + e.taxableValue);

  double get totalDiscount =>
      items.fold(0.0, (s, e) => s + e.discountAmount) + extraDiscount;

  double get taxableValue => (itemsTaxable - extraDiscount).clamp(0.0, double.infinity);

  double get taxTotal {
    if (!docType.supportsGst || isExportLut) return 0.0;
    final rawTax = items.fold(0.0, (s, e) => s + e.taxAmount);
    if (itemsTaxable <= 0) return 0.0;
    final factor = taxableValue / itemsTaxable;
    return rawTax * factor;
  }

  double get rawGrandTotal => taxableValue + taxTotal;

  double get roundOffDiff =>
      roundOffEnabled ? (rawGrandTotal.roundToDouble() - rawGrandTotal) : 0.0;

  double get grandTotal => rawGrandTotal + roundOffDiff;

  double get grandTotalInr => grandTotal * exchangeRate;

  double get tdsAmount => taxableValue * (tdsSection.rate / 100);

  double get netPayable => grandTotal - tdsAmount;

  double get netPayableInr => netPayable * exchangeRate;

  double get estimatedCostInr =>
      items.fold(0.0, (s, e) => s + e.estimatedCost);

  double get estimatedProfitInr =>
      (taxableValue * exchangeRate) - estimatedCostInr;

  String get currencySymbol => currencySymbols[currency] ?? '₹';

  Map<String, dynamic> toJson() => {
        'id': id,
        'number': number,
        'docType': docType.name,
        'issueDate': issueDate.toIso8601String(),
        'dueDate': dueDate.toIso8601String(),
        'partyId': partyId,
        'partyName': partyName,
        'partyGstin': partyGstin,
        'placeOfSupply': placeOfSupply,
        'projectName': projectName,
        'poNumber': poNumber,
        'currency': currency,
        'exchangeRate': exchangeRate,
        'isExportLut': isExportLut,
        'items': items.map((e) => e.toJson()).toList(),
        'extraDiscount': extraDiscount,
        'tdsSection': tdsSection.name,
        'roundOffEnabled': roundOffEnabled,
        'notes': notes,
        'terms': terms,
        'isCancelled': isCancelled,
        'referenceInvoiceId': referenceInvoiceId,
      };

  factory Invoice.fromJson(Map<String, dynamic> j) => Invoice(
        id: j['id'],
        number: j['number'] ?? '',
        docType: DocType.values.firstWhere(
          (e) => e.name == j['docType'],
          orElse: () => DocType.taxInvoice,
        ),
        issueDate: DateTime.tryParse(j['issueDate'] ?? '') ?? DateTime.now(),
        dueDate: DateTime.tryParse(j['dueDate'] ?? '') ?? DateTime.now(),
        partyId: j['partyId'] ?? '',
        partyName: j['partyName'] ?? '',
        partyGstin: j['partyGstin'] ?? '',
        placeOfSupply: j['placeOfSupply'] ?? 'Karnataka (29)',
        projectName: j['projectName'] ?? '',
        poNumber: j['poNumber'] ?? '',
        currency: j['currency'] ?? 'INR',
        exchangeRate: (j['exchangeRate'] ?? 1.0).toDouble(),
        isExportLut: j['isExportLut'] ?? false,
        items: (j['items'] as List? ?? [])
            .map((e) => InvoiceItem.fromJson(Map<String, dynamic>.from(e)))
            .toList(),
        extraDiscount: (j['extraDiscount'] ?? 0).toDouble(),
        tdsSection: TdsSection.values.firstWhere(
          (e) => e.name == j['tdsSection'],
          orElse: () => TdsSection.none,
        ),
        roundOffEnabled: j['roundOffEnabled'] ?? true,
        notes: j['notes'] ?? '',
        terms: j['terms'] ?? '',
        isCancelled: j['isCancelled'] ?? false,
        referenceInvoiceId: j['referenceInvoiceId'],
      );
}

class PaymentRecord {
  final String id;
  final bool isIncoming; // true = Payment In, false = Payment Out
  final String partyId;
  final String partyName;
  final String? invoiceId;
  final String? invoiceNumber;
  final String accountId;
  final DateTime date;
  final double amount; // always stored in INR for accounting
  final double settlementDiscount;
  final PaymentMode mode;
  final String reference;
  final String notes;

  PaymentRecord({
    required this.id,
    required this.isIncoming,
    required this.partyId,
    required this.partyName,
    this.invoiceId,
    this.invoiceNumber,
    required this.accountId,
    required this.date,
    required this.amount,
    this.settlementDiscount = 0,
    required this.mode,
    this.reference = '',
    this.notes = '',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'isIncoming': isIncoming,
        'partyId': partyId,
        'partyName': partyName,
        'invoiceId': invoiceId,
        'invoiceNumber': invoiceNumber,
        'accountId': accountId,
        'date': date.toIso8601String(),
        'amount': amount,
        'settlementDiscount': settlementDiscount,
        'mode': mode.name,
        'reference': reference,
        'notes': notes,
      };

  factory PaymentRecord.fromJson(Map<String, dynamic> j) => PaymentRecord(
        id: j['id'],
        isIncoming: j['isIncoming'] ?? true,
        partyId: j['partyId'] ?? '',
        partyName: j['partyName'] ?? '',
        invoiceId: j['invoiceId'],
        invoiceNumber: j['invoiceNumber'],
        accountId: j['accountId'] ?? 'acc_hdfc',
        date: DateTime.tryParse(j['date'] ?? '') ?? DateTime.now(),
        amount: (j['amount'] ?? 0).toDouble(),
        settlementDiscount: (j['settlementDiscount'] ?? 0).toDouble(),
        mode: PaymentMode.values.firstWhere(
          (e) => e.name == j['mode'],
          orElse: () => PaymentMode.upi,
        ),
        reference: j['reference'] ?? '',
        notes: j['notes'] ?? '',
      );
}

class Expense {
  final String id;
  String category;
  String title;
  DateTime date;
  double amount; // base amount (exclusive of GST if hasGst)
  bool hasGst;
  double gstRate;
  PaymentMode mode;
  String accountId;
  String vendorName;
  String notes;

  Expense({
    required this.id,
    required this.category,
    required this.title,
    required this.date,
    required this.amount,
    this.hasGst = true,
    this.gstRate = 18,
    this.mode = PaymentMode.bankTransfer,
    this.accountId = 'acc_hdfc',
    this.vendorName = '',
    this.notes = '',
  });

  double get gstAmount => hasGst ? amount * (gstRate / 100) : 0;
  double get totalAmount => amount + gstAmount;

  Map<String, dynamic> toJson() => {
        'id': id,
        'category': category,
        'title': title,
        'date': date.toIso8601String(),
        'amount': amount,
        'hasGst': hasGst,
        'gstRate': gstRate,
        'mode': mode.name,
        'accountId': accountId,
        'vendorName': vendorName,
        'notes': notes,
      };

  factory Expense.fromJson(Map<String, dynamic> j) => Expense(
        id: j['id'],
        category: j['category'] ?? 'Other',
        title: j['title'] ?? '',
        date: DateTime.tryParse(j['date'] ?? '') ?? DateTime.now(),
        amount: (j['amount'] ?? 0).toDouble(),
        hasGst: j['hasGst'] ?? false,
        gstRate: (j['gstRate'] ?? 18).toDouble(),
        mode: PaymentMode.values.firstWhere(
          (e) => e.name == j['mode'],
          orElse: () => PaymentMode.bankTransfer,
        ),
        accountId: j['accountId'] ?? 'acc_hdfc',
        vendorName: j['vendorName'] ?? '',
        notes: j['notes'] ?? '',
      );
}

class BankAccount {
  final String id;
  String name;
  String type; // 'Bank' or 'Cash' or 'UPI Wallet'
  String accountNumber;
  String ifsc;
  String upiId;
  double openingBalance;

  BankAccount({
    required this.id,
    required this.name,
    required this.type,
    this.accountNumber = '',
    this.ifsc = '',
    this.upiId = '',
    this.openingBalance = 0,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'type': type,
        'accountNumber': accountNumber,
        'ifsc': ifsc,
        'upiId': upiId,
        'openingBalance': openingBalance,
      };

  factory BankAccount.fromJson(Map<String, dynamic> j) => BankAccount(
        id: j['id'],
        name: j['name'] ?? '',
        type: j['type'] ?? 'Bank',
        accountNumber: j['accountNumber'] ?? '',
        ifsc: j['ifsc'] ?? '',
        upiId: j['upiId'] ?? '',
        openingBalance: (j['openingBalance'] ?? 0).toDouble(),
      );
}

class AccountTransfer {
  final String id;
  final String fromAccountId;
  final String toAccountId;
  final double amount;
  final DateTime date;
  final String note;

  AccountTransfer({
    required this.id,
    required this.fromAccountId,
    required this.toAccountId,
    required this.amount,
    required this.date,
    this.note = '',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'fromAccountId': fromAccountId,
        'toAccountId': toAccountId,
        'amount': amount,
        'date': date.toIso8601String(),
        'note': note,
      };

  factory AccountTransfer.fromJson(Map<String, dynamic> j) => AccountTransfer(
        id: j['id'],
        fromAccountId: j['fromAccountId'] ?? '',
        toAccountId: j['toAccountId'] ?? '',
        amount: (j['amount'] ?? 0).toDouble(),
        date: DateTime.tryParse(j['date'] ?? '') ?? DateTime.now(),
        note: j['note'] ?? '',
      );
}

class RecurringContract {
  final String id;
  String title;
  String partyId;
  String partyName;
  String hsnSac;
  double amount;
  double gstRate;
  BillingCycle cycle;
  DateTime nextDueDate;
  bool active;
  TdsSection tdsSection;

  RecurringContract({
    required this.id,
    required this.title,
    required this.partyId,
    required this.partyName,
    this.hsnSac = '998316',
    required this.amount,
    this.gstRate = 18,
    this.cycle = BillingCycle.monthly,
    required this.nextDueDate,
    this.active = true,
    this.tdsSection = TdsSection.none,
  });

  bool get isDueNow =>
      active && !nextDueDate.isAfter(DateTime.now().add(const Duration(days: 5)));

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'partyId': partyId,
        'partyName': partyName,
        'hsnSac': hsnSac,
        'amount': amount,
        'gstRate': gstRate,
        'cycle': cycle.name,
        'nextDueDate': nextDueDate.toIso8601String(),
        'active': active,
        'tdsSection': tdsSection.name,
      };

  factory RecurringContract.fromJson(Map<String, dynamic> j) =>
      RecurringContract(
        id: j['id'],
        title: j['title'] ?? '',
        partyId: j['partyId'] ?? '',
        partyName: j['partyName'] ?? '',
        hsnSac: j['hsnSac'] ?? '998316',
        amount: (j['amount'] ?? 0).toDouble(),
        gstRate: (j['gstRate'] ?? 18).toDouble(),
        cycle: BillingCycle.values.firstWhere(
          (e) => e.name == j['cycle'],
          orElse: () => BillingCycle.monthly,
        ),
        nextDueDate: DateTime.tryParse(j['nextDueDate'] ?? '') ?? DateTime.now(),
        active: j['active'] ?? true,
        tdsSection: TdsSection.values.firstWhere(
          (e) => e.name == j['tdsSection'],
          orElse: () => TdsSection.none,
        ),
      );
}

class AuditEntry {
  final String id;
  final DateTime timestamp;
  final String action;
  final String detail;

  AuditEntry({
    required this.id,
    required this.timestamp,
    required this.action,
    required this.detail,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'timestamp': timestamp.toIso8601String(),
        'action': action,
        'detail': detail,
      };

  factory AuditEntry.fromJson(Map<String, dynamic> j) => AuditEntry(
        id: j['id'],
        timestamp: DateTime.tryParse(j['timestamp'] ?? '') ?? DateTime.now(),
        action: j['action'] ?? '',
        detail: j['detail'] ?? '',
      );
}
