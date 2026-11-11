import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_state.dart';
import 'nearby_devices_screen.dart';
import 'sending_screen.dart';
import 'transfer_complete_screen.dart';

enum SendItemKind { file, photo, video }

class SendItem {
  final String name;
  final double sizeMb;
  final SendItemKind kind;
  const SendItem(this.name, this.sizeMb, this.kind);
}

/// Summary kept for the Transfer complete page after the items are cleared.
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
  // Mock data. Replace with real picker results.
  final List<SendItem> _items = [
    const SendItem('report.pdf', 2.1, SendItemKind.file),
    const SendItem('IMG_2041.jpg', 4.6, SendItemKind.photo),
    const SendItem('IMG_2042.jpg', 7.5, SendItemKind.photo),
    const SendItem('VID_0128.mp4', 48.3, SendItemKind.video),
    const SendItem('IMG_2043.jpg', 3.9, SendItemKind.photo),
    const SendItem('notes.docx', 0.4, SendItemKind.file),
    const SendItem('VID_0131.mp4', 112.6, SendItemKind.video),
    const SendItem('IMG_2050.png', 5.2, SendItemKind.photo),
    const SendItem('budget.xlsx', 1.3, SendItemKind.file),
    const SendItem('IMG_2055.jpg', 6.8, SendItemKind.photo),
    const SendItem('VID_0140.mp4', 76.4, SendItemKind.video),
    const SendItem('IMG_2061.jpg', 4.1, SendItemKind.photo),
  ];

  // When true, the Nearby devices page replaces the item picker. It lives in
  // this tab, so the bottom bar stays visible.
  bool _showDevices = false;

  // When set, the Sending page replaces everything else.
  NearbyDevice? _sendingTo;

  // When set, the Transfer complete page replaces everything else.
  _CompletedTransfer? _completed;

  double get _totalMb => _items.fold(0.0, (sum, i) => sum + i.sizeMb);

  void _remove(SendItem item) => setState(() => _items.remove(item));

  void _setShowDevices(bool value) => setState(() => _showDevices = value);

  void _startSending(NearbyDevice device) {
    // TODO: start the real transfer to device.ip.
    setState(() => _sendingTo = device);
  }

  // Cancelled: go back to the item list, keeping the selection.
  void _cancelSending() => setState(() {
    _sendingTo = null;
    _showDevices = false;
  });

  // All files sent: show the Transfer complete page.
  void _completeSending(int seconds) => setState(() {
    _completed = _CompletedTransfer(
      deviceName: _sendingTo!.name,
      fileCount: _items.length,
      totalMb: _totalMb,
      seconds: seconds,
    );
    _sendingTo = null;
  });

  // Leave the Transfer complete page: clear what was sent and start fresh.
  void _resetAfterTransfer() => setState(() {
    _completed = null;
    _sendingTo = null;
    _showDevices = false;
    _items.clear();
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) => PopScope(
        // System back goes from Nearby devices back to the item list.
        canPop: !_showDevices,
        onPopInvokedWithResult: (didPop, _) {
          // While sending / on the complete page, those screens handle back.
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
        // Fixed header: stays in place while the list below scrolls.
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
                      icon: Icons.table_rows_outlined,
                      onTap: () {
                        // TODO: open file picker.
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _SourceTile(
                      label: 'Photos',
                      icon: Icons.photo_size_select_actual_outlined,
                      onTap: () {
                        // TODO: open photo picker.
                      },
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
                      icon: Icons.crop_16_9_outlined,
                      onTap: () {
                        // TODO: open folder picker.
                      },
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _SourceTile(
                      label: 'Text',
                      icon: Icons.title_rounded,
                      onTap: () {
                        // TODO: open text input.
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              Text(
                'Selected · $count ${count == 1 ? 'item' : 'items'} · '
                    '${_totalMb.toStringAsFixed(1)} MB',
                style: TextStyle(
                  fontSize: 18,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),

        // Scrollable list of selected items.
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
                onRemove: () => _remove(item),
              );
            },
          ),
        ),

        // Continue to the device list once something is selected.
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
    // Dark text on the light accents, white on Daylight's deeper green.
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
  final VoidCallback onRemove;

  const _SelectedItemCard({
    super.key,
    required this.item,
    required this.onRemove,
  });

  IconData get _icon {
    switch (item.kind) {
      case SendItemKind.photo:
        return Icons.photo_size_select_actual_outlined;
      case SendItemKind.video:
        return Icons.videocam_outlined;
      case SendItemKind.file:
        return Icons.table_rows_outlined;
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
                  '${item.sizeMb.toStringAsFixed(1)} MB',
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