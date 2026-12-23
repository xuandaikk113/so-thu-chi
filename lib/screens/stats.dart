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
import 'analysis.dart';
import 'records.dart';
import 'report.dart';

enum _View { overview, analysis, report }

Map<PeriodType, String> get _typeLabels => {
  PeriodType.day: tr('Day', 'Ngày'),
  PeriodType.week: tr('Week', 'Tuần'),
  PeriodType.month: tr('Month', 'Tháng'),
  PeriodType.year: tr('Year', 'Năm'),
  PeriodType.custom: tr('Custom', 'Tùy chọn'),
};

class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key, required this.store});
  final AppStore store;

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  Kind _kind = Kind.expense;
  _View _view = _View.overview;
  int? _year; // của Báo cáo; null là tất cả
  Period _period = periodOf(PeriodType.month, clock());

  bool _ofKind(Record r) => widget.store.categories[r.categoryId]!.kind == _kind;
  List<Record> _in(Period p) => within(widget.store.records, p).where(_ofKind).toList();

  void _go(VoidCallback change, [int way = 0]) {
    setState(change);
    Cascade.replay(context, way);
  }

  void _show(Period p) => _go(() => _period = p, p.start.compareTo(_period.start));

  Future<void> _pickRange() async {
    final r = await showDateRangePicker(
      context: context,
      initialDateRange: DateTimeRange(start: _period.start, end: _period.end),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100, 12, 31),
    );
    if (r != null && mounted) _show(Period(PeriodType.custom, r.start, r.end));
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
        context: context, initialDate: _period.start, firstDate: DateTime(2000), lastDate: DateTime(2100, 12, 31));
    if (d != null && mounted) _show(periodOf(_period.type, d));
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: widget.store,
        builder: (context, _) {
          final segments = Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: Segments(
                items: {
                  _View.overview: tr('Overview', 'Tổng quan'),
                  _View.analysis: tr('Analysis', 'Phân tích'),
                  _View.report: tr('Report', 'Báo cáo'),
                },
                value: _view,
                onChanged: (v) => _go(() => _view = v, v.index.compareTo(_view.index))),
          );
          if (_view == _View.report) return _report(segments);
          final records = _in(_period);
          final empty = tr('No ${kindLabels[_kind]!.toLowerCase()} in this period',
              'Không có khoản ${kindLabels[_kind]!.toLowerCase()} nào trong kỳ này');
          final content = _view == _View.analysis
              ? AnalysisView(store: widget.store, kind: _kind, period: _period, empty: empty)
              : records.isEmpty
                  ? EmptyState(empty)
                  : _content(records);
          final controls = Column(mainAxisSize: MainAxisSize.min, children: [
            segments,
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Segments(
                items: _typeLabels,
                value: _period.type,
                onChanged: (t) {
                  if (t == PeriodType.custom) {
                    _pickRange();
                  } else {
                    _go(() => _period = periodOf(t, clock()));
                  }
                },
              ),
            ),
            Row(
              children: [
                IconButton(
                    tooltip: tr('Previous period', 'Kỳ trước'),
                    onPressed: () => _show(_period.shift(-1)),
                    icon: const Icon(PhosphorIconsRegular.caretLeft)),
                Expanded(
                  child: TextButton(
                    onPressed: _period.type == PeriodType.custom ? _pickRange : _pickDate,
                    child: Text(periodLabel(_period),
                        style: TextStyle(color: context.scheme.onSurface, fontWeight: FontWeight.w600)),
                  ),
                ),
                IconButton(
                    tooltip: tr('Next period', 'Kỳ sau'),
                    onPressed: () => _show(_period.shift(1)),
                    icon: const Icon(PhosphorIconsRegular.caretRight)),
              ],
            ),
          ]);
          return Scaffold(
            appBar: GradientBar(
              title: SizedBox(
                width: 220,
                child: Segments(
                    items: kindLabels,
                    value: _kind,
                    onGradient: true,
                    onChanged: (k) => _go(() => _kind = k)),
              ),
            ),
            // Màn thấp (chia đôi màn hình): phần chọn kỳ cuộn đi để còn chỗ cho biểu đồ.
            body: LayoutBuilder(
              builder: (_, box) => box.maxHeight < 360
                  ? NestedScrollView(
                      headerSliverBuilder: (_, _) => [SliverToBoxAdapter(child: controls)], body: content)
                  : Column(children: [controls, Expanded(child: content)]),
            ),
          );
        },
      );

  /// Báo cáo có cả thu lẫn chi và mọi tháng, nên đầu trang chọn năm thay cho Chi/Thu và kỳ.
  Widget _report(Widget segments) {
    final months = monthlyTotals(widget.store.records, (r) => widget.store.categories[r.categoryId]!.kind);
    return Scaffold(
      appBar: GradientBar(
        title: SizedBox(
          width: 220,
          child: YearButton(
              years: {for (final m in months) m.month.year}.toList(),
              value: _year,
              onChanged: (y) => _go(() => _year = y)),
        ),
      ),
      body: Column(children: [
        segments,
        Expanded(
          child: ReportView(
            months: months,
            year: _year,
            onYear: (y) => _go(() => _year = y),
            onMonth: (m) => _go(() {
              _view = _View.overview;
              _period = periodOf(PeriodType.month, m.month);
              if (m.expense == 0) _kind = Kind.income; // tháng chỉ có thu thì mở luôn phần Thu
              if (m.income == 0) _kind = Kind.expense;
            }, -1),
          ),
        ),
      ]),
    );
  }

  Widget _content(List<Record> records) {
    final now = clock();
    final total = sumOf(records);
    final change = changePercent(widget.store.records.where(_ofKind).toList(), _period, now);
    final ranks = byCategory(records);
    final bars = buckets(records, _period);
    return ListView(
      padding: const EdgeInsets.only(top: 4, bottom: 24),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: StatTiles({
            _kind == Kind.expense ? tr('Total expense', 'Tổng chi') : tr('Total income', 'Tổng thu'): money(total),
            tr('Average/day', 'Trung bình/ngày'): money(averagePerDay(total, _period, now)),
            ongoing(_period, now) ? tr('Vs last period', 'So với cùng kỳ') : tr('Vs last period', 'So với kỳ trước'):
                change == null ? '—' : '${change > 0 ? '+' : ''}${change.round()}%',
          }),
        ),
        if (bars.isNotEmpty) ChartCard(
              order: 1,
              title: tr('Over time', 'Theo thời gian'),
              child: SizedBox(height: 190, child: Grow(builder: (_, t) => _bars(bars, t)))),
        ChartCard(
          order: 2,
          title: tr('By category', 'Theo danh mục'),
          child: Column(children: [
            SizedBox(height: 240, child: Grow(builder: (_, t) => _pie(ranks, total, t))),
            const SizedBox(height: 8),
            for (final r in ranks) _rankRow(r),
          ]),
        ),
      ],
    );
  }

  Widget _bars(List<({DateTime start, int total})> bars, double t) {
    final monthly = monthlyBuckets(_period);
    String label(DateTime d) => monthly
        ? (_period.type == PeriodType.year ? '${d.month}' : '${d.month}/${d.year % 100}')
        : _period.type == PeriodType.month
            ? '${d.day}'
            : shortDate(d);
    final step = (bars.length / (_period.type == PeriodType.year ? 12 : 7)).ceil();
    final top = bars.map((b) => b.total).reduce((a, b) => a > b ? a : b).toDouble();
    final label11 = TextStyle(fontSize: 11, color: context.colors.muted);
    return LayoutBuilder(
      builder: (_, box) => BarChart(
        duration: Duration.zero, // [Grow] đã lo phần chuyển động
        BarChartData(
          maxY: top * 1.1,
          borderData: FlBorderData(show: false),
          gridData: FlGridData(
            drawVerticalLine: false,
            horizontalInterval: top / 2,
            getDrawingHorizontalLine: (_) => FlLine(color: context.colors.line, strokeWidth: 1),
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
                    Text(shortMoney(v), style: label11),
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
                        child: Text(label(bars[v.toInt()].start), style: label11),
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
                final when = monthly ? monthLabel(b.start) : dayLabel(b.start);
                return BarTooltipItem('$when\n${money(b.total)}', const TextStyle(color: Colors.white, fontSize: 12));
              },
            ),
          ),
          barGroups: [
            for (final (i, b) in bars.indexed)
              BarChartGroupData(x: i, barRods: [
                BarChartRodData(
                  toY: b.total * t,
                  gradient: barGradient(_kind == Kind.expense ? context.colors.expense : context.colors.income),
                  width: ((box.maxWidth - 52) / bars.length * 0.65).clamp(2, 24).toDouble(),
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
                ),
              ]),
          ],
        ),
      ),
    );
  }

  Widget _pie(List<({int categoryId, int total, double share})> ranks, int total, double t) {
    final shown = ranks.length > 6 ? ranks.take(5).toList() : ranks;
    final rest = 1 - shown.fold<double>(0, (s, r) => s + r.share);
    PieChartSectionData slice(double share, Color color, Widget? badge) => PieChartSectionData(
          value: share * t,
          color: color,
          radius: 42,
          showTitle: false,
          badgeWidget: share < 0.05 || t < 0.6 ? null : badge,
          badgePositionPercentageOffset: 1.25,
        );
    return Stack(
      alignment: Alignment.center,
      children: [
        PieChart(duration: Duration.zero, PieChartData(
          startDegreeOffset: -90,
          sectionsSpace: 2,
          centerSpaceRadius: 54,
          sections: [
            for (final r in shown)
              slice(
                r.share,
                Color(widget.store.categories[r.categoryId]!.color),
                Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(color: context.colors.card, borderRadius: BorderRadius.circular(12)),
                  child: CategoryIcon(widget.store.categories[r.categoryId]!, size: 34),
                ),
              ),
            if (ranks.length > shown.length)
              slice(rest, context.colors.line, Text(tr('Rest', 'Còn lại'), style: const TextStyle(fontSize: 11))),
            // Phần chưa quét tới.
            if (t < 1) PieChartSectionData(value: 1 - t, color: Colors.transparent, radius: 42, showTitle: false),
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
        Expanded(child: Text(c.label, maxLines: 1, overflow: TextOverflow.ellipsis)),
        TrailingMoney(money(r.total), style: const TextStyle(fontWeight: FontWeight.w600)),
      ]),
      subtitle: Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Row(children: [
          Expanded(
            child: Grow(
              builder: (context, t) => LinearProgressIndicator(
                value: r.share * t,
                minHeight: 6,
                borderRadius: BorderRadius.circular(3),
                color: Color(c.color),
                backgroundColor: context.colors.line,
              ),
            ),
          ),
          SizedBox(
            width: 56,
            child: Text(percent(r.share), textAlign: TextAlign.end, style: TextStyle(color: context.colors.muted)),
          ),
        ]),
      ),
      onTap: () => openRecords(context, widget.store, _kind, _period, c.id),
    );
  }
}
