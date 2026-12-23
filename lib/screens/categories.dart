import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../blocks.dart';
import '../icons.dart';
import '../models.dart';
import '../store.dart';
import '../theme.dart';
import '../widgets.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key, required this.store});
  final AppStore store;

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  Kind _kind = Kind.expense;
  List<Category>? _dragged; // thứ tự vừa kéo, hiện ngay trong lúc chờ ghi

  void _open([Category? c]) => Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => CategoryEditScreen(store: widget.store, kind: _kind, category: c)));

  Future<void> _move(List<Category> list, int from, int to) async {
    final next = [...list];
    next.insert(to > from ? to - 1 : to, next.removeAt(from));
    setState(() => _dragged = next);
    await guard(ScaffoldMessenger.of(context), () => widget.store.reorder([for (final c in next) c.id]));
    if (mounted) setState(() => _dragged = null);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: widget.store,
        builder: (context, _) {
          final list = _dragged ?? widget.store.categoriesOf(_kind, includeHidden: true);
          return Scaffold(
            appBar: GradientBar(
              title: const Text('Danh mục'),
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(62),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
                  child: Segments(
                      items: kindLabels, value: _kind, onGradient: true, onChanged: (k) => setState(() => _kind = k)),
                ),
              ),
            ),
            floatingActionButton: Semantics(
              button: true,
              child: Block(
                brand: true,
                radius: 18,
                onTap: _open,
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 18, vertical: 15),
                  child: Row(mainAxisSize: MainAxisSize.min, spacing: 8, children: [
                    Icon(PhosphorIconsBold.plus, size: 20),
                    Text('Thêm danh mục', style: TextStyle(fontWeight: FontWeight.w700)),
                  ]),
                ),
              ),
            ),
            body: ReorderableListView.builder(
              padding: const EdgeInsets.only(top: 8, bottom: 96),
              buildDefaultDragHandles: false,
              itemCount: list.length,
              // ignore: deprecated_member_use
              onReorder: (from, to) => _move(list, from, to),
              itemBuilder: (_, i) {
                final c = list[i];
                return ListTile(
                  key: ValueKey(c.id),
                  leading: Opacity(opacity: c.hidden ? 0.4 : 1, child: CategoryIcon(c)),
                  title: Text(c.name, style: TextStyle(color: c.hidden ? context.colors.muted : null)),
                  subtitle: c.hidden ? const Text('Đang ẩn') : null,
                  trailing: ReorderableDragStartListener(
                    index: i,
                    child: const Padding(
                      padding: EdgeInsets.all(12),
                      child: Icon(PhosphorIconsRegular.dotsSixVertical, semanticLabel: 'Kéo để sắp xếp'),
                    ),
                  ),
                  onTap: () => _open(c),
                );
              },
            ),
          );
        },
      );
}

class CategoryEditScreen extends StatefulWidget {
  const CategoryEditScreen({super.key, required this.store, required this.kind, this.category});
  final AppStore store;
  final Kind kind;
  final Category? category;

  @override
  State<CategoryEditScreen> createState() => _CategoryEditScreenState();
}

class _CategoryEditScreenState extends State<CategoryEditScreen> {
  late final _name = TextEditingController(text: widget.category?.name);
  late String _icon = widget.category?.icon ?? 'star';
  late int _color = widget.category?.color ?? palette.first;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Category get _draft => (widget.category ?? Category(kind: widget.kind, name: '', icon: _icon, color: _color))
      .copyWith(name: _name.text.trim(), icon: _icon, color: _color);

  Future<void> _write(Future<void> Function() work) async {
    final navigator = Navigator.of(context);
    if (await guard(ScaffoldMessenger.of(context), work)) navigator.maybePop();
  }

  void _save({bool? hidden}) {
    final c = _draft.copyWith(hidden: hidden);
    final taken = widget.store
        .categoriesOf(widget.kind, includeHidden: true)
        .any((o) => o.id != c.id && o.name.toLowerCase() == c.name.toLowerCase());
    setState(() => _error = c.name.isEmpty
        ? 'Nhập tên danh mục'
        : taken
            ? 'Đã có danh mục tên này'
            : null);
    if (_error == null) _write(() => widget.store.saveCategory(c));
  }

  Future<void> _delete() async {
    final yes = await confirm(context,
        title: 'Xóa danh mục?', body: 'Danh mục "${widget.category!.name}" chưa có khoản nào.', action: 'Xóa');
    if (yes && mounted) await _write(() => widget.store.deleteCategory(widget.category!.id));
  }

  @override
  Widget build(BuildContext context) {
    final old = widget.category;
    return Scaffold(
      appBar: GradientBar(
        title: Text(old == null ? 'Thêm danh mục ${kindLabels[widget.kind]!.toLowerCase()}' : 'Sửa danh mục'),
        actions: [
          TextButton(
              onPressed: _save,
              child: const Text('Lưu',
                  style: TextStyle(color: onBrand, fontSize: 16, fontWeight: FontWeight.w700))),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.paddingOf(context).bottom),
        children: [
          Row(
            children: [
              CategoryIcon(_draft, size: 60),
              const SizedBox(width: 16),
              Expanded(
                child: TextField(
                  controller: _name,
                  maxLength: 30,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(labelText: 'Tên danh mục', errorText: _error, counterText: ''),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            children: [
              // Màu của danh mục cũ có thể không còn trong bảng: vẫn hiện để không mất lựa chọn.
              for (final (i, p) in [if (old != null && !palette.contains(old.color)) old.color, ...paletteByHue].indexed)
                Semantics(
                  button: true,
                  selected: p == _color,
                  label: 'Màu ${i + 1}',
                  child: InkResponse(
                    onTap: () => setState(() => _color = p),
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(shape: BoxShape.circle, gradient: categoryGradient(Color(p))),
                        child: p == _color ? const Icon(PhosphorIconsBold.check, color: Colors.white, size: 18) : null,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          if (old != null) ...[
            const SizedBox(height: 12),
            Row(
              spacing: 12,
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => _save(hidden: !old.hidden),
                    child: Text(old.hidden ? 'Hiện lại' : 'Ẩn'),
                  ),
                ),
                if (!widget.store.inUse(old.id))
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(foregroundColor: context.scheme.error),
                      onPressed: _delete,
                      child: const Text('Xóa'),
                    ),
                  ),
              ],
            ),
            if (widget.store.inUse(old.id))
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text('Danh mục đang có khoản thu chi nên chỉ ẩn được, không xóa được.'),
              ),
          ],
          for (final g in iconGroups.entries) ...[
            Padding(
              padding: const EdgeInsets.only(top: 16, bottom: 4),
              child: Text(g.key, style: const TextStyle(fontWeight: FontWeight.w700)),
            ),
            Wrap(
              children: [
                for (final i in g.value.entries)
                  IconButton(
                    tooltip: i.key,
                    isSelected: i.key == _icon,
                    iconSize: 28,
                    style: IconButton.styleFrom(
                        foregroundColor: i.key == _icon ? Colors.white : context.scheme.onSurface,
                        backgroundColor: i.key == _icon ? categoryGradient(Color(_color)).colors[1] : null),
                    onPressed: () => setState(() => _icon = i.key),
                    icon: Icon(i.value),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
