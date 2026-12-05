import 'package:dart_mappable/dart_mappable.dart';
import 'package:localsend_app/model/chat/chat_message.dart';
import 'package:localsend_isolates/model/device.dart';

part 'chat_conversation.mapper.dart';

@MappableClass()
class ChatConversation with ChatConversationMappable {
  final String deviceFingerprint;
  final String alias;
  final String? deviceModel;
  final DeviceType deviceType;
  final ChatMessage? lastMessage;
  final int unreadCount;
  final DateTime updatedAt;

  const ChatConversation({
    required this.deviceFingerprint,
    required this.alias,
    this.deviceModel,
    required this.deviceType,
    this.lastMessage,
    required this.unreadCount,
    required this.updatedAt,
  });
}
