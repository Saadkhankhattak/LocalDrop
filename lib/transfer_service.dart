import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'app_state.dart';
import 'history_screen.dart';
import 'incoming_transfer.dart';
import 'send_screen.dart';

typedef TransferProgressCallback = void Function({
required double sentMb,
required double speedMbps,
required int currentFileIndex,
required double currentFileFraction,
});

class TransferService {
  static const int port = 45455;
  static const MethodChannel _mediaScanner =
  MethodChannel('localdrop/media_scanner');

  ServerSocket? _server;

  Future<void> _notifyMediaScanner(String filePath) async {
    if (!Platform.isAndroid) return;
    try {
      await _mediaScanner.invokeMethod('scanFile', {'path': filePath});
    } catch (e) {
      debugPrint('MediaScanner notify failed: $e');
    }
  }

  // ---------------------------------------------------------------------------
  // RECEIVER SERVER (runs when Receive tab is active)
  // ---------------------------------------------------------------------------
  Future<void> startServer() async {
    if (_server != null) return;
    try {
      _server = await ServerSocket.bind(
        InternetAddress.anyIPv4,
        port,
        shared: true,
      );
      _server!.listen(_handleIncomingConnection, onError: (_) {});
    } catch (e) {
      debugPrint('Could not start transfer server: $e');
    }
  }

  Future<void> stopServer() async {
    await _server?.close();
    _server = null;
  }

  Future<void> _handleIncomingConnection(Socket socket) async {
    socket.setOption(SocketOption.tcpNoDelay, true);
    final reader = _SocketReader(socket);
    String senderName = 'Unknown device';
    List<IncomingFile> incomingFiles = [];
    double totalMb = 0;

    try {
      // 1. Read JSON metadata header
      final headerLine = await reader.readLine();
      if (headerLine == null) {
        await socket.close();
        return;
      }

      final header = jsonDecode(headerLine) as Map<String, dynamic>;
      senderName = (header['senderName'] as String?) ?? 'Unknown device';
      final rawFiles = (header['files'] as List<dynamic>? ?? []);

      final fileSpecs = <_IncomingFileSpec>[];
      incomingFiles = [];
      var totalExpectedBytes = 0;

      for (final f in rawFiles) {
        final map = f as Map<String, dynamic>;
        final name = (map['name'] as String?) ?? 'file';
        final bytes = (map['bytes'] as int?) ?? 0;
        final kindStr = (map['kind'] as String?) ?? 'file';
        final isText = kindStr == 'text';

        totalExpectedBytes += bytes;
        fileSpecs.add(_IncomingFileSpec(name: name, bytes: bytes, isText: isText));
        incomingFiles.add(
          IncomingFile(
            name,
            bytes / (1024 * 1024),
            _kindFromString(kindStr),
          ),
        );
      }

      totalMb = totalExpectedBytes / (1024 * 1024);
      final transfer = IncomingTransfer(
        senderName: senderName,
        files: incomingFiles,
      );

      // 2. Ask user via bottom sheet unless Quick Save is enabled
      final bool accepted = appState.quickSave
          ? true
          : await appState.requestIncomingApproval(transfer);

      if (!accepted) {
        socket.write('REJECT\n');
        await socket.flush();
        await socket.close();
        return;
      }

      // 3. Show live Receiving screen immediately on receiver device
      appState.updateReceivingProgress(
        ReceivingProgress(
          senderName: senderName,
          files: incomingFiles,
          receivedMb: 0,
          totalMb: totalMb,
          speedMbps: 0,
          activeIndex: 0,
          activeFraction: 0,
        ),
      );

      socket.write('ACCEPT\n');
      await socket.flush();

      // 4. Resolve configured save directory on Android
      final saveDir = await _resolveDownloadDir();

      // 5. Receive and write every byte of every file to disk
      var totalReceivedBytes = 0;
      final stopwatch = Stopwatch()..start();
      var lastUiUpdateMs = 0;

      for (var i = 0; i < fileSpecs.length; i++) {
        final spec = fileSpecs[i];
        final rawFileName = spec.isText
            ? '${_sanitizeName(spec.name)}.txt'
            : _sanitizeName(spec.name);
        final safeName = _uniqueFileName(saveDir, rawFileName);
        final outFile = File('${saveDir.path}/$safeName');
        final sink = outFile.openWrite();

        var fileReceivedBytes = 0;
        var remaining = spec.bytes;

        while (remaining > 0) {
          if (appState.isReceiveCancelled) {
            await sink.close();
            if (await outFile.exists()) await outFile.delete();
            socket.destroy();
            return;
          }

          final chunk = await reader.readChunk(remaining);
          if (chunk == null) {
            await sink.close();
            throw const SocketException('Sender disconnected mid-transfer');
          }

          sink.add(chunk);
          remaining -= chunk.length;
          fileReceivedBytes += chunk.length;
          totalReceivedBytes += chunk.length;

          final nowMs = stopwatch.elapsedMilliseconds;
          if (nowMs - lastUiUpdateMs >= 60 || remaining == 0) {
            lastUiUpdateMs = nowMs;
            final elapsedSec = (nowMs / 1000).clamp(0.05, double.infinity);
            final receivedMb = totalReceivedBytes / (1024 * 1024);
            final fileFraction = spec.bytes == 0
                ? 1.0
                : (fileReceivedBytes / spec.bytes).clamp(0.0, 1.0);

            appState.updateReceivingProgress(
              ReceivingProgress(
                senderName: senderName,
                files: incomingFiles,
                receivedMb: receivedMb,
                totalMb: totalMb,
                speedMbps: receivedMb / elapsedSec,
                activeIndex: i,
                activeFraction: fileFraction,
              ),
            );
          }
        }

        await sink.flush();
        await sink.close();

        // Index file in Android MediaStore so photos & videos appear in Gallery
        await _notifyMediaScanner(outFile.path);

        // Acknowledge each file written to disk so sender stays in sync
        socket.write('FILE_OK\n');
        await socket.flush();
      }

      // 6. Send final DONE acknowledgment only after ALL files are saved on disk
      socket.write('DONE\n');
      await socket.flush();
      await socket.close();

      // 7. Show Transfer Complete on receiver device
      final elapsedSec =
      (stopwatch.elapsedMilliseconds / 1000).clamp(0.05, double.infinity);
      appState.updateReceivingProgress(
        ReceivingProgress(
          senderName: senderName,
          files: incomingFiles,
          receivedMb: totalMb,
          totalMb: totalMb,
          speedMbps: totalMb / elapsedSec,
          activeIndex: fileSpecs.length,
          activeFraction: 1.0,
          completed: true,
        ),
      );

      final n = incomingFiles.length;
      final summarySubject = n == 1 ? incomingFiles.first.name : '$n files';
      appState.addHistoryEntry(
        HistoryEntry(
          title: '$summarySubject from $senderName',
          totalMb: totalMb,
          timestamp: DateTime.now(),
          direction: TransferDirection.received,
          status: TransferStatus.saved,
        ),
      );
    } catch (e) {
      debugPrint('Incoming transfer error: $e');
      if (appState.receivingProgress != null && !appState.isReceiveCancelled) {
        appState.updateReceivingProgress(
          ReceivingProgress(
            senderName: senderName,
            files: incomingFiles,
            receivedMb: appState.receivingProgress!.receivedMb,
            totalMb: totalMb,
            speedMbps: 0,
            activeIndex: appState.receivingProgress!.activeIndex,
            activeFraction: appState.receivingProgress!.activeFraction,
            error: 'Transfer interrupted: $e',
          ),
        );
      }
      try {
        await socket.close();
      } catch (_) {}
    }
  }

  // ---------------------------------------------------------------------------
  // SENDER CLIENT (runs from SendingScreen)
  // ---------------------------------------------------------------------------
  Future<void> sendItems({
    required String targetIp,
    required List<SendItem> items,
    required TransferProgressCallback onProgress,
    required bool Function() isCancelled,
  }) async {
    final socket = await Socket.connect(
      targetIp,
      port,
      timeout: const Duration(seconds: 8),
    );
    socket.setOption(SocketOption.tcpNoDelay, true);
    final reader = _SocketReader(socket);

    try {
      final payloads = <_OutgoingPayload>[];
      for (final item in items) {
        if (item.kind == SendItemKind.text) {
          final bytes = Uint8List.fromList(utf8.encode(item.textContent ?? ''));
          payloads.add(
            _OutgoingPayload(
              item: item,
              byteLength: bytes.length,
              memoryBytes: bytes,
            ),
          );
        } else {
          if (item.path == null) {
            throw Exception('Missing file path for ${item.name}');
          }
          final file = File(item.path!);
          if (!await file.exists()) {
            throw Exception('File not accessible: ${item.name}');
          }
          final len = await file.length();
          payloads.add(
            _OutgoingPayload(item: item, byteLength: len, file: file),
          );
        }
      }

      // 1. Send metadata header
      final header = {
        'senderName': appState.deviceName,
        'files': [
          for (final p in payloads)
            {
              'name': p.item.name,
              'bytes': p.byteLength,
              'kind': p.item.kind.name,
            }
        ],
      };
      socket.write('${jsonEncode(header)}\n');
      await socket.flush();

      // 2. Wait for receiver to tap Accept
      final decision = await reader.readLine().timeout(
        const Duration(seconds: 60),
        onTimeout: () => null,
      );
      if (decision != 'ACCEPT') {
        throw Exception(
          decision == 'REJECT'
              ? 'Receiver declined the transfer'
              : 'No response from receiver',
        );
      }

      // 3. Stream real file chunks over TCP with network flushes
      var totalSentBytes = 0;
      final stopwatch = Stopwatch()..start();
      var lastUiUpdateMs = 0;
      var bytesSinceFlush = 0;

      for (var i = 0; i < payloads.length; i++) {
        if (isCancelled()) {
          socket.destroy();
          return;
        }

        final payload = payloads[i];
        var fileSentBytes = 0;

        if (payload.memoryBytes != null) {
          socket.add(payload.memoryBytes!);
          await socket.flush();
          totalSentBytes += payload.byteLength;
          final elapsedSec =
          (stopwatch.elapsedMilliseconds / 1000).clamp(0.05, double.infinity);
          onProgress(
            sentMb: totalSentBytes / (1024 * 1024),
            speedMbps: (totalSentBytes / (1024 * 1024)) / elapsedSec,
            currentFileIndex: i,
            currentFileFraction: 0.99,
          );
        } else if (payload.file != null) {
          await for (final chunk in payload.file!.openRead()) {
            if (isCancelled()) {
              socket.destroy();
              return;
            }
            socket.add(chunk);
            totalSentBytes += chunk.length;
            fileSentBytes += chunk.length;
            bytesSinceFlush += chunk.length;

            if (bytesSinceFlush >= 256 * 1024) {
              await socket.flush();
              bytesSinceFlush = 0;
            }

            final nowMs = stopwatch.elapsedMilliseconds;
            if (nowMs - lastUiUpdateMs >= 60) {
              lastUiUpdateMs = nowMs;
              final elapsedSec =
              (nowMs / 1000).clamp(0.05, double.infinity);
              final fileFraction = payload.byteLength == 0
                  ? 0.99
                  : (fileSentBytes / payload.byteLength).clamp(0.0, 0.99);

              onProgress(
                sentMb: totalSentBytes / (1024 * 1024),
                speedMbps: (totalSentBytes / (1024 * 1024)) / elapsedSec,
                currentFileIndex: i,
                currentFileFraction: fileFraction,
              );
            }
          }
          await socket.flush();
          bytesSinceFlush = 0;
        }

        // Wait for receiver to confirm this file was completely saved to disk
        final fileAck = await reader.readLine().timeout(
          const Duration(seconds: 30),
          onTimeout: () => null,
        );
        if (fileAck != 'FILE_OK') {
          throw Exception('Receiver failed while saving ${payload.item.name}');
        }

        final elapsedSec =
        (stopwatch.elapsedMilliseconds / 1000).clamp(0.05, double.infinity);
        onProgress(
          sentMb: totalSentBytes / (1024 * 1024),
          speedMbps: (totalSentBytes / (1024 * 1024)) / elapsedSec,
          currentFileIndex: i + 1,
          currentFileFraction: 0.0,
        );
      }

      // 4. Wait for receiver's final DONE confirmation
      final ack = await reader.readLine().timeout(
        const Duration(seconds: 20),
        onTimeout: () => null,
      );
      if (ack != 'DONE') {
        throw Exception('Transfer did not complete on receiver');
      }
    } finally {
      try {
        await socket.close();
      } catch (_) {}
    }
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------
  Future<Directory> _resolveDownloadDir() async {
    if (Platform.isAndroid) {
      // 1. Try user-selected custom folder (or default Download/LocalDrop)
      final customDir = Directory(appState.saveDirectoryPath);
      try {
        if (!await customDir.exists()) {
          await customDir.create(recursive: true);
        }
        final probe = File('${customDir.path}/.localdrop_probe');
        await probe.writeAsString('ok');
        await probe.delete();
        return customDir;
      } catch (_) {}

      // 2. Fallback to root /storage/emulated/0/Download
      final rootDownload = Directory('/storage/emulated/0/Download');
      try {
        if (await rootDownload.exists()) {
          final probe = File('${rootDownload.path}/.localdrop_probe');
          await probe.writeAsString('ok');
          await probe.delete();
          return rootDownload;
        }
      } catch (_) {}

      // 3. Fallback to app external files directory
      final appExt = Directory(
        '/storage/emulated/0/Android/data/com.example.localdrop/files',
      );
      try {
        if (!await appExt.exists()) {
          await appExt.create(recursive: true);
        }
        return appExt;
      } catch (_) {}
    }

    final fallback = Directory('${Directory.systemTemp.path}/LocalDrop');
    if (!await fallback.exists()) {
      await fallback.create(recursive: true);
    }
    return fallback;
  }

  String _sanitizeName(String raw) {
    final cleaned = raw.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_').trim();
    return cleaned.isEmpty ? 'file' : cleaned;
  }

  String _uniqueFileName(Directory dir, String fileName) {
    var candidate = fileName;
    var counter = 1;
    final dot = fileName.lastIndexOf('.');
    final base = dot > 0 ? fileName.substring(0, dot) : fileName;
    final ext = dot > 0 ? fileName.substring(dot) : '';

    while (File('${dir.path}/$candidate').existsSync()) {
      candidate = '$base ($counter)$ext';
      counter++;
    }
    return candidate;
  }

  IncomingFileKind _kindFromString(String kind) {
    switch (kind) {
      case 'photo':
        return IncomingFileKind.image;
      case 'file':
        return IncomingFileKind.document;
      default:
        return IncomingFileKind.other;
    }
  }
}

class _IncomingFileSpec {
  final String name;
  final int bytes;
  final bool isText;
  const _IncomingFileSpec({
    required this.name,
    required this.bytes,
    required this.isText,
  });
}

class _OutgoingPayload {
  final SendItem item;
  final int byteLength;
  final File? file;
  final Uint8List? memoryBytes;
  const _OutgoingPayload({
    required this.item,
    required this.byteLength,
    this.file,
    this.memoryBytes,
  });
}

class _SocketReader {
  final StreamIterator<Uint8List> _iterator;
  final ListQueue<Uint8List> _chunks = ListQueue<Uint8List>();
  int _offset = 0;

  _SocketReader(Socket socket) : _iterator = StreamIterator(socket);

  Future<bool> _fill() async {
    if (!await _iterator.moveNext()) return false;
    final data = _iterator.current;
    if (data.isNotEmpty) {
      _chunks.addLast(data);
    }
    return true;
  }

  Future<String?> readLine() async {
    final lineBytes = <int>[];
    while (true) {
      while (_chunks.isEmpty) {
        if (!await _fill()) return null;
      }
      final current = _chunks.first;
      var nlIndex = -1;
      for (var i = _offset; i < current.length; i++) {
        if (current[i] == 10) {
          nlIndex = i;
          break;
        }
      }
      if (nlIndex != -1) {
        lineBytes.addAll(current.sublist(_offset, nlIndex));
        _offset = nlIndex + 1;
        if (_offset >= current.length) {
          _chunks.removeFirst();
          _offset = 0;
        }
        return utf8.decode(lineBytes).trim();
      } else {
        lineBytes.addAll(current.sublist(_offset));
        _chunks.removeFirst();
        _offset = 0;
      }
    }
  }

  Future<Uint8List?> readChunk(int maxBytes) async {
    while (_chunks.isEmpty) {
      if (!await _fill()) return null;
    }
    final current = _chunks.first;
    final available = current.length - _offset;
    final take = available <= maxBytes ? available : maxBytes;
    final out = Uint8List.sublistView(current, _offset, _offset + take);
    _offset += take;
    if (_offset >= current.length) {
      _chunks.removeFirst();
      _offset = 0;
    }
    return out;
  }
}

final TransferService transferService = TransferService();