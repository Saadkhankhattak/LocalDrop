import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'incoming_transfer.dart';

/// Shows the "X wants to send" sheet. Resolves to true if the user taps
/// Accept, false for Decline.
Future<bool> showIncomingTransferSheet(
    BuildContext context,
    IncomingTransfer transfer,
    ) async {
  final accepted = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: Colors.transparent,
    // The user has to choose Accept or Decline.
    isDismissible: false,
    enableDrag: false,
    builder: (_) => _IncomingTransferSheet(transfer: transfer),
  );
  return accepted ?? false;
}

class _IncomingTransferSheet extends StatelessWidget {
  final IncomingTransfer transfer;
  const _IncomingTransferSheet({required this.transfer});

  /// One row per kind of file: "report.pdf", "IMG_2041.jpg + 1 more".
  List<_FileRowData> get _rows {
    final byKind = <IncomingFileKind, List<IncomingFile>>{};
    for (final f in transfer.files) {
      byKind.putIfAbsent(f.kind, () => []).add(f);
    }
    return [
      for (final entry in byKind.entries)
        _FileRowData(
          kind: entry.key,
          label: entry.value.length > 1
              ? '${entry.value.first.name} + ${entry.value.length - 1} more'
              : entry.value.first.name,
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final n = transfer.files.length;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 28, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '${transfer.senderName} wants to send',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '$n ${n == 1 ? 'file' : 'files'} · '
                    '${transfer.totalMb.toStringAsFixed(1)} MB',
                style: TextStyle(fontSize: 17, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 20),
              for (final row in _rows)
                Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: _FileRow(data: row),
                ),
              const SizedBox(height: 4),
              SizedBox(
                height: 58,
                child: FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  child: const Text(
                    'Accept',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                height: 58,
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context, false),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textPrimary,
                    side: BorderSide(color: AppColors.border),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  child: const Text(
                    'Decline',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FileRowData {
  final IncomingFileKind kind;
  final String label;
  const _FileRowData({required this.kind, required this.label});
}

class _FileRow extends StatelessWidget {
  final _FileRowData data;
  const _FileRow({required this.data});

  IconData get _icon => switch (data.kind) {
    IncomingFileKind.document => Icons.article_outlined,
    IncomingFileKind.image => Icons.image_outlined,
    IncomingFileKind.other => Icons.insert_drive_file_outlined,
  };

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.pill,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(_icon, color: AppColors.accent, size: 26),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              data.label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}