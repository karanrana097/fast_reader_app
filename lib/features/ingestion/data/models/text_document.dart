import 'package:hive/hive.dart';

class TextDocument {
  final String id;
  final String title;
  final String content; // paragraphs separated by \n\n
  final DateTime createdAt;

  TextDocument({
    required this.id,
    required this.title,
    required this.content,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();
}

class TextDocumentAdapter extends TypeAdapter<TextDocument> {
  @override
  final int typeId = 0;

  @override
  TextDocument read(BinaryReader reader) {
    final id = reader.readString();
    final title = reader.readString();
    final content = reader.readString();
    final createdAt = DateTime.fromMillisecondsSinceEpoch(reader.readInt());
    return TextDocument(id: id, title: title, content: content, createdAt: createdAt);
  }

  @override
  void write(BinaryWriter writer, TextDocument obj) {
    writer.writeString(obj.id);
    writer.writeString(obj.title);
    writer.writeString(obj.content);
    writer.writeInt(obj.createdAt.millisecondsSinceEpoch);
  }
}
