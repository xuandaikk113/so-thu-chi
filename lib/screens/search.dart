import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../blocks.dart';
import '../models.dart';
import '../query.dart';
import '../stats.dart';
import '../store.dart';
import '../text.dart';
import '../theme.dart';
import '../widgets.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, required this.store});
  final AppStore store;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _text = TextEditingController();
  Kind? _kind;
  Set<int> _categoryIds = {};
  DateTimeRange? _range;
  bool? _ascending; // xếp theo tiền; null là theo ngày

  AppStore get _store => widget.store;

  @override
  void initState() {
    super.initState();
    _text.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _pickCategories() async {
    FocusScope.of(context).unfocus();
    final r = await showModalBottomSheet<Set<int>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => _CategoryPicker(store: _store, kind: _kind, initial: _categoryIds),
    );
    if (r != null && mounted) setState(() => _categoryIds = r);
  }

  Future<void> _pickRange() async {
    FocusScope.of(context).unfocus();
    final r = await showDateRangePicker(
        context: context, initialDateRange: _range, firstDate: DateTime(2000), lastDate: DateTime(2100, 12, 31));
    if (r != null && mounted) setState(() => _range = r);
  }

  @override
  Widget build(BuildContext context) => StoreBuilder(
        store: _store,
        builder: (context) {
          // Danh mục có thể đã bị xóa hoặc thay bởi khôi phục dữ liệu.
          final ids = _categoryIds.where(_store.categories.containsKey).toSet();
          final range = _range;
          final ascending = _ascending;
          final matches = search(
              _store.records,
              _store.categories,
              SearchFilter(
                text: _text.text,
                kind: _kind,
                categoryIds: ids,
                from: range == null ? null : isoDate(range.start),
                to: range == null ? null : isoDate(range.end),
              ));
          final found = ascending == null ? matches : byAmount(matches, ascending: ascending);
          int total(Kind k) => sumOf(found.where((r) => _store.categories[r.categoryId]!.kind == k));
          return Scaffold(
            appBar: GradientBar(
              toolbarHeight: 64,
              title: TextField(
                    controller: _text,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: tr('Note or category…', 'Nội dung hoặc danh mục…'),
                      isDense: true,
                      filled: true,
                      fillColor: context.colors.card,
                      prefixIcon: const Icon(PhosphorIconsRegular.magnifyingGlass),
                      suffixIcon: _text.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: tr('Clear search', 'Xóa từ khóa'), onPressed: _text.clear, icon: const Icon(PhosphorIconsRegular.x)),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                    ),
                  ),
            ),
            // Bộ lọc cuộn đi cùng kết quả, để màn thấp hoặc đang mở bàn phím không bị tràn.
            body: Rise(order: 0, child: CustomScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                SliverToBoxAdapter(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Segments<Kind?>(
                    items: {null: tr('All', 'Tất cả'), ...kindLabels},
                    value: _kind,
                    onChanged: (k) => setState(() {
                      _kind = k;
                      _categoryIds =
                          ids.where((id) => k == null || _store.categories[id]!.kind == k).toSet();
                    }),
                  ),
                ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    spacing: 8,
                    children: [
                      ActionChip(
                        avatar: const Icon(PhosphorIconsRegular.squaresFour),
                        label: Text(tr('Categories', 'Danh mục')),
                        onPressed: _pickCategories,
                      ),
                      // Đứng trước các danh mục đã chọn để luôn nằm trong màn hình.
                      InputChip(
                        avatar: Icon(switch (ascending) {
                          null => PhosphorIconsRegular.arrowsDownUp,
                          false => PhosphorIconsRegular.sortDescending,
                          true => PhosphorIconsRegular.sortAscending,
                        }),
                        label: Text(switch (ascending) {
                          null => tr('Amount', 'Số tiền'),
                          false => tr('High → low', 'Cao → thấp'),
                          true => tr('Low → high', 'Thấp → cao'),
                        }),
                        tooltip: tr('Sort by amount', 'Xếp theo số tiền'),
                        onPressed: () => setState(() => _ascending = ascending == false),
                        deleteButtonTooltipMessage: tr('Sort by date', 'Xếp theo ngày'),
                        onDeleted: ascending == null ? null : () => setState(() => _ascending = null),
                      ),
                      for (final id in ids)
                        InputChip(
                          avatar: CategoryIcon(_store.categories[id]!, size: 24),
                          label: Text(_store.categories[id]!.label),
                          onPressed: _pickCategories,
                          deleteButtonTooltipMessage: tr('Remove filter', 'Bỏ lọc'),
                          onDeleted: () => setState(() => _categoryIds = {...ids}..remove(id)),
                        ),
                      InputChip(
                        avatar: range == null ? null : const Icon(PhosphorIconsRegular.calendarBlank),
                        // Chưa chọn thì chỉ có icon; chọn rồi phải hiện khoảng ngày đang lọc.
                        label: range == null
                            ? const Icon(PhosphorIconsRegular.calendarBlank, size: 18)
                            : Text('${fullDate(range.start)} – ${fullDate(range.end)}'),
                        tooltip: tr('Date', 'Thời gian'),
                        onPressed: _pickRange,
                        deleteButtonTooltipMessage: tr('Remove filter', 'Bỏ lọc'),
                        onDeleted: range == null ? null : () => setState(() => _range = null),
                      ),
                    ],
                  ),
                ),
                if (found.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                    child: StatTiles({
                      tr('Found', 'Tìm thấy'): entries(found.length),
                      tr('Total expense', 'Tổng chi'): money(total(Kind.expense)),
                      tr('Total income', 'Tổng thu'): money(total(Kind.income)),
                    }),
                  ),
                ])),
                if (found.isEmpty)
                  SliverFillRemaining(hasScrollBody: false, child: EmptyState(tr('No entries found', 'Không tìm thấy khoản nào')))
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                    sliver: DecoratedSliver(
                      decoration: cardDecoration(context),
                      sliver: SliverList.builder(
                        itemCount: found.length,
                        itemBuilder: (_, i) => RecordTile(found[i], _store, showDate: true),
                      ),
                    ),
                  ),
              ],
            )),
          );
        },
      );
}

class _CategoryPicker extends StatefulWidget {
  const _CategoryPicker({required this.store, required this.kind, required this.initial});
  final AppStore store;
  final Kind? kind;
  final Set<int> initial;

  @override
  State<_CategoryPicker> createState() => _CategoryPickerState();
}

class _CategoryPickerState extends State<_CategoryPicker> {
  late final _selected = {...widget.initial};

  @override
  Widget build(BuildContext context) => FractionallySizedBox(
        heightFactor: 0.8,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  TextButton(onPressed: () => setState(_selected.clear), child: Text(tr('Clear', 'Bỏ chọn'))),
                  FilledButton(onPressed: () => Navigator.pop(context, _selected), child: Text(tr('Done', 'Xong'))),
                ],
              ),
            ),
            Expanded(
              child: CustomScrollView(
                slivers: [
                  for (final k in widget.kind == null ? Kind.values : [widget.kind!]) ...[
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                      sliver: SliverToBoxAdapter(
                          child: Text(kindLabels[k]!, style: const TextStyle(fontWeight: FontWeight.w700))),
                    ),
                    SliverGrid(
                      gridDelegate: categoryGrid(context),
                      delegate: SliverChildListDelegate([
                        for (final c in widget.store.categoriesOf(k, includeHidden: true))
                          CategoryCell(c,
                              selected: _selected.contains(c.id),
                              onTap: () => setState(
                                  () => _selected.contains(c.id) ? _selected.remove(c.id) : _selected.add(c.id))),
                      ]),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      );
}
