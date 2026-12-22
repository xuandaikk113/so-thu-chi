import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../models.dart';
import '../stats.dart';
import '../store.dart';
import '../text.dart';
import '../widgets.dart';

const _typeLabels = {
  PeriodType.day: 'Ngày',
  PeriodType.week: 'Tuần',
  PeriodType.month: 'Tháng',
  PeriodType.year: 'Năm',
  PeriodType.custom: 'Tùy chọn',
};

String periodLabel(Period p) => switch (p.type) {
      PeriodType.day => dayLabel(p.start),
      PeriodType.month => 'Tháng ${p.start.month}/${p.start.year}',
      PeriodType.year => 'Năm ${p.start.year}',
      _ => '${fullDate(p.start)} – ${fullDate(p.end)}',
    };

String _percent(double share) => '${(share * 100).toStringAsFixed(1).replaceAll('.', ',')}%';

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key, required this.store});
  final AppStore store;

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  Kind _kind = Kind.expense;
  Period _period = periodOf(PeriodType.month, DateTime.now());

  List<Record> _in(Period p) => widget.store.records
      .where((r) => p.contains(r.date) && widget.store.categories[r.categoryId]!.kind == _kind)
      .toList();

  Future<void> _pickRange() async {
    final r = await showDateRangePicker(
      context: context,
      initialDateRange: DateTimeRange(start: _period.start, end: _period.end),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100, 12, 31),
    );
    if (r != null && mounted) setState(() => _period = Period(PeriodType.custom, r.start, r.end));
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
        context: context, initialDate: _period.start, firstDate: DateTime(2000), lastDate: DateTime(2100, 12, 31));
    if (d != null && mounted) setState(() => _period = periodOf(_period.type, d));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: widget.store,
        builder: (context, _) {
          final records = _in(_period);
          return Scaffold(
            appBar: AppBar(
              title: SizedBox(
                width: 220,
                child: Segments(items: kindLabels, value: _kind, onChanged: (k) => setState(() => _kind = k)),
              ),
            ),
            body: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Segments(
                    items: _typeLabels,
                    value: _period.type,
                    onChanged: (t) {
                      if (t == PeriodType.custom) {
                        _pickRange();
                      } else {
                        setState(() => _period = periodOf(t, DateTime.now()));
                      }
                    },
                  ),
                ),
                Row(
                  children: [
                    IconButton(
                        tooltip: 'Kỳ trước',
                        onPressed: () => setState(() => _period = _period.shift(-1)),
                        icon: const Icon(PhosphorIconsRegular.caretLeft)),
                    Expanded(
                      child: TextButton(
                        onPressed: _period.type == PeriodType.custom ? _pickRange : _pickDate,
                        child: Text(periodLabel(_period),
                            style: const TextStyle(color: Colors.black, fontWeight: FontWeight.w600)),
                      ),
                    ),
                    IconButton(
                        tooltip: 'Kỳ sau',
                        onPressed: () => setState(() => _period = _period.shift(1)),
                        icon: const Icon(PhosphorIconsRegular.caretRight)),
                  ],
                ),
                Expanded(
                  child: records.isEmpty
                      ? EmptyState('Không có khoản ${_kind == Kind.expense ? 'chi' : 'thu'} nào trong kỳ này')
                      : _content(records),
                ),
              ],
            ),
          );
        },
      );

  Widget _content(List<Record> records) {
    final total = sumOf(records), before = sumOf(_in(_period.shift(-1)));
    final change = before == 0 ? null : ((total - before) / before * 100).round();
    final ranks = byCategory(records);
    final bars = buckets(records, _period);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: [
        Row(children: [
          Stat(_kind == Kind.expense ? 'Tổng chi' : 'Tổng thu', money(total)),
          const SizedBox(width: 12),
          Stat('Trung bình/ngày', money(averagePerDay(total, _period, DateTime.now()))),
          const SizedBox(width: 12),
          Stat('So với kỳ trước', change == null ? '—' : '${change > 0 ? '+' : ''}$change%'),
        ]),
        if (bars.isNotEmpty) ...[
          const _Heading('Theo thời gian'),
          SizedBox(height: 190, child: _bars(bars)),
        ],
        const _Heading('Theo danh mục'),
        SizedBox(height: 230, child: _pie(ranks, total)),
        const SizedBox(height: 8),
        for (final r in ranks) _rankRow(r),
      ],
    );
  }

  Widget _bars(List<({DateTime start, int total})> bars) {
    final monthly = monthlyBuckets(_period);
    String label(DateTime d) => monthly
        ? (_period.type == PeriodType.year ? '${d.month}' : '${d.month}/${d.year % 100}')
        : _period.type == PeriodType.month
            ? '${d.day}'
            : shortDate(d);
    final step = (bars.length / (_period.type == PeriodType.year ? 12 : 7)).ceil();
    final top = bars.map((b) => b.total).reduce((a, b) => a > b ? a : b).toDouble();
    return LayoutBuilder(
      builder: (_, box) => BarChart(
        BarChartData(
          maxY: top * 1.1,
          borderData: FlBorderData(show: false),
          gridData: FlGridData(
            drawVerticalLine: false,
            horizontalInterval: top / 2,
            getDrawingHorizontalLine: (_) => const FlLine(color: Color(0xFFE8E8E8), strokeWidth: 1),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 52,
                interval: top / 2,
                maxIncluded: false,
                getTitlesWidget: (v, _) =>
                    Text(shortMoney(v), style: const TextStyle(fontSize: 11, color: muted)),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 24,
                getTitlesWidget: (v, _) => v.toInt() % step != 0
                    ? const SizedBox()
                    : Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(label(bars[v.toInt()].start), style: const TextStyle(fontSize: 11, color: muted)),
                      ),
              ),
            ),
          ),
          barTouchData: BarTouchData(
            touchExtraThreshold: const EdgeInsets.symmetric(horizontal: 4, vertical: 200),
            touchTooltipData: BarTouchTooltipData(
              fitInsideHorizontally: true,
              fitInsideVertically: true,
              getTooltipColor: (_) => Colors.black87,
              getTooltipItem: (g, _, _, _) {
                final b = bars[g.x];
                final when = monthly ? 'Tháng ${b.start.month}/${b.start.year}' : dayLabel(b.start);
                return BarTooltipItem('$when\n${money(b.total)}', const TextStyle(color: Colors.white, fontSize: 12));
              },
            ),
          ),
          barGroups: [
            for (final (i, b) in bars.indexed)
              BarChartGroupData(x: i, barRods: [
                BarChartRodData(
                  toY: b.total.toDouble(),
                  color: _kind == Kind.expense ? const Color(0xFFF47230) : incomeColor,
                  width: ((box.maxWidth - 52) / bars.length * 0.65).clamp(2, 24).toDouble(),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
                ),
              ]),
          ],
        ),
      ),
    );
  }

  Widget _pie(List<({int categoryId, int total, double share})> ranks, int total) {
    final shown = ranks.length > 6 ? ranks.take(5).toList() : ranks;
    final rest = 1 - shown.fold<double>(0, (s, r) => s + r.share);
    PieChartSectionData slice(double share, Color color, Widget? badge) => PieChartSectionData(
          value: share,
          color: color,
          radius: 42,
          showTitle: false,
          badgeWidget: share < 0.05 ? null : badge,
          badgePositionPercentageOffset: 1.25,
        );
    return Stack(
      alignment: Alignment.center,
      children: [
        PieChart(PieChartData(
          startDegreeOffset: -90,
          sectionsSpace: 2,
          centerSpaceRadius: 54,
          sections: [
            for (final r in shown)
              slice(
                r.share,
                Color(widget.store.categories[r.categoryId]!.color),
                Container(
                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  child: CategoryIcon(widget.store.categories[r.categoryId]!, size: 34),
                ),
              ),
            if (ranks.length > shown.length)
              slice(rest, const Color(0xFFBDBDBD), const Text('Còn lại', style: TextStyle(fontSize: 11))),
          ],
        )),
        SizedBox(
          width: 92,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(money(total), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          ),
        ),
      ],
    );
  }

  Widget _rankRow(({int categoryId, int total, double share}) r) {
    final c = widget.store.categories[r.categoryId]!;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CategoryIcon(c),
      title: Row(children: [
        Expanded(child: Text(c.name, maxLines: 1, overflow: TextOverflow.ellipsis)),
        Text(money(r.total), style: const TextStyle(fontWeight: FontWeight.w600)),
      ]),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Row(children: [
          Expanded(
            child: LinearProgressIndicator(
              value: r.share,
              minHeight: 6,
              borderRadius: BorderRadius.circular(3),
              color: Color(c.color),
              backgroundColor: const Color(0xFFEEEEEE),
            ),
          ),
          SizedBox(
            width: 56,
            child: Text(_percent(r.share), textAlign: TextAlign.end, style: const TextStyle(color: muted)),
          ),
        ]),
      ),
      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => _CategoryRecords(store: widget.store, categoryId: c.id, period: _period))),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 24, bottom: 12),
        child: Text(text, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
      );
}

class _CategoryRecords extends StatelessWidget {
  const _CategoryRecords({required this.store, required this.categoryId, required this.period});
  final AppStore store;
  final int categoryId;
  final Period period;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: store,
        builder: (_, _) {
          final list = store.records.where((r) => r.categoryId == categoryId && period.contains(r.date)).toList();
          return Scaffold(
            appBar: AppBar(title: Text(store.categories[categoryId]?.name ?? '')),
            body: Column(
              children: [
                Container(
                  color: const Color(0xFFF6F6F7),
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(children: [
                    Stat(periodLabel(period), '${list.length} khoản'),
                    const SizedBox(width: 12),
                    Stat('Tổng', money(sumOf(list))),
                  ]),
                ),
                Expanded(
                  child: list.isEmpty
                      ? const EmptyState('Không còn khoản nào')
                      : ListView(children: [for (final r in list) RecordTile(r, store, showDate: true)]),
                ),
              ],
            ),
          );
        },
      );
}
