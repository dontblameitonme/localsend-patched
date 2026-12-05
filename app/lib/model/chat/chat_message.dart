import 'package:dart_mappable/dart_mappable.dart';

part 'chat_message.mapper.dart';

@MappableEnum()
enum ChatMessageType {
  text,
  image,
  file,
}

@MappableEnum()
enum ChatMessageStatus {
  sending,
  success,
  failed,
}

@MappableClass()
class ChatMessage with ChatMessageMappable {
  final String id;
  final String deviceFingerprint;
  final String senderAlias;
  final bool isMine;
  final ChatMessageType type;
  final String content;
  final String? localPath;
  final int? fileSize;
  final ChatMessageStatus status;
  final DateTime timestamp;
  final String? sessionId;

  const ChatMessage({
    required this.id,
    required this.deviceFingerprint,
    required this.senderAlias,
    required this.isMine,
    required this.type,
    required this.content,
    this.localPath,
    this.fileSize,
    required this.status,
    required this.timestamp,
    this.sessionId,
  });
}
