import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:lms/core/theme/app_design.dart';
import 'package:lms/features/comp_off/data/models/comp_off_entry.dart';

Future<String?> showRejectCompOffDialog(
  BuildContext context, {
  required CompOffEntry entry,
}) {
  return showDialog<String>(
    context: context,
    builder: (_) => RejectCompOffDialog(entry: entry),
  );
}

class RejectCompOffDialog extends StatefulWidget {
  const RejectCompOffDialog({super.key, required this.entry});

  final CompOffEntry entry;

  @override
  State<RejectCompOffDialog> createState() => _RejectCompOffDialogState();
}

class _RejectCompOffDialogState extends State<RejectCompOffDialog> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isIOS = defaultTargetPlatform == TargetPlatform.iOS;
    final name = widget.entry.user?.name ?? 'Employee';
    final scheme = Theme.of(context).colorScheme;

    return AlertDialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(isIOS ? 14 : 20),
      ),
      title: const Text('Reject Comp-Off'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Reject claim for $name on ${widget.entry.workDate}?',
            style: TextStyle(color: scheme.onSurfaceVariant, height: 1.35),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _controller,
            maxLines: 4,
            autofocus: true,
            decoration: InputDecoration(
              labelText: 'Rejection reason *',
              hintText: 'Visible to the employee',
              errorText: _error,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
            ),
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
          onPressed: () {
            final reason = _controller.text.trim();
            if (reason.isEmpty) {
              setState(() => _error = 'Rejection reason is mandatory');
              return;
            }
            Navigator.pop(context, reason);
          },
          child: const Text('Reject'),
        ),
      ],
    );
  }
}
