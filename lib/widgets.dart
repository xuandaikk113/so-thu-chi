import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import 'blocks.dart';
import 'icons.dart';
import 'models.dart';
import 'screens/edit.dart';
import 'store.dart';
import 'text.dart';
import 'theme.dart';

/// Icon danh mục: khối chuyển màu theo màu của danh mục, nổi lên nhờ cạnh dày bên dưới.
class CategoryIcon extends StatelessWidget {
  const CategoryIcon(this.category, {super.key, this.size = 44, this.selected = false});

  final Category category;
  final double size;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final gradient = categoryGradient(Color(category.color));
    final depth = size * 0.09;
    return AnimatedScale(
      scale: selected ? 1.08 : 1,
      duration: const Duration(milliseconds: 600),
      curve: selected ? Curves.elasticOut : Curves.easeOut,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: size,
        height: size - depth,
        margin: EdgeInsets.only(bottom: depth),
        decoration: BoxDecoration(
          gradient: gradient,
          border: Border.all(color: const Color(0x40FFFFFF), width: size * 0.03), // mép sáng như nút khối
          borderRadius: BorderRadius.circular(size * 0.3),
          boxShadow: [
            // Viền của ô đang chọn: một vòng cam rồi một vòng nền, không làm đổi kích thước.
            BoxShadow(
                color: selected ? context.scheme.primary : Colors.transparent,
                offset: Offset(0, depth / 2),
                spreadRadius: selected ? 5 + depth / 2 : 0),
            BoxShadow(
                color: selected ? context.scheme.surface : Colors.transparent,
                offset: Offset(0, depth / 2),
                spreadRadius: selected ? 2 + depth / 2 : 0),
            BoxShadow(color: Color.lerp(gradient.colors.last, Colors.black, 0.3)!, offset: Offset(0, depth)),
          ],
        ),
        child: Icon(iconFor(category.icon), size: size * 0.55, color: Colors.white),
      ),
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
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: Column(
            children: [
              const SizedBox(height: 8), // chỗ cho viền của ô đang chọn
              CategoryIcon(category, size: 50, selected: selected),
              const SizedBox(height: 7),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(category.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, height: 1.15, fontWeight: selected ? FontWeight.w700 : null)),
              ),
            ],
          ),
        ),
      );
}

/// Ô cao theo cỡ chữ của máy; màn rộng thì thêm cột.
SliverGridDelegate categoryGrid(BuildContext context) => SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: math.max(4, MediaQuery.sizeOf(context).width ~/ 110),
    mainAxisExtent: 76 + MediaQuery.textScalerOf(context).scale(12) * 1.3);

/// Số tiền ở cuối dòng: dài quá thì thu nhỏ, không lấn hết chỗ của tên.
class TrailingMoney extends StatelessWidget {
  const TrailingMoney(this.text, {super.key, required this.style});
  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.36),
        child: FittedBox(fit: BoxFit.scaleDown, child: Text(text, style: style)),
      );
}

/// Một khoản thu chi: chạm để sửa, vuốt trái để xóa.
class RecordTile extends StatelessWidget {
  RecordTile(this.record, this.store, {this.showDate = false}) : super(key: ValueKey('record${record.id}'));

  final Record record;
  final AppStore store;
  final bool showDate;

  Future<bool> _delete(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    if (!await confirmDeleteRecord(context)) return false;
    try {
      await store.deleteRecord(record.id);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text(tr('Deleted', 'Đã xóa')),
          persist: false,
          action: SnackBarAction(
            label: tr('Undo', 'Hoàn tác'),
            onPressed: () => guard(messenger, () => store.saveRecord(record)),
          ),
        ));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(tr('Could not delete: $e', 'Không xóa được: $e'))));
    }
    return false; // kho dữ liệu đã tự bỏ dòng này
  }

  @override
  Widget build(BuildContext context) {
    final c = store.categories[record.categoryId]!;
    final income = c.kind == Kind.income;
    final hasNote = record.note.isNotEmpty;
    final sub = [if (hasNote) c.label, if (showDate) fullDate(DateTime.parse(record.date))].join(' · ');
    return Dismissible(
      key: ValueKey(record.id),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => _delete(context),
      background: Container(
        color: context.scheme.error,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        child: Icon(PhosphorIconsRegular.trash, color: context.scheme.onError),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: ListTile(
          leading: CategoryIcon(c),
          title: Text(hasNote ? record.note : c.label, maxLines: 2, overflow: TextOverflow.ellipsis),
          subtitle: sub.isEmpty ? null : Text(sub, style: TextStyle(color: context.colors.muted)),
          trailing: TrailingMoney('${income ? '+' : '-'}${money(record.amount)}',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: income ? context.colors.income : context.scheme.onSurface)),
          onTap: () => openEdit(context, store, record),
        ),
      ),
    );
  }
}

Future<void> openEdit(BuildContext context, AppStore store, [Record? record]) => Navigator.of(context)
    .push(MaterialPageRoute<void>(fullscreenDialog: record == null, builder: (_) => EditScreen(store: store, record: record)));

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
              Icon(PhosphorIconsLight.receipt, size: 64, color: context.colors.muted),
              const SizedBox(height: 12),
              Text(text, textAlign: TextAlign.center, style: TextStyle(color: context.colors.muted, fontSize: 16)),
            ],
          ),
        ),
      );
}

/// Nút chọn nhiều mục: rãnh lõm, viên nổi trượt sang mục đang chọn.
class Segments<T> extends StatelessWidget {
  const Segments(
      {super.key, required this.items, required this.value, required this.onChanged, this.onGradient = false});

  final Map<T, String> items;
  final T value;
  final ValueChanged<T> onChanged;

  /// Nằm trên đầu trang gradient: viên màu kem, vì viên gradient sẽ chìm vào nền.
  final bool onGradient;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final index = items.keys.toList().indexOf(value), n = items.length;
    final radius = BorderRadius.circular(16);
    return Container(
      height: 44,
      decoration: BoxDecoration(color: onGradient ? const Color(0x26000000) : c.line, borderRadius: radius),
      child: Stack(
        children: [
          AnimatedAlign(
            duration: const Duration(milliseconds: 380),
            curve: const Cubic(0.3, 1.25, 0.5, 1), // vượt nhẹ rồi về chỗ
            alignment: Alignment(n < 2 ? 0 : -1 + 2 * index / (n - 1), 0),
            child: FractionallySizedBox(
              widthFactor: 1 / n,
              child: Container(
                margin: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: onGradient ? const Color(0xFFFFF8EF) : null,
                  gradient: onGradient ? null : brandGradient,
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: const [BoxShadow(color: Color(0x33000000), offset: Offset(0, 2))],
                ),
              ),
            ),
          ),
          Material(
            type: MaterialType.transparency,
            child: Row(
              children: [
                for (final e in items.entries)
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: e.key == value,
                      child: InkWell(
                        borderRadius: radius,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          onChanged(e.key);
                        },
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(e.value,
                                  style: TextStyle(
                                      fontWeight: e.key == value ? FontWeight.w700 : null,
                                      color: e.key == value || onGradient ? onBrand : context.scheme.onSurface)),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Map<Kind, String> get kindLabels => {Kind.expense: tr('Expense', 'Chi'), Kind.income: tr('Income', 'Thu')};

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
            FittedBox(fit: BoxFit.scaleDown, child: Text(label, maxLines: 1, style: const TextStyle(fontSize: 13))),
            // Số mới đẩy số cũ lên. Không mờ dần: mỗi số mờ là một lớp vẽ riêng, bấm nhanh thì bị khựng.
            ClipRect(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeInCubic,
                layoutBuilder: (now, old) => Stack(alignment: Alignment.centerLeft, children: [...old, ?now]),
                transitionBuilder: (child, a) => SlideTransition(
                    position: a.drive(Tween(begin: Offset(0, child.key == ValueKey(value) ? 1 : -1), end: Offset.zero)),
                    child: child),
                child: FittedBox(
                  key: ValueKey(value),
                  fit: BoxFit.scaleDown,
                  child: Text(value, maxLines: 1, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
                ),
              ),
            ),
          ],
        ),
      );
}

/// Hàng ô số liệu, mỗi số một khối riêng.
class StatTiles extends StatelessWidget {
  const StatTiles(this.items, {super.key});
  final Map<String, String> items;

  @override
  // Cao bằng nhau kể cả khi có số dài phải thu nhỏ.
  Widget build(BuildContext context) => IntrinsicHeight(
          child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          for (final e in items.entries)
            Expanded(
              child: Container(
                margin: const EdgeInsets.only(bottom: 4),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: context.colors.card,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [BoxShadow(color: context.colors.brandEdge, offset: const Offset(0, 4))],
                ),
                child: DefaultTextStyle.merge(
                  style: TextStyle(color: context.scheme.onSurface),
                  child: Row(children: [Stat(e.key, e.value)]),
                ),
              ),
            ),
        ],
      ));
}

Future<bool> confirm(BuildContext context, {required String title, required String body, required String action}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(tr('Cancel', 'Hủy'))),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: context.scheme.error),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;

Future<bool> confirmDeleteRecord(BuildContext context) => confirm(context,
    title: tr('Delete this entry?', 'Xóa khoản này?'), body: tr('It will be removed from your records.', 'Khoản này sẽ bị xóa khỏi sổ.'), action: tr('Delete', 'Xóa'));

/// Chạy một thao tác ghi; báo lỗi thay vì im lặng. Trả về true khi xong.
Future<bool> guard(ScaffoldMessengerState messenger, Future<void> Function() work) async {
  try {
    await work();
    return true;
  } catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(tr('Could not save: $e', 'Không lưu được: $e'))));
    return false;
  }
}

/// Dựng lại khi [store] đổi. Đang bị che (tab ẩn, dưới trang khác) thì đợi tới lúc hiện ra mới dựng.
class StoreBuilder extends StatefulWidget {
  const StoreBuilder({super.key, required this.store, required this.builder});
  final AppStore store;
  final WidgetBuilder builder;

  @override
  State<StoreBuilder> createState() => _StoreBuilderState();
}

class _StoreBuilderState extends State<StoreBuilder> {
  late final ValueListenable<bool> _visible;
  bool _stale = false;

  @override
  void initState() {
    super.initState();
    _visible = TickerMode.getNotifier(context)..addListener(_refresh);
    widget.store.addListener(_changed);
  }

  @override
  void didUpdateWidget(StoreBuilder old) {
    super.didUpdateWidget(old);
    if (old.store == widget.store) return;
    old.store.removeListener(_changed);
    widget.store.addListener(_changed);
  }

  @override
  void dispose() {
    _visible.removeListener(_refresh);
    widget.store.removeListener(_changed);
    super.dispose();
  }

  void _changed() {
    _stale = true;
    _refresh();
  }

  void _refresh() {
    if (_stale && _visible.value) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    _stale = false;
    return widget.builder(context);
  }
}

/// Cột biểu đồ sáng dần lên đỉnh.
LinearGradient barGradient(Color color) => LinearGradient(
    begin: Alignment.bottomCenter, end: Alignment.topCenter, colors: [color, Color.lerp(color, Colors.white, 0.2)!]);

class ChartCard extends StatelessWidget {
  const ChartCard({super.key, required this.title, required this.child, this.order = 0});
  final int order;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) => SoftCard(
        order: order,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
            const SizedBox(height: 12),
            child,
          ],
        ),
      );
}
