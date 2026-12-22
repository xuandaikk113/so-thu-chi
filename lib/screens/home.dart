import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../models.dart';
import '../stats.dart';
import '../store.dart';
import '../text.dart';
import '../widgets.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.store});
  final AppStore store;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Period _month = periodOf(PeriodType.month, DateTime.now());

  Future<void> _pickMonth() async {
    final m = await showModalBottomSheet<DateTime>(context: context, builder: (_) => _MonthPicker(_month.start));
    if (m != null && mounted) setState(() => _month = periodOf(PeriodType.month, m));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: widget.store,
        builder: (context, _) {
          final store = widget.store;
          int total(Iterable<Record> l, Kind k) => sumOf(l.where((r) => store.categories[r.categoryId]!.kind == k));
          final records = store.records.where((r) => _month.contains(r.date)).toList();
          final expense = total(records, Kind.expense), income = total(records, Kind.income);
          final days = <String, List<Record>>{};
          for (final r in records) {
            (days[r.date] ??= []).add(r);
          }
          final rows = <Object>[
            for (final e in days.entries) ...[e, ...e.value],
          ];
          return Scaffold(
            appBar: AppBar(
              title: const Text('Sổ Thu Chi'),
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(104),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          IconButton(
                              tooltip: 'Tháng trước',
                              onPressed: () => setState(() => _month = _month.shift(-1)),
                              icon: const Icon(PhosphorIconsRegular.caretLeft)),
                          TextButton.icon(
                            onPressed: _pickMonth,
                            iconAlignment: IconAlignment.end,
                            icon: const Icon(PhosphorIconsRegular.caretDown, size: 16, color: Colors.black),
                            label: Text('Tháng ${_month.start.month}/${_month.start.year}',
                                style: const TextStyle(
                                    color: Colors.black, fontSize: 17, fontWeight: FontWeight.w600)),
                          ),
                          IconButton(
                              tooltip: 'Tháng sau',
                              onPressed: () => setState(() => _month = _month.shift(1)),
                              icon: const Icon(PhosphorIconsRegular.caretRight)),
                        ],
                      ),
                      Row(children: [
                        Stat('Chi', money(expense)),
                        const SizedBox(width: 12),
                        Stat('Thu', money(income)),
                        const SizedBox(width: 12),
                        Stat('Số dư', money(income - expense)),
                      ]),
                    ],
                  ),
                ),
              ),
            ),
            body: rows.isEmpty
                ? const EmptyState('Chưa có khoản nào trong tháng này')
                : ListView.builder(
                    padding: const EdgeInsets.only(bottom: 32),
                    itemCount: rows.length,
                    itemBuilder: (_, i) {
                      final row = rows[i];
                      if (row is Record) return RecordTile(row, store);
                      final day = row as MapEntry<String, List<Record>>;
                      final out = total(day.value, Kind.expense), into = total(day.value, Kind.income);
                      return Container(
                        color: const Color(0xFFF6F6F7),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        child: Row(children: [
                          Expanded(
                              child: Text(dayLabel(DateTime.parse(day.key)),
                                  style: const TextStyle(color: muted, fontSize: 13))),
                          Text([if (into > 0) 'Thu ${money(into)}', if (out > 0) 'Chi ${money(out)}'].join('   '),
                              style: const TextStyle(color: muted, fontSize: 13)),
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
                          foregroundColor: Colors.black,
                          backgroundColor:
                              _year == widget.initial.year && m == widget.initial.month ? brand : null),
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
