import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../backup.dart';
import '../blocks.dart';
import '../store.dart';
import '../text.dart';
import '../theme.dart';
import '../widgets.dart';
import 'categories.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.store});
  final AppStore store;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _busy = false;

  AppStore get _store => widget.store;

  void _say(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));

  Future<void> _run(Future<void> Function() work) async {
    setState(() => _busy = true);
    try {
      await work();
    } on FormatException catch (e) {
      if (mounted) _say(e.message);
    } on PlatformException catch (e) {
      if (mounted) _say('Lỗi: ${e.message}');
    } catch (e) {
      if (mounted) _say('Lỗi: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _backup() async {
    if (_store.records.isEmpty) return _say('Chưa có khoản nào để sao lưu');
    await backupNow(_store);
    if (mounted) _say('Đã sao lưu vào Download/SoThuChi');
  }

  Future<void> _restore() async {
    final text = await pickBackup();
    if (text == null) return;
    final data = decodeBackup(text);
    if (!mounted) return;
    final yes = await confirm(context,
        title: 'Khôi phục dữ liệu?',
        body: '${_store.records.length} khoản hiện có sẽ bị thay bằng ${data.records.length} khoản trong file. '
            'Danh mục cũng được thay theo file.',
        action: 'Khôi phục');
    if (!yes) return;
    await _store.replaceAll(data.categories, data.records);
    if (mounted) _say('Đã khôi phục ${data.records.length} khoản');
  }

  Future<void> _pickDays() async {
    final now = backupDays(_store);
    var days = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Sao lưu tự động'),
        children: [
          for (final d in const [1, 2, 3, 5, 7, 14, 30])
            ListTile(
              dense: true,
              title: Text('Mỗi $d ngày', style: const TextStyle(fontSize: 16)),
              trailing: d == now ? const Icon(PhosphorIconsBold.check, semanticLabel: 'Đang chọn') : null,
              onTap: () => Navigator.pop(context, d),
            ),
          ListTile(
            dense: true,
            title: const Text('Tự nhập…', style: TextStyle(fontSize: 16)),
            onTap: () => Navigator.pop(context, 0),
          ),
        ],
      ),
    );
    if (days == 0 && mounted) {
      days = await showDialog<int>(context: context, builder: (_) => _DaysDialog(now));
    }
    if (days != null) await _store.setSetting('backup_days', '$days');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: GradientBar(title: const Text('Cài đặt')),
        body: ListenableBuilder(
          listenable: _store,
          builder: (context, _) {
            final last = lastBackup(_store), error = _store.setting('backup_error') ?? '';
            final on = backupEnabled(_store);
            return ListView(
              padding: const EdgeInsets.only(top: 16, bottom: 24),
              children: [
                SoftCard(
                  order: 0,
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 12, children: [
                    const Text('Giao diện', style: TextStyle(fontSize: 16)),
                    Segments(
                      items: const {ThemeMode.light: 'Sáng', ThemeMode.dark: 'Tối', ThemeMode.system: 'Hệ thống'},
                      value: themeModeOf(_store),
                      onChanged: (m) => _run(() => _store.setSetting('theme_mode', m.name)),
                    ),
                  ]),
                ),
                SoftCard(
                  order: 1,
                  child: ListTile(
                    leading: const Icon(PhosphorIconsRegular.squaresFour),
                    title: const Text('Danh mục'),
                    subtitle: const Text('Thêm, sửa, đổi icon, sắp xếp'),
                    trailing: const Icon(PhosphorIconsRegular.caretRight),
                    onTap: () => Navigator.of(context)
                        .push(MaterialPageRoute<void>(builder: (_) => CategoriesScreen(store: _store))),
                  ),
                ),
                SoftCard(
                  order: 2,
                  child: Column(children: [
                    SwitchListTile(
                      secondary: const Icon(PhosphorIconsRegular.clockCounterClockwise),
                      title: const Text('Tự động sao lưu'),
                      subtitle: const Text('Một file trong Download/SoThuChi, bản sau thay bản trước'),
                      value: on,
                      onChanged: (v) => _run(() => _store.setSetting('backup_enabled', v ? '1' : '0')),
                    ),
                    ListTile(
                      enabled: on,
                      leading: const Icon(PhosphorIconsRegular.calendarCheck),
                      title: const Text('Chu kỳ'),
                      subtitle: Text('Mỗi ${backupDays(_store)} ngày'),
                      onTap: () => _run(_pickDays),
                    ),
                    ListTile(
                      enabled: !_busy,
                      leading: const Icon(PhosphorIconsRegular.floppyDisk),
                      title: const Text('Sao lưu ngay'),
                      subtitle: Text(last == null
                          ? 'Chưa sao lưu lần nào'
                          : 'Gần nhất: ${last.hour.toString().padLeft(2, '0')}:${last.minute.toString().padLeft(2, '0')} '
                              '${fullDate(last)}'),
                      onTap: () => _run(_backup),
                    ),
                    if (error.isNotEmpty)
                      ListTile(
                        leading: Icon(PhosphorIconsRegular.warning, color: context.scheme.error),
                        title: Text('Lần tự động sao lưu gần nhất bị lỗi: $error',
                            style: TextStyle(color: context.scheme.error)),
                      ),
                    ListTile(
                      enabled: !_busy,
                      leading: const Icon(PhosphorIconsRegular.folderOpen),
                      title: const Text('Khôi phục từ file'),
                      onTap: () => _run(() => exclusive(_restore)),
                    ),
                  ]),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    'File sao lưu nằm trên chính điện thoại này. Thỉnh thoảng hãy chép sang nơi khác để phòng mất máy.',
                    style: TextStyle(color: context.colors.muted),
                  ),
                ),
              ],
            );
          },
        ),
      );
}

class _DaysDialog extends StatefulWidget {
  const _DaysDialog(this.initial);
  final int initial;

  @override
  State<_DaysDialog> createState() => _DaysDialogState();
}

class _DaysDialogState extends State<_DaysDialog> {
  late final _text = TextEditingController(text: '${widget.initial}');
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _save() {
    final d = int.tryParse(_text.text) ?? 0;
    if (d < 1 || d > 365) {
      setState(() => _error = 'Nhập từ 1 đến 365');
    } else {
      Navigator.pop(context, d);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Sao lưu mỗi mấy ngày?'),
        content: TextField(
          controller: _text,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(suffixText: 'ngày', errorText: _error),
          onSubmitted: (_) => _save(),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Hủy')),
          TextButton(onPressed: _save, child: const Text('Lưu')),
        ],
      );
}
