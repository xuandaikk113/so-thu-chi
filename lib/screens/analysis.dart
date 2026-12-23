import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../blocks.dart';
import '../models.dart';
import '../stats.dart';
import '../store.dart';
import '../text.dart';
import '../theme.dart';
import '../widgets.dart';
import 'records.dart';

/// Thẻ Phân tích. Phần nào không áp dụng cho kỳ đang chọn thì ẩn.
class AnalysisView extends StatelessWidget {
  const AnalysisView({super.key, required this.store, required this.kind, required this.period, required this.empty});

  final AppStore store;
  final Kind kind;
  final Period period;
  final String empty;

  Category _category(int id) => store.categories[id]!;
  String get _verb => kind == Kind.expense ? tr('Spending', 'Chi') : tr('Income', 'Thu');
  Color _color(BuildContext context) => kind == Kind.expense ? context.colors.expense : context.colors.income;

  @override
  Widget build(BuildContext context) {
    final now = clock();
    final all = store.records.where((r) => _category(r.categoryId).kind == kind).toList();
    final list = within(all, period);
    final changes = categoryChanges(all, period, now);
    final weekdays = weekdayAverages(all, period, now);
    return ListView(
      padding: const EdgeInsets.only(top: 4, bottom: 24),
      children: [
        if (list.isEmpty)
          Padding(padding: const EdgeInsets.only(bottom: 14), child: EmptyState(empty))
        else ...[
          _insights(all, list, changes, now),
          if (period.days > 1 && comparison(period, now) != null) _pace(context, all, now),
          if (changes.isNotEmpty) _changes(context, changes, now),
          _mostUsed(context, list),
          if (weekdays != null) _weekdays(context, weekdays),
          ChartCard(
            order: 5,
            title: tr('Largest entries', 'Khoản lớn nhất'),
            child: ListTileTheme.merge(
              contentPadding: EdgeInsets.zero,
              child: Column(children: [for (final r in largest(list)) RecordTile(r, store, showDate: true)]),
            ),
          ),
        ],
        _sixMonths(context, now),
      ],
    );
  }

  Widget _insights(List<Record> all, List<Record> list, List<({int categoryId, int delta, bool isNew})> changes,
      DateTime now) {
    final change = changePercent(all, period, now);
    final up = changes.where((c) => c.delta > 0).firstOrNull;
    final top = byCategory(list).first;
    final than = ongoing(period, now) ? tr('the same point last period', 'cùng thời điểm kỳ trước') : tr('the previous period', 'kỳ trước');
    final lines = [
      if (change != null)
        change.abs() < 1
            ? (PhosphorIconsBold.equals, tr('$_verb is about the same as $than.', '$_verb gần như bằng $than.'))
            : (
                change > 0 ? PhosphorIconsBold.trendUp : PhosphorIconsBold.trendDown,
                tr('$_verb is ${change.abs().round()}% ${change > 0 ? 'higher' : 'lower'} than $than.',
                    '$_verb ${change > 0 ? 'nhiều' : 'ít'} hơn ${change.abs().round()}% so với $than.')
              ),
      if (up != null)
        (PhosphorIconsBold.arrowUp, tr('${_category(up.categoryId).label} rose the most: +${money(up.delta)}.',
            '${_category(up.categoryId).label} tăng nhiều nhất: +${money(up.delta)}.')),
      (
        PhosphorIconsBold.chartPieSlice,
        tr('${_category(top.categoryId).label} is the largest: ${percent(top.share)} of total ${_verb.toLowerCase()}.',
            '${_category(top.categoryId).label} chiếm nhiều nhất: ${percent(top.share)} tổng ${_verb.toLowerCase()}.')
      ),
    ];
    return SoftCard(
      brand: true,
      padding: const EdgeInsets.all(16),
      child: Column(
        spacing: 10,
        children: [
          for (final (icon, text) in lines)
            Row(crossAxisAlignment: CrossAxisAlignment.start, spacing: 10, children: [
              Icon(icon, size: 20),
              Expanded(child: Text(text, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600))),
            ]),
        ],
      ),
    );
  }

  Widget _pace(BuildContext context, List<Record> all, DateTime now) {
    final p = pace(all, period, now);
    final color = _color(context), muted = context.colors.muted;
    final forecast = kind == Kind.expense ? p.forecast : null;
    final yearly = period.type == PeriodType.year;
    final points = yearly ? 12 : p.previous.length > period.days ? p.previous.length : period.days;
    // Tháng, hoặc khoảng tự chọn không quá 31 ngày: điểm neo là những ngày thật sự có khoản.
    final daily = period.type != PeriodType.week && points <= 31 && !yearly;
    // Nhãn dưới trục: đủ 7 thứ, đủ 12 tháng; trong tháng thì ngày 1 và mỗi 5 ngày để chữ không dính nhau.
    String label(int i) {
      final d = DateTime(period.start.year, period.start.month, period.start.day + i);
      switch (period.type) {
        case PeriodType.week:
          return weekdaysShort[i];
        case PeriodType.year:
          return '${i + 1}';
        case PeriodType.month:
          return (i == 0 || i % 5 == 4) && !d.isAfter(period.end) ? shortDate(d) : '';
        default:
          return i % (points / 5).ceil() != 0 || d.isAfter(period.end) ? '' : shortDate(d);
      }
    }

    LineChartBarData line(List<int> values, Color c, double t, {bool dashed = false}) => LineChartBarData(
          spots: [for (final (i, v) in values.indexed) FlSpot(i.toDouble(), v * t)],
          color: c,
          barWidth: dashed ? 2 : daily ? 3 : 4,
          isStrokeCapRound: true,
          dashArray: dashed ? [6, 5] : null,
          dotData: FlDotData(
            // Kỳ này có thêm điểm ở hôm nay.
            checkToShowDot: (s, _) {
              final i = s.x.toInt();
              if (!dashed && i == values.length - 1) return true;
              return daily ? !dashed && values[i] > (i == 0 ? 0 : values[i - 1]) : label(i).isNotEmpty;
            },
            getDotPainter: (_, _, _, _) => dashed
                ? FlDotCirclePainter(radius: 2.5, color: c, strokeWidth: 0)
                : FlDotCirclePainter(
                    radius: daily ? 2.5 : 4,
                    color: context.colors.card,
                    strokeWidth: daily ? 2 : 2.5,
                    strokeColor: c),
          ),
          belowBarData: BarAreaData(
            show: !dashed,
            gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [c.withValues(alpha: 0.3), c.withValues(alpha: 0)]),
          ),
        );
    final top = [p.current.last, p.previous.last, 1].reduce((a, b) => a > b ? a : b).toDouble();
    return ChartCard(
      order: 1,
      title: kind == Kind.expense ? tr('Spending pace', 'Nhịp chi tiêu') : tr('Income pace', 'Nhịp thu'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          Wrap(spacing: 16, runSpacing: 4, children: [
            _legend(context, color, '${tr('This period', 'Kỳ này')}: ${money(p.current.last)}'),
            _legend(context, muted, '${tr('Last period', 'Kỳ trước')}: ${money(p.previous.last)}', dashed: true),
          ]),
          Semantics(
            label: tr(
                'Running total by ${yearly ? 'month' : 'day'}. This period ${money(p.current.last)}, whole last period ${money(p.previous.last)}',
                'Cộng dồn theo ${yearly ? 'tháng' : 'ngày'}. Kỳ này ${money(p.current.last)}, trọn kỳ trước ${money(p.previous.last)}'),
            child: SizedBox(
              height: 180,
              child: Grow(
                builder: (context, t) => LineChart(
                  duration: Duration.zero,
                  LineChartData(
                    minX: 0,
                    maxX: (points - 1).toDouble(),
                    minY: 0,
                    maxY: top * 1.1,
                    borderData: FlBorderData(show: false),
                    // Mỗi vạch dọc là một ngày, kỳ Năm là một tháng.
                    gridData: _grid(context, top).copyWith(
                      drawVerticalLine: true,
                      verticalInterval: 1,
                      getDrawingVerticalLine: (_) =>
                          FlLine(color: context.colors.line.withValues(alpha: 0.6), strokeWidth: 1),
                    ),
                    titlesData: _titles(context, top, label),
                    lineTouchData: LineTouchData(
                      touchTooltipData: LineTouchTooltipData(
                        fitInsideHorizontally: true,
                        fitInsideVertically: true,
                        getTooltipColor: (_) => Colors.black87,
                        getTooltipItems: (spots) => [
                          for (final s in spots)
                            LineTooltipItem(
                                '${s.barIndex == 0 ? tr('Last period', 'Kỳ trước') : tr('This period', 'Kỳ này')}, ${yearly ? tr('month', 'tháng') : tr('day', 'ngày')} ${s.x.toInt() + 1}: ${money(s.y.toInt())}',
                                const TextStyle(color: Colors.white, fontSize: 12)),
                        ],
                      ),
                    ),
                    lineBarsData: [line(p.previous, muted, t, dashed: true), line(p.current, color, t)],
                  ),
                ),
              ),
            ),
          ),
          if (forecast != null)
            Text(tr('Expected by the end of the period: about ${money(forecast)} (estimated from last period).',
                    'Dự kiến hết kỳ khoảng ${money(forecast)} (ước tính theo kỳ trước).'),
                style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  Widget _changes(BuildContext context, List<({int categoryId, int delta, bool isNew})> changes, DateTime now) =>
      ChartCard(
        order: 2,
        title: tr('Changes by category', 'Tăng giảm theo danh mục'),
        child: Column(children: [
          for (final c in changes.take(5))
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CategoryIcon(_category(c.categoryId)),
              title: Text(_category(c.categoryId).label, maxLines: 2, overflow: TextOverflow.ellipsis),
              subtitle: c.isNew ? Text(tr('new', 'mới'), style: TextStyle(color: context.colors.muted)) : null,
              trailing: Row(mainAxisSize: MainAxisSize.min, spacing: 6, children: [
                TrailingMoney('${c.delta > 0 ? '+' : '-'}${money(c.delta.abs())}',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: context.scheme.onSurface)),
                Icon(c.delta > 0 ? PhosphorIconsBold.arrowUp : PhosphorIconsBold.arrowDown,
                    size: 18, color: c.delta > 0 ? context.colors.expense : context.colors.income),
              ]),
              onTap: () => openRecords(context, store, kind,
                  ongoing(period, now) ? comparison(period, now)!.current : period, c.categoryId),
            ),
        ]),
      );

  Widget _weekdays(BuildContext context, List<int> averages) {
    final top = [...averages, 1].reduce((a, b) => a > b ? a : b).toDouble();
    return ChartCard(
      order: 4,
      title: tr('Average by weekday', 'Trung bình theo thứ'),
      child: Semantics(
        label: [for (final (i, v) in averages.indexed) '${weekdaysShort[i]} ${money(v)}'].join(', '),
        child: SizedBox(
          height: 170,
          child: Grow(
            builder: (context, t) => BarChart(
              duration: Duration.zero,
              BarChartData(
                maxY: top * 1.1,
                borderData: FlBorderData(show: false),
                gridData: _grid(context, top),
                titlesData: _titles(context, top, (i) => weekdaysShort[i]),
                barTouchData: _tooltip((g, _) => '${weekdaysShort[g]}\n${money(averages[g])}'),
                barGroups: [
                  for (final (i, v) in averages.indexed)
                    BarChartGroupData(x: i, barRods: [_rod(v * t, _color(context), 22)]),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _mostUsed(BuildContext context, List<Record> list) => ChartCard(
        order: 3,
        title: tr('Most frequent categories', 'Danh mục xuất hiện nhiều'),
        child: Column(children: [
          for (final g in byMostUsed(list).take(5))
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CategoryIcon(_category(g.categoryId)),
              title: Text(_category(g.categoryId).label, maxLines: 2, overflow: TextOverflow.ellipsis),
              subtitle: Text(entries(g.records.length)),
              trailing: TrailingMoney(money(sumOf(g.records)),
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: context.scheme.onSurface)),
              onTap: () => openRecords(context, store, kind, period, g.categoryId),
            ),
        ]),
      );

  Widget _sixMonths(BuildContext context, DateTime now) {
    final months = sixMonths(store.records, (r) => _category(r.categoryId).kind, period, now);
    final top = [for (final m in months) ...[m.income, m.expense], 1].reduce((a, b) => a > b ? a : b).toDouble();
    final c = context.colors, last = months.last;
    final saved = last.income - last.expense;
    return ChartCard(
      order: 6,
      title: tr('Income and expense, 6 months', 'Thu và chi 6 tháng'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 10,
        children: [
          Wrap(spacing: 16, runSpacing: 4, children: [
            _legend(context, c.income, tr('Income (left bar)', 'Thu (cột trái)')),
            _legend(context, c.expense, tr('Expense (right bar)', 'Chi (cột phải)')),
          ]),
          Semantics(
            label: [
              for (final m in months) tr('${monthLabel(m.month)}: income ${money(m.income)}, expense ${money(m.expense)}',
                    'Tháng ${m.month.month}: thu ${money(m.income)}, chi ${money(m.expense)}')
            ].join('. '),
            child: SizedBox(
              height: 180,
              child: Grow(
                builder: (context, t) => BarChart(
                  duration: Duration.zero,
                  BarChartData(
                    maxY: top * 1.1,
                    borderData: FlBorderData(show: false),
                    gridData: _grid(context, top),
                    titlesData: _titles(context, top, (i) => monthShort(months[i].month.month)),
                    barTouchData: _tooltip((g, rod) => '${monthLabel(months[g].month)}\n'
                        '${rod == 0 ? '${kindLabels[Kind.income]} ${money(months[g].income)}' : '${kindLabels[Kind.expense]} ${money(months[g].expense)}'}'),
                    barGroups: [
                      for (final (i, m) in months.indexed)
                        BarChartGroupData(
                            x: i, barsSpace: 3, barRods: [_rod(m.income * t, c.income, 12), _rod(m.expense * t, c.expense, 12)]),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Row(children: [
            Stat(tr('Balance, ${monthShort(last.month.month)}', 'Số dư tháng ${last.month.month}'), money(saved)),
            const SizedBox(width: 12),
            Stat(tr('Saved', 'Để dành'), last.income == 0 ? '—' : percent(saved / last.income)),
          ]),
        ],
      ),
    );
  }
}

BarChartRodData _rod(double value, Color color, double width) => BarChartRodData(
    toY: value,
    width: width,
    gradient: barGradient(color),
    borderRadius: const BorderRadius.vertical(top: Radius.circular(8)));

BarTouchData _tooltip(String Function(int group, int rod) text) => BarTouchData(
      touchTooltipData: BarTouchTooltipData(
        fitInsideHorizontally: true,
        fitInsideVertically: true,
        getTooltipColor: (_) => Colors.black87,
        getTooltipItem: (g, _, _, rod) =>
            BarTooltipItem(text(g.x, rod), const TextStyle(color: Colors.white, fontSize: 12)),
      ),
    );

FlGridData _grid(BuildContext context, double top) => FlGridData(
      drawVerticalLine: false,
      horizontalInterval: top / 2,
      getDrawingHorizontalLine: (_) => FlLine(color: context.colors.line, strokeWidth: 1),
    );

FlTitlesData _titles(BuildContext context, double top, String Function(int) bottom) {
  final style = TextStyle(fontSize: 11, color: context.colors.muted);
  return FlTitlesData(
    topTitles: const AxisTitles(),
    rightTitles: const AxisTitles(),
    leftTitles: AxisTitles(
      sideTitles: SideTitles(
        showTitles: true,
        reservedSize: 52,
        interval: top / 2,
        maxIncluded: false,
        getTitlesWidget: (v, _) => Text(shortMoney(v), style: style),
      ),
    ),
    bottomTitles: AxisTitles(
      sideTitles: SideTitles(
        showTitles: true,
        reservedSize: 24,
        interval: 1,
        getTitlesWidget: (v, _) =>
            Padding(padding: const EdgeInsets.only(top: 6), child: Text(bottom(v.toInt()), style: style)),
      ),
    ),
  );
}

Widget _legend(BuildContext context, Color color, String text, {bool dashed = false}) => Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 6,
      children: [
        for (var i = 0; i < (dashed ? 2 : 1); i++)
          Container(
              width: dashed ? 7 : 18,
              height: 5,
              decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
        Flexible(child: Text(text, style: TextStyle(fontSize: 13, color: context.colors.muted))),
      ],
    );
