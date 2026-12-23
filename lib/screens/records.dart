import 'package:flutter/material.dart';

import '../blocks.dart';
import '../models.dart';
import '../stats.dart';
import '../store.dart';
import '../text.dart';
import '../widgets.dart';

String periodLabel(Period p) => switch (p.type) {
      PeriodType.day => dayLabel(p.start),
      PeriodType.month => monthLabel(p.start),
      PeriodType.year => tr('${p.start.year}', 'Năm ${p.start.year}'),
      _ => '${fullDate(p.start)} – ${fullDate(p.end)}',
    };

/// Các khoản của một loại trong kỳ, có thể chỉ một danh mục.
class RecordsScreen extends StatelessWidget {
  const RecordsScreen({super.key, required this.store, required this.kind, required this.period, this.categoryId});
  final AppStore store;
  final Kind kind;
  final Period period;
  final int? categoryId;

  @override
  Widget build(BuildContext context) => StoreBuilder(
        store: store,
        builder: (context) {
          final list = within(store.records, period)
              .where((r) =>
                  store.categories[r.categoryId]!.kind == kind && (categoryId == null || r.categoryId == categoryId))
              .toList();
          return Scaffold(
            appBar: GradientBar(
                title: Text(categoryId == null
                    ? tr(kindLabels[kind]!, 'Khoản ${kindLabels[kind]!.toLowerCase()}')
                    : store.categories[categoryId]?.label ?? '')),
            body: Column(
              children: [
                SoftCard(
                  margin: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(children: [
                    Stat(periodLabel(period), entries(list.length)),
                    const SizedBox(width: 12),
                    Stat(tr('Total', 'Tổng'), money(sumOf(list))),
                  ]),
                ),
                Expanded(
                  child: list.isEmpty
                      ? EmptyState(tr('No entries left', 'Không còn khoản nào'))
                      : CustomScrollView(slivers: [
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 38),
                            sliver: DecoratedSliver(
                              decoration: cardDecoration(context),
                              sliver: SliverList.builder(
                                itemCount: list.length,
                                itemBuilder: (_, i) => RecordTile(list[i], store, showDate: true),
                              ),
                            ),
                          ),
                        ]),
                ),
              ],
            ),
          );
        },
      );
}

Future<void> openRecords(BuildContext context, AppStore store, Kind kind, Period period, [int? categoryId]) =>
    Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => RecordsScreen(store: store, kind: kind, period: period, categoryId: categoryId)));
