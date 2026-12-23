import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../blocks.dart';
import '../calc.dart';
import '../models.dart';
import '../query.dart';
import '../store.dart';
import '../text.dart';
import '../theme.dart';
import '../widgets.dart';

final _operator = RegExp('[+−×÷]');

class EditScreen extends StatefulWidget {
  const EditScreen({super.key, required this.store, this.record});

  final AppStore store;
  final Record? record;

  @override
  State<EditScreen> createState() => _EditScreenState();
}

class _EditScreenState extends State<EditScreen> {
  late final _note = TextEditingController(text: widget.record?.note);
  final _focus = FocusNode();
  late String _expr = widget.record?.amount.toString() ?? '';
  late int? _categoryId = widget.record?.categoryId;
  late Kind _kind = widget.store.categories[_categoryId]?.kind ?? Kind.expense;
  // Chưa chọn ngày thì luôn là hôm nay, kể cả khi màn hình mở qua nửa đêm.
  late DateTime? _picked = widget.record == null ? null : DateTime.parse(widget.record!.date);
  DateTime get _date => _picked ?? clock();
  bool _saving = false;

  // Gợi ý phải xét mọi khoản, mà màn hình dựng lại ở từng khung hình khi bàn phím trượt: chỉ tính lại khi có gì đổi.
  (List<Record>, Kind, String, int?)? _suggestedFor;
  List<Suggestion> _suggestions = const [];

  AppStore get _store => widget.store;

  @override
  void initState() {
    super.initState();
    _note.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _note.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _press(String k) => setState(() {
        if (k == '⌫') {
          if (_expr.isNotEmpty) _expr = _expr.substring(0, _expr.length - 1);
          return;
        }
        final last = _expr.split(_operator).last;
        if (_operator.hasMatch(k)) {
          if (_expr.isEmpty) return;
          _expr = last.isEmpty ? _expr.substring(0, _expr.length - 1) + k : _expr + k;
        } else if (last == '0' || (last.isEmpty && k == '000')) {
          if (last == '0' && k != '0' && k != '000') _expr = _expr.substring(0, _expr.length - 1) + k;
        } else if (last.length + k.length <= 12) {
          _expr += k;
        }
      });

  void _apply(Suggestion s) {
    setState(() {
      _categoryId = s.categoryId;
      if (_expr.isEmpty) _expr = '${s.amount}';
    });
    _note.text = s.note;
    _focus.unfocus();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final old = widget.record;
    final navigator = Navigator.of(context);
    final ok = await guard(
      ScaffoldMessenger.of(context),
      () => _store.saveRecord(Record(
        id: old?.id ?? 0,
        categoryId: _categoryId!,
        amount: evaluate(_expr)!,
        note: _note.text.trim(),
        date: isoDate(_date),
        createdAt: old?.createdAt ?? DateTime.now().millisecondsSinceEpoch,
      )),
    );
    if (!mounted) return;
    if (ok) {
      navigator.maybePop();
    }
    setState(() => _saving = false);
  }

  Future<void> _delete() async {
    final yes = await confirm(context,
        title: tr('Delete this entry?', 'Xóa khoản này?'), body: tr('It will be removed from your records.', 'Khoản này sẽ bị xóa khỏi sổ.'), action: tr('Delete', 'Xóa'));
    if (!yes || !mounted) return;
    final navigator = Navigator.of(context);
    if (await guard(ScaffoldMessenger.of(context), () => _store.deleteRecord(widget.record!.id))) navigator.maybePop();
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
        context: context, initialDate: _date, firstDate: DateTime(2000), lastDate: DateTime(2100, 12, 31));
    if (d != null && mounted) setState(() => _picked = d);
  }

  @override
  Widget build(BuildContext context) {
    final original = _store.categories[widget.record?.categoryId];
    final shown = _store.categoriesOf(_kind);
    if (original != null && original.hidden && original.kind == _kind) shown.insert(0, original);
    // Dựa vào bàn phím thật thay vì focus: nút Back đóng bàn phím mà vẫn giữ focus.
    final typing = MediaQuery.viewInsetsOf(context).bottom > 0;
    final wanted = (_store.records, _kind, _note.text, _categoryId);
    if (wanted != _suggestedFor) {
      _suggestedFor = wanted;
      _suggestions = suggest(_store.records, _store.categories,
          kind: _kind, text: _note.text, categoryId: _categoryId, now: clock());
      // Ghi chú đã trùng gợi ý duy nhất thì không cần gợi ý nữa.
      if (_suggestions.length == 1 && _suggestions.single.note == _note.text) _suggestions = const [];
    }
    final suggestions = _suggestions;

    return Scaffold(
      appBar: GradientBar(
        leadingWidth: 72,
        leading: TextButton(
          onPressed: () => Navigator.maybePop(context),
          child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(tr('Cancel', 'Hủy'), style: const TextStyle(color: onBrand, fontSize: 16))),
        ),
        title: SizedBox(
          width: 220,
          child: Segments(
            onGradient: true,
            items: kindLabels,
            value: _kind,
            onChanged: (k) => setState(() {
              if (k != _kind) _categoryId = null;
              _kind = k;
            }),
          ),
        ),
        actions: [
          if (widget.record != null)
            IconButton(tooltip: tr('Delete', 'Xóa'), onPressed: _delete, icon: const Icon(PhosphorIconsRegular.trash)),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) => Column(children: [
            Expanded(
              child: typing && suggestions.isNotEmpty
                  // Gợi ý tốt nhất nằm sát ô ghi chú.
                  ? ListView(reverse: true, children: [for (final s in suggestions) _suggestionRow(s)])
                  : GridView.builder(
                      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
                      gridDelegate: categoryGrid(context),
                      itemCount: shown.length,
                      itemBuilder: (_, i) => CategoryCell(shown[i],
                          selected: shown[i].id == _categoryId,
                          onTap: () => setState(() => _categoryId = shown[i].id)),
                    ),
            ),
            Container(
              // Màn thấp: phím ngắn lại, thấp nữa thì phần này cuộn; luôn chừa một hàng danh mục.
              constraints: BoxConstraints(maxHeight: math.max(box.maxHeight - 110, box.maxHeight / 2)),
              decoration: BoxDecoration(
                color: context.colors.soft,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                boxShadow: [BoxShadow(color: context.colors.shadow, blurRadius: 14, offset: const Offset(0, -4))],
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
                child: Column(
                children: [
                  _amountRow(),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _note,
                    focusNode: _focus,
                    maxLength: 200,
                    textCapitalization: TextCapitalization.sentences,
                    textInputAction: TextInputAction.done,
                    decoration: InputDecoration(
                      hintText: tr('Note…', 'Ghi chú…'),
                      counterText: '',
                      isDense: true,
                      filled: true,
                      fillColor: context.colors.card,
                      prefixIcon: const Icon(PhosphorIconsRegular.notePencil),
                      suffixIcon: _note.text.isEmpty
                          ? null
                          : IconButton(
                              tooltip: tr('Clear note', 'Xóa ghi chú'), onPressed: _note.clear, icon: const Icon(PhosphorIconsRegular.x)),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                    ),
                  ),
                  if (!typing) ...[
                    if (suggestions.isNotEmpty) _suggestionChips(suggestions),
                    const SizedBox(height: 6),
                    _keypad((box.maxHeight * 0.085).clamp(44, 58)),
                  ],
                ],
              )),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _amountRow() {
    final shown = _expr.replaceAllMapped(RegExp(r'\d+'), (m) => money(int.parse(m[0]!)));
    final result = _operator.hasMatch(_expr) ? evaluate(_expr) : null;
    return Row(
      children: [
        if (result != null) Text('= ${money(result)}', style: TextStyle(color: context.colors.muted, fontSize: 16)),
        const SizedBox(width: 8),
        Expanded(
          child: Align(
            alignment: Alignment.centerRight,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(shown.isEmpty ? '0' : shown,
                  key: const ValueKey('amount'), style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w600)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _suggestionRow(Suggestion s) {
    final c = _store.categories[s.categoryId]!;
    return ListTile(
      dense: true,
      visualDensity: VisualDensity.compact,
      leading: CategoryIcon(c, size: 32),
      title: Text(s.note, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15)),
      subtitle: Text(c.label),
      trailing: Text(money(s.amount), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
      onTap: () => _apply(s),
    );
  }

  Widget _suggestionChips(List<Suggestion> list) => Padding(
        padding: const EdgeInsets.only(top: 6),
        child: SizedBox(
          height: 40,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: list.length,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (_, i) => ActionChip(
              avatar: CategoryIcon(_store.categories[list[i].categoryId]!, size: 24),
              label: Text('${list[i].note} · ${money(list[i].amount)}'),
              onPressed: () => _apply(list[i]),
            ),
          ),
        ),
      );

  Widget _keypad(double keyHeight) {
    final canSave = !_saving && _categoryId != null && evaluate(_expr) != null;
    final today = isoDate(_date) == isoDate(clock());
    Widget key(String k, {Widget? child, VoidCallback? onTap, bool brand = false, String? label}) => Expanded(
          child: Padding(
            key: ValueKey('key$k'),
            padding: const EdgeInsets.all(3),
            child: Semantics(
              button: true,
              label: label,
              child: Block(
                brand: brand,
                onTap: onTap,
                child: Center(child: child ?? Text(k, style: const TextStyle(fontSize: 22))),
              ),
            ),
          ),
        );
    Widget num(String k) => key(k, onTap: () => _press(k));
    Widget pair(String a, String b) => Expanded(child: Row(children: [num(a), num(b)]));
    Widget row(List<Widget> keys) => SizedBox(height: keyHeight, child: Row(children: keys));
    return Column(
      children: [
        row([
          num('7'), num('8'), num('9'), //
          key('date',
              onTap: _pickDate,
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                const Icon(PhosphorIconsRegular.calendarBlank, size: 18),
                const SizedBox(width: 4),
                Flexible(
                  child: FittedBox(
                      child: Text(today
                          ? tr('Today', 'Hôm nay')
                          : _date.year == clock().year
                              ? shortDate(_date)
                              : fullDate(_date))),
                ),
              ])),
        ]),
        row([num('4'), num('5'), num('6'), pair('+', '−')]),
        row([num('1'), num('2'), num('3'), pair('×', '÷')]),
        row([
          num('000'), num('0'), //
          key('⌫', onTap: () => _press('⌫'), label: tr('Backspace', 'Xóa một số'), child: const Icon(PhosphorIconsRegular.backspace)),
          key('✓',
              label: tr('Save', 'Lưu'),
              onTap: canSave ? _save : null,
              brand: canSave,
              child: Icon(PhosphorIconsBold.check, color: canSave ? onBrand : Theme.of(context).disabledColor)),
        ]),
      ],
    );
  }
}
