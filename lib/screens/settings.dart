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
      if (mounted) _say(tr('Error: ${translate('${e.message}')}', 'Lỗi: ${e.message}'));
    } catch (e) {
      if (mounted) _say(tr('Error: $e', 'Lỗi: $e'));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _backup() async {
    if (_store.records.isEmpty) return _say(tr('There are no entries to back up yet', 'Chưa có khoản nào để sao lưu'));
    await backupNow(_store);
    if (mounted) _say(tr('Backed up to Download/SoThuChi', 'Đã sao lưu vào Download/SoThuChi'));
  }

  Future<void> _restore() async {
    final text = await pickBackup();
    if (text == null) return;
    final data = decodeBackup(text);
    if (!mounted) return;
    final yes = await confirm(context,
        title: tr('Restore data?', 'Khôi phục dữ liệu?'),
        body: tr(
            'Your current data (${entries(_store.records.length)}) will be replaced by the file '
                '(${entries(data.records.length)}). Categories will be replaced too.',
            '${_store.records.length} khoản hiện có sẽ bị thay bằng ${data.records.length} khoản trong file. '
                'Danh mục cũng được thay theo file.'),
        action: tr('Restore', 'Khôi phục'));
    if (!yes) return;
    await _store.replaceAll(data.categories, data.records);
    if (mounted) _say(tr('Restored ${entries(data.records.length)}', 'Đã khôi phục ${data.records.length} khoản'));
  }

  Future<void> _pickDays() async {
    final now = backupDays(_store);
    var days = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text(tr('Automatic backup', 'Sao lưu tự động')),
        children: [
          for (final d in const [1, 2, 3, 5, 7, 14, 30])
            ListTile(
              dense: true,
              title: Text(everyDays(d), style: const TextStyle(fontSize: 16)),
              trailing: d == now ? Icon(PhosphorIconsBold.check, semanticLabel: tr('Selected', 'Đang chọn')) : null,
              onTap: () => Navigator.pop(context, d),
            ),
          ListTile(
            dense: true,
            title: Text(tr('Custom…', 'Tự nhập…'), style: const TextStyle(fontSize: 16)),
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
        appBar: GradientBar(title: Text(tr('Settings', 'Cài đặt'))),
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
                    Text(tr('Appearance', 'Giao diện'), style: const TextStyle(fontSize: 16)),
                    Segments(
                      items: {
                        ThemeMode.light: tr('Light', 'Sáng'),
                        ThemeMode.dark: tr('Dark', 'Tối'),
                        ThemeMode.system: tr('System', 'Hệ thống'),
                      },
                      value: themeModeOf(_store),
                      onChanged: (m) => _run(() => _store.setSetting('theme_mode', m.name)),
                    ),
                    Text(tr('Language', 'Ngôn ngữ'), style: const TextStyle(fontSize: 16)),
                    Segments(
                      items: const {'en': 'English', 'vi': 'Tiếng Việt'},
                      value: english ? 'en' : 'vi',
                      onChanged: (l) => _run(() => _store.setSetting('language', l)),
                    ),
                  ]),
                ),
                SoftCard(
                  order: 1,
                  child: ListTile(
                    leading: const Icon(PhosphorIconsRegular.squaresFour),
                    title: Text(tr('Categories', 'Danh mục')),
                    subtitle: Text(tr('Add, edit, change icons, reorder', 'Thêm, sửa, đổi icon, sắp xếp')),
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
                      title: Text(tr('Automatic backup', 'Tự động sao lưu')),
                      subtitle: Text(tr('One file in Download/SoThuChi, each backup replaces the last', 'Một file trong Download/SoThuChi, bản sau thay bản trước')),
                      value: on,
                      onChanged: (v) => _run(() => _store.setSetting('backup_enabled', v ? '1' : '0')),
                    ),
                    ListTile(
                      enabled: on,
                      leading: const Icon(PhosphorIconsRegular.calendarCheck),
                      title: Text(tr('Frequency', 'Chu kỳ')),
                      subtitle: Text(everyDays(backupDays(_store))),
                      onTap: () => _run(_pickDays),
                    ),
                    ListTile(
                      enabled: !_busy,
                      leading: const Icon(PhosphorIconsRegular.floppyDisk),
                      title: Text(tr('Back up now', 'Sao lưu ngay')),
                      subtitle: Text(last == null
                          ? tr('Never backed up', 'Chưa sao lưu lần nào')
                          : '${tr('Last', 'Gần nhất')}: ${last.hour.toString().padLeft(2, '0')}:${last.minute.toString().padLeft(2, '0')} '
                              '${fullDate(last)}'),
                      onTap: () => _run(_backup),
                    ),
                    if (error.isNotEmpty)
                      ListTile(
                        leading: Icon(PhosphorIconsRegular.warning, color: context.scheme.error),
                        title: Text(tr('The last automatic backup failed: ${translate(error)}', 'Lần tự động sao lưu gần nhất bị lỗi: $error'),
                            style: TextStyle(color: context.scheme.error)),
                      ),
                    ListTile(
                      enabled: !_busy,
                      leading: const Icon(PhosphorIconsRegular.folderOpen),
                      title: Text(tr('Restore from file', 'Khôi phục từ file')),
                      onTap: () => _run(() => exclusive(_restore)),
                    ),
                  ]),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    tr('The backup file is stored on this phone. Copy it somewhere else from time to time in case you lose the phone.', 'File sao lưu nằm trên chính điện thoại này. Thỉnh thoảng hãy chép sang nơi khác để phòng mất máy.'),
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
      setState(() => _error = tr('Enter 1 to 365', 'Nhập từ 1 đến 365'));
    } else {
      Navigator.pop(context, d);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(tr('Back up every how many days?', 'Sao lưu mỗi mấy ngày?')),
        content: TextField(
          controller: _text,
          autofocus: true,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
          decoration: InputDecoration(suffixText: tr('days', 'ngày'), errorText: _error),
          onSubmitted: (_) => _save(),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Cancel', 'Hủy'))),
          TextButton(onPressed: _save, child: Text(tr('Save', 'Lưu'))),
        ],
      );
}
