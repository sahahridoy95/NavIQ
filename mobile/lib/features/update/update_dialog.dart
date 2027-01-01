import 'package:flutter/material.dart';

import '../../core/strings.dart';
import '../alarm/alarm_bridge.dart';
import 'update_service.dart';

class UpdateDialog extends StatefulWidget {
  const UpdateDialog({super.key, required this.strings, required this.update});

  final Strings strings;
  final Update update;

  @override
  State<UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<UpdateDialog> {
  bool _busy = false;
  double? _progress;
  String? _file;
  String _note = '';

  Strings get s => widget.strings;

  Future<void> _run() async {
    setState(() {
      _busy = true;
      _note = '';
    });
    try {
      _file ??= (await downloadUpdate(widget.update, (p) {
        if (mounted) setState(() => _progress = p);
      }))
          .path;
      final result = await installApk(_file!, widget.update.sha256);
      if (!mounted) return;
      if (result == 'permission') _note = s.allowInstall;
      if (result == 'corrupt') {
        _file = null;
        _note = s.downloadFailed;
      }
    } catch (_) {
      _file = null;
      _note = s.downloadFailed;
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final percent = _progress == null ? null : (_progress! * 100).floor();
    return AlertDialog(
      icon: const Icon(Icons.system_update, size: 40),
      title: Text('${s.updateReady} ${widget.update.version}'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        if (_busy) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(value: _progress, minHeight: 12),
          ),
          const SizedBox(height: 8),
          Text(percent == null ? s.downloading : '$percent%'),
        ],
        if (_note.isNotEmpty) Text(_note, textAlign: TextAlign.center),
      ]),
      actions: [
        TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context),
            child: Text(s.later)),
        FilledButton(
            onPressed: _busy ? null : _run,
            child: Text(_file == null ? s.updateNow : s.install)),
      ],
    );
  }
}
