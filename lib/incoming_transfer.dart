enum IncomingFileKind { document, image, other }

class IncomingFile {
  final String name;
  final double sizeMb;
  final IncomingFileKind kind;
  const IncomingFile(this.name, this.sizeMb, this.kind);
}

class IncomingTransfer {
  final String senderName;
  final List<IncomingFile> files;
  const IncomingTransfer({required this.senderName, required this.files});

  double get totalMb => files.fold(0.0, (sum, f) => sum + f.sizeMb);
}