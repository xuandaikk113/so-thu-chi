import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../blocks.dart';
import '../models.dart';
import '../stats.dart';
import '../store.dart';
import '../text.dart';
import '../theme.dart';
import '../widgets.dart';

enum _Sort {
  date('Mặc định (theo ngày)'),
  high('Tiền: cao → thấp'),
  low('Tiền: thấp → cao'),
  category('Gom theo danh mục');

  const _Sort(this.label);
  final String label;
}

/// Một thẻ trong danh sách.
typedef _Group = ({String title, List<Record> records});

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.store});
  final AppStore store;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Period _month = periodOf(PeriodType.month, clock());

  // Không lưu: mở lại app thì về mặc định, để khỏi quên là đang xếp kiểu khác.
  _Sort _sort = _Sort.date;

  Widget _sortButton() => MenuAnchor(
        alignmentOffset: const Offset(-160, 4),
        menuChildren: [
          for (final s in _Sort.values)
            Semantics(
              selected: s == _sort,
              child: MenuItemButton(
                leadingIcon: Icon(PhosphorIconsBold.check,
                    size: 18, color: s == _sort ? context.scheme.primary : Colors.transparent),
                onPressed: () {
                  Cascade.replay(context);
                  setState(() => _sort = s);
                },
                child: Text(s.label, style: TextStyle(fontWeight: s == _sort ? FontWeight.w700 : null)),
              ),
            ),
        ],
        builder: (_, menu, _) => Tooltip(
          message: 'Sắp xếp',
          child: Semantics(
            button: true,
            child: Block(
              edge: context.colors.brandEdge,
              onTap: () => menu.isOpen ? menu.close() : menu.open(),
              child: SizedBox.square(
                dimension: 40,
                // Chấm nhỏ báo đang không xếp theo mặc định.
                child: Badge(
                  isLabelVisible: _sort != _Sort.date,
                  smallSize: 9,
                  backgroundColor: context.colors.expense,
                  alignment: const Alignment(0.75, -0.75),
                  child: const Center(child: Icon(PhosphorIconsBold.sortAscending, size: 20)),
                ),
              ),
            ),
          ),
        ),
      );

  List<_Group> _groups(List<Record> records) {
    if (_sort == _Sort.category) {
      return [
        for (final g in byMostUsed(records))
          (title: '${widget.store.categories[g.categoryId]!.name} · ${g.records.length} khoản', records: g.records),
      ];
    }
    if (_sort != _Sort.date) {
      // shortcut: một thẻ dựng hết các khoản trong tháng, tách nhỏ khi có tháng quá vài trăm khoản.
      return [(title: '${records.length} khoản', records: byAmount(records, ascending: _sort == _Sort.low))];
    }
    final days = <String, List<Record>>{};
    for (final r in records) {
      (days[r.date] ??= []).add(r);
    }
    return [for (final e in days.entries) (title: dayLabel(DateTime.parse(e.key)), records: e.value)];
  }

  void _go(Period month) {
    Cascade.replay(context, month.start.compareTo(_month.start));
    setState(() => _month = month);
  }

  Future<void> _pickMonth() async {
    final m = await showModalBottomSheet<DateTime>(context: context, builder: (_) => _MonthPicker(_month.start));
    if (m != null && mounted) _go(periodOf(PeriodType.month, m));
  }

  Widget _arrow(String label, IconData icon, int step) => Tooltip(
        message: label,
        child: Semantics(
          button: true,
          child: Block(
            edge: context.colors.brandEdge,
            onTap: () => _go(_month.shift(step)),
            child: SizedBox(width: 48, height: 44, child: Icon(icon, size: 20)),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: widget.store,
        builder: (context, _) {
          final store = widget.store;
          int total(Iterable<Record> l, Kind k) => sumOf(l.where((r) => store.categories[r.categoryId]!.kind == k));
          final records = store.records.where((r) => _month.contains(r.date)).toList();
          final expense = total(records, Kind.expense), income = total(records, Kind.income);
          final groups = records.isEmpty ? const <_Group>[] : _groups(records);
          final small = TextStyle(color: context.colors.muted, fontSize: 13);
          return Scaffold(
            appBar: GradientBar(
              title: const Text('Sổ Thu Chi'),
              actions: [_sortButton(), const SizedBox(width: 16)],
              bottom: PreferredSize(
                preferredSize: Size.fromHeight(100 + MediaQuery.textScalerOf(context).scale(48)),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
                  child: Column(
                    children: [
                      SizedBox(
                        height: 48,
                        child: Row(spacing: 10, children: [
                          _arrow('Tháng trước', PhosphorIconsBold.caretLeft, -1),
                          Expanded(
                            child: Semantics(
                              button: true,
                              child: Block(
                                edge: context.colors.brandEdge,
                                onTap: _pickMonth,
                                child: Center(
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Row(spacing: 8, children: [
                                      Text('Tháng ${_month.start.month}/${_month.start.year}',
                                          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
                                      const Icon(PhosphorIconsBold.caretDown, size: 14),
                                    ]),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          _arrow('Tháng sau', PhosphorIconsBold.caretRight, 1),
                        ]),
                      ),
                      const SizedBox(height: 12),
                      StatTiles({
                        'Chi': money(expense),
                        'Thu': money(income),
                        'Số dư': money(income - expense),
                      }),
                    ],
                  ),
                ),
              ),
            ),
            body: records.isEmpty
                ? const EmptyState('Chưa có khoản nào trong tháng này')
                : ListView.builder(
                      key: ValueKey((_month.start, _sort)),
                      padding: const EdgeInsets.only(top: 16, bottom: 24),
                      itemCount: groups.length,
                      itemBuilder: (_, i) {
                        final group = groups[i];
                        final out = total(group.records, Kind.expense), into = total(group.records, Kind.income);
                        return SoftCard(
                          key: ValueKey(group.title),
                          order: i,
                          child: Column(children: [
                            Container(
                              color: context.colors.soft,
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                              width: double.infinity,
                              child: Wrap(alignment: WrapAlignment.spaceBetween, spacing: 12, children: [
                                Text(group.title, style: small),
                                Text(
                                    [if (into > 0) 'Thu ${money(into)}', if (out > 0) 'Chi ${money(out)}'].join('   '),
                                    style: small),
                              ]),
                            ),
                            for (final r in group.records) RecordTile(r, store, showDate: _sort != _Sort.date),
                          ]),
                        );
                      },
                    ),
          );
        },
      );
}

class _MonthPicker extends StatefulWidget {
  const _MonthPicker(this.initial);
  final DateTime initial;

  @override
  State<_MonthPicker> createState() => _MonthPickerState();
}

class _MonthPickerState extends State<_MonthPicker> {
  late int _year = widget.initial.year;
  bool _chosen(int m) => _year == widget.initial.year && m == widget.initial.month;

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                      tooltip: 'Năm trước',
                      onPressed: () => setState(() => _year--),
                      icon: const Icon(PhosphorIconsRegular.caretLeft)),
                  Text('$_year', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                  IconButton(
                      tooltip: 'Năm sau',
                      onPressed: () => setState(() => _year++),
                      icon: const Icon(PhosphorIconsRegular.caretRight)),
                ],
              ),
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 4,
                childAspectRatio: 1.8,
                children: [
                  for (var m = 1; m <= 12; m++)
                    TextButton(
                      style: TextButton.styleFrom(
                          foregroundColor: _chosen(m) ? onBrand : context.scheme.onSurface,
                          backgroundColor: _chosen(m) ? brandGradient.colors.first : null),
                      onPressed: () => Navigator.pop(context, DateTime(_year, m)),
                      child: Text('Th $m'),
                    ),
                ],
              ),
            ],
          ),
        ),
      );
}
