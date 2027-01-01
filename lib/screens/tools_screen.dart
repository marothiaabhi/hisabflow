import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/app_store.dart';
import '../theme/app_theme.dart';
import '../widgets/common_widgets.dart';

class CalcMath {
  /// Returns taxableBase, gstAmount, grandTotal.
  static Map<String, double> gst({
    required double amount,
    required double rate,
    required bool inclusive,
  }) {
    if (amount <= 0) {
      return {'base': 0, 'tax': 0, 'total': 0};
    }
    if (inclusive) {
      final base = amount / (1 + rate / 100);
      final tax = amount - base;
      return {'base': base, 'tax': tax, 'total': amount};
    } else {
      final tax = amount * (rate / 100);
      return {'base': amount, 'tax': tax, 'total': amount + tax};
    }
  }

  /// Returns profit, marginPct, markupPct.
  static Map<String, double> margin({
    required double costPrice,
    required double sellingPrice,
  }) {
    final profit = sellingPrice - costPrice;
    final marginPct = sellingPrice > 0 ? (profit / sellingPrice) * 100 : 0.0;
    final markupPct = costPrice > 0 ? (profit / costPrice) * 100 : 0.0;
    return {'profit': profit, 'marginPct': marginPct, 'markupPct': markupPct};
  }

  /// Standard reducing-balance Loan EMI calculator.
  static Map<String, double> emi({
    required double principal,
    required double annualRatePct,
    required int tenureMonths,
  }) {
    if (principal <= 0 || tenureMonths <= 0) {
      return {'emi': 0, 'interest': 0, 'total': 0};
    }
    final r = annualRatePct / 12 / 100;
    double monthly;
    if (r == 0) {
      monthly = principal / tenureMonths;
    } else {
      final factor = math.pow(1 + r, tenureMonths).toDouble();
      monthly = principal * r * factor / (factor - 1);
    }
    final total = monthly * tenureMonths;
    final interest = total - principal;
    return {'emi': monthly, 'interest': interest, 'total': total};
  }
}

class ToolsScreen extends StatelessWidget {
  const ToolsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppStore>().s;
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: Text(s.t('Business Calculators', 'बिज़नेस कैलकुलेटर')),
          bottom: TabBar(
            tabs: [
              Tab(text: s.t('GST', 'GST')),
              Tab(text: s.t('Margin', 'मार्जिन')),
              Tab(text: s.t('Loan EMI', 'लोन EMI')),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _GstCalcTab(),
            _MarginCalcTab(),
            _EmiCalcTab(),
          ],
        ),
      ),
    );
  }
}

class _GstCalcTab extends StatefulWidget {
  const _GstCalcTab();

  @override
  State<_GstCalcTab> createState() => _GstCalcTabState();
}

class _GstCalcTabState extends State<_GstCalcTab> {
  final _amtCtrl = TextEditingController(text: '10000');
  double _rate = 18;
  bool _inclusive = false;

  @override
  void dispose() {
    _amtCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppStore>().s;
    final amount = double.tryParse(_amtCtrl.text.trim()) ?? 0;
    final res = CalcMath.gst(amount: amount, rate: _rate, inclusive: _inclusive);
    final halfTax = res['tax']! / 2;

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _amtCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: s.t('Amount (₹)', 'राशि (₹)'),
                    prefixIcon: const Icon(Icons.currency_rupee_rounded),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 12),
                SegmentedButton<bool>(
                  segments: [
                    ButtonSegment(
                      value: false,
                      label: Text(s.t('GST Exclusive (+)', 'GST अलग (+)')),
                    ),
                    ButtonSegment(
                      value: true,
                      label: Text(s.t('GST Inclusive', 'GST सहित')),
                    ),
                  ],
                  selected: {_inclusive},
                  onSelectionChanged: (v) =>
                      setState(() => _inclusive = v.first),
                ),
                const SizedBox(height: 12),
                Text(
                  s.t('GST Slab', 'GST दर'),
                  style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textSecondary),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [0.0, 5.0, 12.0, 18.0, 28.0].map((r) {
                    return ChoiceChip(
                      label: Text('${r.toStringAsFixed(0)}%'),
                      selected: _rate == r,
                      onSelected: (_) => setState(() => _rate = r),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _resultRow(
                    s.t('Taxable Base', 'बेस राशि'), Fmt.inr(res['base']!)),
                const Divider(height: 18),
                _resultRow(
                  'CGST (${(_rate / 2).toStringAsFixed(1)}%)',
                  Fmt.inr(halfTax),
                ),
                const SizedBox(height: 6),
                _resultRow(
                  'SGST (${(_rate / 2).toStringAsFixed(1)}%)',
                  Fmt.inr(halfTax),
                ),
                const SizedBox(height: 6),
                _resultRow(
                  'IGST (${_rate.toStringAsFixed(0)}%)',
                  Fmt.inr(res['tax']!),
                  color: AppColors.info,
                ),
                const Divider(height: 20),
                _resultRow(
                  s.t('Final Total', 'कुल राशि'),
                  Fmt.inr(res['total']!),
                  bold: true,
                  color: AppColors.success,
                  fontSize: 18,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _MarginCalcTab extends StatefulWidget {
  const _MarginCalcTab();

  @override
  State<_MarginCalcTab> createState() => _MarginCalcTabState();
}

class _MarginCalcTabState extends State<_MarginCalcTab> {
  final _costCtrl = TextEditingController(text: '45000');
  final _sellCtrl = TextEditingController(text: '54000');

  @override
  void dispose() {
    _costCtrl.dispose();
    _sellCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppStore>().s;
    final cost = double.tryParse(_costCtrl.text.trim()) ?? 0;
    final sell = double.tryParse(_sellCtrl.text.trim()) ?? 0;
    final res = CalcMath.margin(costPrice: cost, sellingPrice: sell);
    final profit = res['profit']!;
    final isLoss = profit < 0;

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                TextField(
                  controller: _costCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: s.t('Purchase / Cost Price (₹)', 'खरीद मूल्य (₹)'),
                    prefixIcon: const Icon(Icons.shopping_cart_outlined),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _sellCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: s.t('Selling Price (₹)', 'बिक्री मूल्य (₹)'),
                    prefixIcon: const Icon(Icons.sell_outlined),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _resultRow(
                  isLoss ? s.t('Net Loss', 'घाटा') : s.t('Net Profit', 'शुद्ध मुनाफ़ा'),
                  Fmt.inr(profit),
                  bold: true,
                  color: isLoss ? AppColors.danger : AppColors.success,
                  fontSize: 18,
                ),
                const Divider(height: 20),
                _resultRow(
                  s.t('Profit Margin %', 'मार्जिन %'),
                  '${res['marginPct']!.toStringAsFixed(2)}%',
                  color: isLoss ? AppColors.danger : AppColors.primary,
                ),
                const SizedBox(height: 8),
                _resultRow(
                  s.t('Markup % on Cost', 'लागत पर मार्कअप %'),
                  '${res['markupPct']!.toStringAsFixed(2)}%',
                  color: AppColors.info,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _EmiCalcTab extends StatefulWidget {
  const _EmiCalcTab();

  @override
  State<_EmiCalcTab> createState() => _EmiCalcTabState();
}

class _EmiCalcTabState extends State<_EmiCalcTab> {
  final _principalCtrl = TextEditingController(text: '500000');
  final _rateCtrl = TextEditingController(text: '10.5');
  final _tenureCtrl = TextEditingController(text: '36');

  @override
  void dispose() {
    _principalCtrl.dispose();
    _rateCtrl.dispose();
    _tenureCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppStore>().s;
    final p = double.tryParse(_principalCtrl.text.trim()) ?? 0;
    final r = double.tryParse(_rateCtrl.text.trim()) ?? 0;
    final m = int.tryParse(_tenureCtrl.text.trim()) ?? 0;
    final res = CalcMath.emi(principal: p, annualRatePct: r, tenureMonths: m);

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                TextField(
                  controller: _principalCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: s.t('Loan Amount (₹)', 'लोन राशि (₹)'),
                    prefixIcon: const Icon(Icons.account_balance_outlined),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _rateCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        decoration: InputDecoration(
                          labelText: s.t('Interest % p.a.', 'ब्याज दर %'),
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _tenureCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: s.t('Months', 'महीने'),
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _resultRow(
                  s.t('Monthly EMI', 'मासिक EMI'),
                  Fmt.inr(res['emi']!),
                  bold: true,
                  color: AppColors.primary,
                  fontSize: 20,
                ),
                const Divider(height: 20),
                _resultRow(s.t('Principal', 'मूलधन'), Fmt.inr(p)),
                const SizedBox(height: 8),
                _resultRow(
                  s.t('Total Interest', 'कुल ब्याज'),
                  Fmt.inr(res['interest']!),
                  color: AppColors.warning,
                ),
                const Divider(height: 20),
                _resultRow(
                  s.t('Total Payable', 'कुल देय राशि'),
                  Fmt.inr(res['total']!),
                  bold: true,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

Widget _resultRow(
  String label,
  String value, {
  bool bold = false,
  Color? color,
  double fontSize = 14.5,
}) {
  return Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Expanded(
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
            color: bold ? AppColors.textPrimary : AppColors.textSecondary,
          ),
        ),
      ),
      Text(
        value,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: bold ? FontWeight.w900 : FontWeight.w700,
          color: color ?? AppColors.textPrimary,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    ],
  );
}
