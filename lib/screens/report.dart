import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../blocks.dart';
import '../models.dart';
import '../stats.dart';
import '../text.dart';
import '../theme.dart';
import '../widgets.dart';

/// Nút chọn năm trên đầu trang; null là tất cả các năm.
class YearButton extends StatelessWidget {
  const YearButton({super.key, required this.years, required this.value, required this.onChanged});
  final List<int> years;
  final int? value;
  final ValueChanged<int?> onChanged;

  static String _label(int? year) => year == null ? tr('All years', 'Tất cả') : '$year';

  @override
  Widget build(BuildContext context) => MenuAnchor(
        alignmentOffset: const Offset(0, 4),
        menuChildren: [
          for (final y in [null, ...years])
            Semantics(
              selected: y == value,
              child: MenuItemButton(
                leadingIcon: Icon(PhosphorIconsBold.check,
                    size: 18, color: y == value ? context.scheme.primary : Colors.transparent),
                onPressed: () => onChanged(y),
                child: Text(_label(y), style: TextStyle(fontWeight: y == value ? FontWeight.w700 : null)),
              ),
            ),
        ],
        builder: (_, menu, _) => Tooltip(
          message: tr('Choose year', 'Chọn năm'),
          child: Semantics(
            button: true,
            child: Block(
              edge: context.colors.brandEdge,
              onTap: () => menu.isOpen ? menu.close() : menu.open(),
              child: SizedBox(
                height: 44,
                child: Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(spacing: 6, children: [
                      Text(_label(value), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                      const Icon(PhosphorIconsBold.caretDown, size: 14),
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

/// Thẻ Báo cáo: chi, thu, số dư từng tháng, mỗi năm một thẻ.
class ReportView extends StatelessWidget {
  const ReportView({super.key, required this.months, required this.year, required this.onYear, required this.onMonth});
  final List<MonthTotals> months; // mới nhất trước
  final int? year;
  final ValueChanged<int> onYear;
  final ValueChanged<MonthTotals> onMonth;

  @override
  Widget build(BuildContext context) {
    final years = <int, List<MonthTotals>>{};
    for (final m in months) {
      if (year == null || m.month.year == year) (years[m.month.year] ??= []).add(m);
    }
    if (years.isEmpty) return EmptyState(tr('No entries yet', 'Chưa có khoản nào'));
    final all = _sum(years.values.expand((l) => l));
    final groups = years.entries.toList();
    return ListView.builder(
      padding: const EdgeInsets.only(top: 14, bottom: 24),
      itemCount: groups.length + 1,
      itemBuilder: (context, i) {
        if (i == 0) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: StatTiles({
              kindLabels[Kind.expense]!: money(all.expense),
              kindLabels[Kind.income]!: money(all.income),
              tr('Balance', 'Số dư'): money(all.income - all.expense),
            }),
          );
        }
        final MapEntry(key: y, value: list) = groups[i - 1];
        return SoftCard(
          key: ValueKey('year$y'),
          order: i,
          child: Column(children: [
            ColoredBox(
              color: context.colors.soft,
              child: _row(['$y', kindLabels[Kind.expense]!, kindLabels[Kind.income]!, tr('Balance', 'Số dư')],
                  TextStyle(fontSize: 13, color: context.colors.muted), 8),
            ),
            // Đang xem một năm thì tổng của năm đã nằm ở ba ô trên đầu.
            if (year == null)
              InkWell(
                onTap: () => onYear(y),
                child: _totals(tr('Total', 'Cả năm'), _sum(list), FontWeight.w700),
              ),
            for (final m in list) ...[
              Divider(height: 1, color: context.colors.line),
              InkWell(
                onTap: () => onMonth(m),
                child: _totals(monthShort(m.month.month), (expense: m.expense, income: m.income)),
              ),
            ],
          ]),
        );
      },
    );
  }

  static ({int expense, int income}) _sum(Iterable<MonthTotals> l) =>
      l.fold((expense: 0, income: 0), (s, m) => (expense: s.expense + m.expense, income: s.income + m.income));

  Widget _totals(String label, ({int expense, int income}) t, [FontWeight? weight]) => _row(
      [label, money(t.expense), money(t.income), money(t.income - t.expense)],
      TextStyle(fontSize: 15, fontWeight: weight),
      14);

  Widget _row(List<String> cells, TextStyle style, double vertical) => Padding(
        padding: EdgeInsets.symmetric(horizontal: 14, vertical: vertical),
        child: Row(spacing: 8, children: [
          for (final (i, text) in cells.indexed)
            Expanded(
              flex: i == 0 ? 2 : 3,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: i == 0 ? Alignment.centerLeft : Alignment.centerRight,
                child: Text(text, maxLines: 1, style: style),
              ),
            ),
        ]),
      );
}
