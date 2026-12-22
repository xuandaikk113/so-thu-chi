import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import 'icons.dart';
import 'models.dart';
import 'screens/edit.dart';
import 'store.dart';
import 'text.dart';

const brand = Color(0xFFFFD84A);
const incomeColor = Color(0xFF00796B);
const muted = Color(0xFF616161);

class CategoryIcon extends StatelessWidget {
  const CategoryIcon(this.category, {super.key, this.size = 44, this.selected = false});

  final Category category;
  final double size;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final color = Color(category.color);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, color: selected ? color : color.withValues(alpha: 0.14)),
      child: Icon(iconFor(category.icon), size: size * 0.55, color: selected ? Colors.white : color),
    );
  }
}

/// Một ô danh mục trong lưới chọn.
class CategoryCell extends StatelessWidget {
  const CategoryCell(this.category, {super.key, required this.selected, required this.onTap});

  final Category category;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        selected: selected,
        button: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CategoryIcon(category, size: 50, selected: selected),
              const SizedBox(height: 4),
              Text(category.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, height: 1.15, fontWeight: selected ? FontWeight.w700 : null)),
            ],
          ),
        ),
      );
}

const categoryGrid = SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 4, mainAxisExtent: 94);

/// Một khoản thu chi: chạm để sửa, vuốt trái để xóa.
class RecordTile extends StatelessWidget {
  RecordTile(this.record, this.store, {this.showDate = false}) : super(key: ValueKey('record${record.id}'));

  final Record record;
  final AppStore store;
  final bool showDate;

  Future<bool> _delete(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await store.deleteRecord(record.id);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: const Text('Đã xóa'),
          persist: false,
          action: SnackBarAction(
            label: 'Hoàn tác',
            onPressed: () => guard(messenger, () => store.saveRecord(record)),
          ),
        ));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Không xóa được: $e')));
    }
    return false; // kho dữ liệu đã tự bỏ dòng này
  }

  @override
  Widget build(BuildContext context) {
    final c = store.categories[record.categoryId]!;
    final income = c.kind == Kind.income;
    final hasNote = record.note.isNotEmpty;
    final sub = [if (hasNote) c.name, if (showDate) fullDate(DateTime.parse(record.date))].join(' · ');
    return Dismissible(
      key: ValueKey(record.id),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => _delete(context),
      background: Container(
        color: Colors.red.shade700,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        child: const Icon(PhosphorIconsRegular.trash, color: Colors.white),
      ),
      child: ListTile(
        leading: CategoryIcon(c),
        title: Text(hasNote ? record.note : c.name, maxLines: 2, overflow: TextOverflow.ellipsis),
        subtitle: sub.isEmpty ? null : Text(sub, style: const TextStyle(color: muted)),
        trailing: Text('${income ? '+' : '-'}${money(record.amount)}',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: income ? incomeColor : Colors.black87)),
        onTap: () => openEdit(context, store, record),
      ),
    );
  }
}

Future<void> openEdit(BuildContext context, AppStore store, [Record? record]) => Navigator.of(context)
    .push(MaterialPageRoute<void>(fullscreenDialog: true, builder: (_) => EditScreen(store: store, record: record)));

class EmptyState extends StatelessWidget {
  const EmptyState(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(PhosphorIconsLight.receipt, size: 64, color: Colors.grey),
              const SizedBox(height: 12),
              Text(text, textAlign: TextAlign.center, style: const TextStyle(color: muted, fontSize: 16)),
            ],
          ),
        ),
      );
}

/// Nút chọn nhiều mục kiểu app gốc: ô đang chọn nền đen chữ vàng.
class Segments<T> extends StatelessWidget {
  const Segments({super.key, required this.items, required this.value, required this.onChanged});

  final Map<T, String> items;
  final T value;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => Container(
        height: 40,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(border: Border.all(), borderRadius: BorderRadius.circular(8)),
        child: Row(
          children: [
            for (final e in items.entries)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: e.key == value,
                  child: Material(
                    color: e.key == value ? Colors.black : Colors.transparent,
                    child: InkWell(
                      onTap: () => onChanged(e.key),
                      child: Center(
                        child: Text(e.value,
                            style: TextStyle(
                                fontWeight: e.key == value ? FontWeight.w700 : null,
                                color: e.key == value ? brand : Colors.black)),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
}

const kindLabels = {Kind.expense: 'Chi', Kind.income: 'Thu'};

/// Cặp nhãn và số, dùng ở các dòng tổng.
class Stat extends StatelessWidget {
  const Stat(this.label, this.value, {super.key});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(color: Colors.black87, fontSize: 13)),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      );
}

Future<bool> confirm(BuildContext context, {required String title, required String body, required String action}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Hủy')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red.shade700),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;

/// Chạy một thao tác ghi; báo lỗi thay vì im lặng. Trả về true khi xong.
Future<bool> guard(ScaffoldMessengerState messenger, Future<void> Function() work) async {
  try {
    await work();
    return true;
  } catch (e) {
    messenger.showSnackBar(SnackBar(content: Text('Không lưu được: $e')));
    return false;
  }
}
