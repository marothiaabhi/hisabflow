enum AppLang { en, hi }

class AppStrings {
  final AppLang lang;
  const AppStrings(this.lang);

  bool get isHi => lang == AppLang.hi;

  String t(String en, String hi) => isHi ? hi : en;

  // Brand
  String get appName => t('HisabFlow', 'हिसाबफ़्लो');
  String get tagline => t(
        'Smart GST Billing for IT Firms',
        'आईटी फ़र्म के लिए स्मार्ट GST बिलिंग',
      );

  // Navigation tabs
  String get navDashboard => t('Home', 'होम');
  String get navBills => t('Bills', 'बिल');
  String get navParties => t('Parties', 'पार्टी');
  String get navItems => t('Services', 'सेवाएँ');
  String get navMore => t('More', 'अधिक');

  // Common actions
  String get save => t('Save', 'सेव करें');
  String get cancel => t('Cancel', 'रद्द करें');
  String get delete => t('Delete', 'हटाएँ');
  String get edit => t('Edit', 'संपादित करें');
  String get add => t('Add', 'जोड़ें');
  String get search => t('Search...', 'खोजें...');
  String get viewAll => t('View all', 'सभी देखें');
  String get all => t('All', 'सभी');
  String get share => t('Share', 'शेयर करें');
  String get printPdf => t('PDF / Print', 'PDF / प्रिंट');
  String get copy => t('Copy', 'कॉपी');
  String get copied => t('Copied to clipboard', 'क्लिपबोर्ड पर कॉपी हो गया');
  String get close => t('Close', 'बंद करें');
  String get confirm => t('Confirm', 'पुष्टि करें');
  String get offlineBadge => t('Offline Ready', 'ऑफ़लाइन रेडी');

  // Dashboard
  String get toCollect => t('To Collect', 'लेना है');
  String get toPay => t('To Pay', 'देना है');
  String get monthRevenue => t('Month Revenue', 'मासिक आय');
  String get netProfit => t('Net Profit', 'शुद्ध लाभ');
  String get quickActions => t('Quick Actions', 'त्वरित कार्य');
  String get revenueVsExpense => t('Revenue vs Expense', 'आय बनाम खर्च');
  String get recentBills => t('Recent Invoices', 'हाल के बिल');
  String get retainersDue => t('AMC / Retainers Due', 'AMC / रिकरिंग बिल बकाया');
  String get alertsTitle => t('Alerts & Renewals', 'अलर्ट और रिन्यूअल');
  String get generateNow => t('Generate', 'बिल बनाएँ');
  String get newInvoice => t('Tax Invoice', 'टैक्स बिल');
  String get newQuote => t('Quotation', 'कोटेशन');
  String get paymentIn => t('Payment In', 'पेमेंट आया');
  String get paymentOut => t('Payment Out', 'पेमेंट दिया');
  String get addExpense => t('Expense', 'खर्च');
  String get addParty => t('Add Party', 'नई पार्टी');
  String get newRetainer => t('Retainer', 'AMC/रिकरिंग');

  // Invoices
  String get billsTitle => t('Bills & Invoices', 'बिल और इनवॉइस');
  String get createBill => t('Create Bill', 'नया बिल बनाएँ');
  String get editBill => t('Edit Bill', 'बिल बदलें');
  String get recordPayment => t('Record Payment', 'पेमेंट दर्ज करें');
  String get markCancelled => t('Cancel Bill', 'बिल रद्द करें');
  String get convertInvoice => t('Convert', 'कन्वर्ट करें');
  String get duplicate => t('Duplicate', 'डुप्लीकेट बनाएँ');
  String get whatsappShare => t('WhatsApp', 'व्हाट्सएप');
  String get subtotal => t('Taxable Value', 'कर योग्य मूल्य');
  String get discount => t('Discount', 'छूट');
  String get gstTotal => t('GST', 'GST कर');
  String get tdsDeducted => t('TDS Deduction', 'TDS कटौती');
  String get roundOff => t('Round Off', 'राउंड ऑफ़');
  String get grandTotal => t('Grand Total', 'कुल राशि');
  String get netReceivable => t('Net Payable', 'शुद्ध देय');
  String get amountPaid => t('Received', 'प्राप्त');
  String get balanceDue => t('Balance Due', 'बकाया राशि');
  String get scanToPay => t('Scan UPI QR to Pay', 'UPI QR से भुगतान करें');

  // Status
  String get statusPaid => t('Paid', 'भुगतान पूर्ण');
  String get statusPartial => t('Partial', 'आंशिक');
  String get statusUnpaid => t('Unpaid', 'बकाया');
  String get statusOverdue => t('Overdue', 'समय समाप्त');
  String get statusCancelled => t('Cancelled', 'रद्द');
  String get statusDraft => t('Draft', 'ड्राफ्ट');

  // Parties
  String get partiesTitle => t('Clients & Vendors', 'क्लाइंट और वेंडर');
  String get customers => t('Clients', 'क्लाइंट');
  String get vendors => t('Vendors', 'वेंडर');
  String get ledger => t('Ledger Statement', 'खाता बही (लेजर)');
  String get sendReminder => t('Remind on WhatsApp', 'WhatsApp रिमाइंडर');

  // Items
  String get itemsTitle => t('Services & Assets', 'सेवाएँ और एसेट्स');
  String get addItem => t('Add Service / Item', 'नई सेवा / आइटम');
  String get lowStock => t('Low Stock', 'कम स्टॉक');
  String get expiringSoon => t('Expiring Soon', 'जल्द एक्सपायर');

  // More / Modules
  String get moreTitle => t('Accounting & Tools', 'अकाउंटिंग और टूल्स');
  String get expensesTitle => t('Expenses', 'खर्च');
  String get cashBankTitle => t('Cash & Bank', 'कैश और बैंक');
  String get recurringTitle => t('Recurring AMC / SaaS', 'रिकरिंग AMC / SaaS');
  String get reportsTitle => t('Business & GST Reports', 'बिज़नेस और GST रिपोर्ट्स');
  String get settingsTitle => t('Settings & Firm Profile', 'सेटिंग्स और फ़र्म प्रोफ़ाइल');
  String get backupTitle => t('Backup & Export', 'बैकअप और एक्सपोर्ट');

  // Settings
  String get language => t('Language', 'भाषा');
  String get switchLang => t('English / हिंदी', 'हिंदी / English');
  String get appLock => t('App PIN Lock', 'ऐप पिन लॉक');
  String get resetDemo => t('Reset Demo Data', 'डेमो डेटा रीसेट करें');
}
