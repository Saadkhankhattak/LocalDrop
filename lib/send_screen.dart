import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_state.dart';
import 'history_screen.dart';
import 'nearby_devices_screen.dart';
import 'sending_screen.dart';
import 'transfer_complete_screen.dart';

enum SendItemKind { file, photo, video, text }

class SendItem {
  final String name;
  final double sizeMb;
  final SendItemKind kind;
  final String? path;
  final String? textContent;

  const SendItem({
    required this.name,
    required this.sizeMb,
    required this.kind,
    this.path,
    this.textContent,
  });

  static SendItemKind kindFromExtension(String? ext) {
    final lower = (ext ?? '').toLowerCase();
    const imageExts = {'jpg', 'jpeg', 'png', 'gif', 'webp', 'heic', 'bmp'};
    const videoExts = {'mp4', 'mov', 'avi', 'mkv', 'webm', 'm4v'};
    if (imageExts.contains(lower)) return SendItemKind.photo;
    if (videoExts.contains(lower)) return SendItemKind.video;
    return SendItemKind.file;
  }
}

class _CompletedTransfer {
  final String deviceName;
  final int fileCount;
  final double totalMb;
  final int seconds;

  const _CompletedTransfer({
    required this.deviceName,
    required this.fileCount,
    required this.totalMb,
    required this.seconds,
  });
}

class SendScreen extends StatefulWidget {
  const SendScreen({super.key});

  @override
  State<SendScreen> createState() => _SendScreenState();
}

class _SendScreenState extends State<SendScreen> {
  final List<SendItem> _items = [];

  bool _showDevices = false;
  NearbyDevice? _sendingTo;
  _CompletedTransfer? _completed;

  double get _totalMb => _items.fold(0.0, (sum, i) => sum + i.sizeMb);

  void _addItems(List<SendItem> newItems) {
    if (newItems.isEmpty) return;
    setState(() {
      for (final item in newItems) {
        final alreadyAdded = item.path != null &&
            _items.any((existing) => existing.path == item.path);
        if (!alreadyAdded) {
          _items.add(item);
        }
      }
    });
  }

  Future<SendItem> _sendItemFromPlatformFile(PlatformFile file) async {
    final bytes = file.lengthSync() ?? (await file.length()) ?? 0;

    return SendItem(
      name: file.name,
      sizeMb: bytes / (1024 * 1024),
      kind: SendItem.kindFromExtension(file.extension),
      path: file.path,
    );
  }

  Future<void> _pickFiles() async {
    final files = await FilePicker.pickFiles(type: FileType.any);
    if (files.isEmpty) return;

    final picked = <SendItem>[];
    for (final file in files) {
      picked.add(await _sendItemFromPlatformFile(file));
    }

    _addItems(picked);
  }

  Future<void> _pickMedia() async {
    final files = await FilePicker.pickFiles(type: FileType.media);
    if (files.isEmpty) return;

    final picked = <SendItem>[];
    for (final file in files) {
      picked.add(await _sendItemFromPlatformFile(file));
    }

    _addItems(picked);
  }

  Future<void> _pickFolder() async {
    final dirPath = await FilePicker.getDirectoryPath();
    if (dirPath == null) return;

    final dir = Directory(dirPath);
    if (!await dir.exists()) return;

    final picked = <SendItem>[];
    await for (final entity in dir.list(recursive: true, followLinks: false)) {
      if (entity is File) {
        final stat = await entity.stat();
        final fileName = entity.uri.pathSegments.isNotEmpty
            ? entity.uri.pathSegments.last
            : entity.path.split(Platform.pathSeparator).last;

        if (fileName.startsWith('.')) continue;

        final ext = fileName.contains('.') ? fileName.split('.').last : '';
        picked.add(
          SendItem(
            name: fileName,
            sizeMb: stat.size / (1024 * 1024),
            kind: SendItem.kindFromExtension(ext),
            path: entity.path,
          ),
        );
      }
    }

    if (picked.isEmpty && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Selected folder contains no files.')),
      );
      return;
    }

    _addItems(picked);
  }

  Future<void> _pickText() async {
    final controller = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: AppColors.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: BorderSide(color: AppColors.border),
          ),
          title: Text(
            'Send Text',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          content: TextField(
            controller: controller,
            maxLines: 5,
            autofocus: true,
            style: TextStyle(color: AppColors.textPrimary),
            decoration: InputDecoration(
              hintText: 'Paste or type text / links to send...',
              hintStyle: TextStyle(color: AppColors.textSecondary),
              filled: true,
              fillColor: AppColors.bg,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: AppColors.border),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'Cancel',
                style: TextStyle(color: AppColors.textSecondary),
              ),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor:
                appState.palette.isDark ? AppColors.bg : Colors.white,
              ),
              onPressed: () => Navigator.pop(context, controller.text.trim()),
              child: const Text('Add'),
            ),
          ],
        );
      },
    );

    if (text == null || text.isEmpty) return;

    final bytes = utf8.encode(text).length;
    final preview = text.replaceAll('\n', ' ');
    final label =
    preview.length > 28 ? '${preview.substring(0, 28)}...' : preview;

    _addItems([
      SendItem(
        name: label,
        sizeMb: bytes / (1024 * 1024),
        kind: SendItemKind.text,
        textContent: text,
      ),
    ]);
  }

  void _remove(SendItem item) => setState(() => _items.remove(item));

  void _clearAll() => setState(() => _items.clear());

  void _setShowDevices(bool value) => setState(() => _showDevices = value);

  void _startSending(NearbyDevice device) {
    setState(() => _sendingTo = device);
  }

  void _cancelSending() => setState(() {
    _sendingTo = null;
    _showDevices = false;
  });

  void _completeSending(int seconds) {
    final targetName = _sendingTo!.name;
    final count = _items.length;
    final subject = count == 1 ? _items.first.name : '$count items';

    appState.addHistoryEntry(
      HistoryEntry(
        title: '$subject to $targetName',
        totalMb: _totalMb,
        timestamp: DateTime.now(),
        direction: TransferDirection.sent,
        status: TransferStatus.sent,
      ),
    );

    setState(() {
      _completed = _CompletedTransfer(
        deviceName: targetName,
        fileCount: count,
        totalMb: _totalMb,
        seconds: seconds,
      );
      _sendingTo = null;
    });
  }

  void _resetAfterTransfer() => setState(() {
    _completed = null;
    _sendingTo = null;
    _showDevices = false;
    _items.clear();
  });

  String _formatSize(double sizeMb) {
    if (sizeMb < 0.01) {
      final kb = sizeMb * 1024;
      return '${kb < 0.1 ? '< 0.1' : kb.toStringAsFixed(1)} KB';
    }
    return '${sizeMb.toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) => PopScope(
        canPop: !_showDevices,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && _sendingTo == null && _completed == null) {
            _setShowDevices(false);
          }
        },
        child: _completed != null
            ? TransferCompleteScreen(
          deviceName: _completed!.deviceName,
          fileCount: _completed!.fileCount,
          totalMb: _completed!.totalMb,
          seconds: _completed!.seconds,
          onDone: _resetAfterTransfer,
          onSendMore: _resetAfterTransfer,
        )
            : _sendingTo != null
            ? SendingScreen(
          device: _sendingTo!,
          items: List.of(_items),
          onCancel: _cancelSending,
          onComplete: _completeSending,
        )
            : _showDevices
            ? NearbyDevicesScreen(
          itemCount: _items.length,
          totalMb: _totalMb,
          onBack: () => _setShowDevices(false),
          onDeviceSelected: _startSending,
        )
            : _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    final count = _items.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Send',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Choose what to send',
                style: TextStyle(
                  fontSize: 18,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _SourceTile(
                      label: 'Files',
                      icon: Icons.insert_drive_file_outlined,
                      onTap: _pickFiles,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _SourceTile(
                      label: 'Photos',
                      icon: Icons.photo_size_select_actual_outlined,
                      onTap: _pickMedia,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _SourceTile(
                      label: 'Folder',
                      icon: Icons.folder_outlined,
                      onTap: _pickFolder,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _SourceTile(
                      label: 'Text',
                      icon: Icons.title_rounded,
                      onTap: _pickText,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Selected · $count ${count == 1 ? 'item' : 'items'} · '
                        '${_formatSize(_totalMb)}',
                    style: TextStyle(
                      fontSize: 18,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  if (_items.isNotEmpty)
                    GestureDetector(
                      onTap: _clearAll,
                      child: Text(
                        'Clear all',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.accent,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
        Expanded(
          child: _items.isEmpty
              ? Center(
            child: Text(
              'Nothing selected yet',
              style: TextStyle(
                fontSize: 17,
                color: AppColors.textSecondary,
              ),
            ),
          )
              : ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            itemCount: _items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 16),
            itemBuilder: (context, index) {
              final item = _items[index];
              return _SelectedItemCard(
                key: ObjectKey(item),
                item: item,
                formattedSize: _formatSize(item.sizeMb),
                onRemove: () => _remove(item),
              );
            },
          ),
        ),
        if (_items.isNotEmpty)
          _ChooseDeviceBar(
            count: count,
            onPressed: () => _setShowDevices(true),
          ),
      ],
    );
  }
}

class _ChooseDeviceBar extends StatelessWidget {
  final int count;
  final VoidCallback onPressed;

  const _ChooseDeviceBar({required this.count, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final textColor = appState.palette.isDark ? AppColors.bg : Colors.white;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
      child: Material(
        color: AppColors.accent,
        borderRadius: BorderRadius.circular(24),
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: onPressed,
          child: Container(
            height: 68,
            alignment: Alignment.center,
            child: Text(
              'Choose device · $count ${count == 1 ? 'item' : 'items'}',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: textColor,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SourceTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _SourceTile({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.card,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: onTap,
        child: Container(
          height: 112,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 30, color: AppColors.accent),
              const SizedBox(height: 12),
              Text(
                label,
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SelectedItemCard extends StatelessWidget {
  final SendItem item;
  final String formattedSize;
  final VoidCallback onRemove;

  const _SelectedItemCard({
    super.key,
    required this.item,
    required this.formattedSize,
    required this.onRemove,
  });

  IconData get _icon {
    switch (item.kind) {
      case SendItemKind.photo:
        return Icons.photo_size_select_actual_outlined;
      case SendItemKind.video:
        return Icons.videocam_outlined;
      case SendItemKind.text:
        return Icons.title_rounded;
      case SendItemKind.file:
        return Icons.insert_drive_file_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 12, 16),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.ringInner,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(_icon, color: AppColors.accent, size: 26),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  formattedSize,
                  style: TextStyle(
                    fontSize: 17,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onRemove,
            icon: Icon(Icons.close_rounded, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}