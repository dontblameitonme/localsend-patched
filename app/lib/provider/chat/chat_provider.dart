import 'dart:async';
import 'dart:convert';
import 'package:localsend_app/model/chat/chat_conversation.dart';
import 'package:localsend_app/model/chat/chat_message.dart';
import 'package:localsend_app/model/cross_file.dart';
import 'package:localsend_app/provider/network/send_provider.dart';
import 'package:localsend_app/provider/persistence_provider.dart';
import 'package:localsend_isolates/model/device.dart';
import 'package:localsend_isolates/model/file_type.dart';
import 'package:logging/logging.dart';
import 'package:refena_flutter/refena_flutter.dart';
import 'package:uuid/uuid.dart';

final _logger = Logger('ChatProvider');
const _uuid = Uuid();

class ChatState {
  final List<ChatConversation> conversations;
  final Map<String, List<ChatMessage>> messages; // Key: deviceFingerprint
  final String? activeFingerprint;

  const ChatState({
    required this.conversations,
    required this.messages,
    this.activeFingerprint,
  });

  ChatState copyWith({
    List<ChatConversation>? conversations,
    Map<String, List<ChatMessage>>? messages,
    String? activeFingerprint,
    bool clearActive = false,
  }) {
    return ChatState(
      conversations: conversations ?? this.conversations,
      messages: messages ?? this.messages,
      activeFingerprint: clearActive ? null : (activeFingerprint ?? this.activeFingerprint),
    );
  }
}

final chatProvider = ReduxProvider<ChatService, ChatState>((ref) {
  return ChatService(
    persistence: ref.read(persistenceProvider),
    sendNotifier: ref.notifier(sendProvider),
  );
});

class ChatService extends ReduxNotifier<ChatState> {
  final PersistenceService persistence;
  final SendNotifier sendNotifier;

  ChatService({
    required this.persistence,
    required this.sendNotifier,
  });

  @override
  ChatState init() {
    final conversations = persistence.getChatConversations();
    final messages = <String, List<ChatMessage>>{};
    for (final conv in conversations) {
      messages[conv.deviceFingerprint] = persistence.getChatMessages(conv.deviceFingerprint);
    }
    return ChatState(
      conversations: conversations,
      messages: messages,
      activeFingerprint: null,
    );
  }
}

/// Action to set the currently active conversation room (or null when leaving)
class SetActiveChatAction extends ReduxAction<ChatService, ChatState> {
  final String? fingerprint;

  SetActiveChatAction(this.fingerprint);

  @override
  ChatState reduce() {
    if (fingerprint == null) {
      return state.copyWith(clearActive: true);
    }

    final updatedConversations = state.conversations.map((c) {
      if (c.deviceFingerprint == fingerprint && c.unreadCount > 0) {
        return c.copyWith(unreadCount: 0);
      }
      return c;
    }).toList();

    // Persist updated unread counts
    unawaited(notifier.persistence.setChatConversations(updatedConversations));

    // Load messages if not loaded yet
    final currentMessages = state.messages[fingerprint] ?? notifier.persistence.getChatMessages(fingerprint!);

    return state.copyWith(
      activeFingerprint: fingerprint,
      conversations: updatedConversations,
      messages: {
        ...state.messages,
        fingerprint!: currentMessages,
      },
    );
  }
}

/// Action to send a text message to a device
class SendTextMessageAction extends AsyncReduxAction<ChatService, ChatState> {
  final Device target;
  final String text;

  SendTextMessageAction({
    required this.target,
    required this.text,
  });

  @override
  Future<ChatState> reduce() async {
    final msgId = _uuid.v4();
    final now = DateTime.now();
    final myAlias = notifier.persistence.getAlias();

    final message = ChatMessage(
      id: msgId,
      deviceFingerprint: target.fingerprint,
      senderAlias: myAlias,
      isMine: true,
      type: ChatMessageType.text,
      content: text,
      localPath: null,
      fileSize: utf8.encode(text).length,
      status: ChatMessageStatus.sending,
      timestamp: now,
    );

    // 1. Optimistic UI update
    final currentMsgs = state.messages[target.fingerprint] ?? notifier.persistence.getChatMessages(target.fingerprint);
    final updatedMsgs = [...currentMsgs, message];

    final updatedConvList = _updateConversationsList(
      conversations: state.conversations,
      target: target,
      lastMessage: message,
      timestamp: now,
      isIncoming: false,
    );

    await notifier.persistence.setChatMessages(target.fingerprint, updatedMsgs);
    await notifier.persistence.setChatConversations(updatedConvList);

    // 2. Perform background transmission
    _sendPayloadInBackground(
      target: target,
      messageId: msgId,
      crossFiles: [
        CrossFile(
          name: '$msgId.txt',
          fileType: FileType.text,
          size: utf8.encode(text).length,
          thumbnail: null,
          asset: null,
          path: null,
          bytes: utf8.encode(text),
          lastModified: null,
          lastAccessed: null,
        ),
      ],
    );

    return state.copyWith(
      conversations: updatedConvList,
      messages: {
        ...state.messages,
        target.fingerprint: updatedMsgs,
      },
    );
  }

  void _sendPayloadInBackground({
    required Device target,
    required String messageId,
    required List<CrossFile> crossFiles,
  }) async {
    try {
      await notifier.sendNotifier.startSession(
            target: target,
            files: crossFiles,
            background: true,
          );

      await dispatchAsync(UpdateMessageStatusAction(
        fingerprint: target.fingerprint,
        messageId: messageId,
        status: ChatMessageStatus.success,
      ));
    } catch (e) {
      _logger.warning('Failed to send chat message $messageId', e);
      await dispatchAsync(UpdateMessageStatusAction(
        fingerprint: target.fingerprint,
        messageId: messageId,
        status: ChatMessageStatus.failed,
      ));
    }
  }
}

/// Action to send file/image messages
class SendFilesMessageAction extends AsyncReduxAction<ChatService, ChatState> {
  final Device target;
  final List<CrossFile> files;

  SendFilesMessageAction({
    required this.target,
    required this.files,
  });

  @override
  Future<ChatState> reduce() async {
    if (files.isEmpty) return state;

    final now = DateTime.now();
    final myAlias = notifier.persistence.getAlias();
    final currentMsgs = state.messages[target.fingerprint] ?? notifier.persistence.getChatMessages(target.fingerprint);

    final newMessages = <ChatMessage>[];
    for (final file in files) {
      final msgId = _uuid.v4();
      final isImage = file.fileType == FileType.image;
      newMessages.add(ChatMessage(
        id: msgId,
        deviceFingerprint: target.fingerprint,
        senderAlias: myAlias,
        isMine: true,
        type: isImage ? ChatMessageType.image : ChatMessageType.file,
        content: file.name,
        localPath: file.path,
        fileSize: file.size,
        status: ChatMessageStatus.sending,
        timestamp: now,
      ));
    }

    final updatedMsgs = [...currentMsgs, ...newMessages];
    final updatedConvList = _updateConversationsList(
      conversations: state.conversations,
      target: target,
      lastMessage: newMessages.last,
      timestamp: now,
      isIncoming: false,
    );

    await notifier.persistence.setChatMessages(target.fingerprint, updatedMsgs);
    await notifier.persistence.setChatConversations(updatedConvList);

    // Background upload
    _sendFilesInBackground(
      target: target,
      messageIds: newMessages.map((m) => m.id).toList(),
      files: files,
    );

    return state.copyWith(
      conversations: updatedConvList,
      messages: {
        ...state.messages,
        target.fingerprint: updatedMsgs,
      },
    );
  }

  void _sendFilesInBackground({
    required Device target,
    required List<String> messageIds,
    required List<CrossFile> files,
  }) async {
    final sessionId = _uuid.v4();
    for (final msgId in messageIds) {
      await dispatchAsync(UpdateMessageStatusAction(
        fingerprint: target.fingerprint,
        messageId: msgId,
        status: ChatMessageStatus.sending,
        sessionId: sessionId,
      ));
    }

    try {
      await notifier.sendNotifier.startSession(
        target: target,
        files: files,
        background: true,
        customSessionId: sessionId,
      );

      for (final msgId in messageIds) {
        await dispatchAsync(UpdateMessageStatusAction(
          fingerprint: target.fingerprint,
          messageId: msgId,
          status: ChatMessageStatus.success,
          sessionId: sessionId,
        ));
      }
    } catch (e) {
      _logger.warning('Failed to send chat files', e);
      for (final msgId in messageIds) {
        await dispatchAsync(UpdateMessageStatusAction(
          fingerprint: target.fingerprint,
          messageId: msgId,
          status: ChatMessageStatus.failed,
        ));
      }
    }
  }
}

/// Action called when a message or file is received from another device
class ReceiveChatMessageAction extends AsyncReduxAction<ChatService, ChatState> {
  final Device sender;
  final String senderAlias;
  final ChatMessageType type;
  final String content;
  final String? localPath;
  final int? fileSize;

  ReceiveChatMessageAction({
    required this.sender,
    required this.senderAlias,
    required this.type,
    required this.content,
    this.localPath,
    this.fileSize,
  });

  @override
  Future<ChatState> reduce() async {
    final now = DateTime.now();
    final msgId = _uuid.v4();

    final message = ChatMessage(
      id: msgId,
      deviceFingerprint: sender.fingerprint,
      senderAlias: senderAlias,
      isMine: false,
      type: type,
      content: content,
      localPath: localPath,
      fileSize: fileSize,
      status: ChatMessageStatus.success,
      timestamp: now,
    );

    final currentMsgs = state.messages[sender.fingerprint] ?? notifier.persistence.getChatMessages(sender.fingerprint);
    final updatedMsgs = [...currentMsgs, message];

    final isChatActive = state.activeFingerprint == sender.fingerprint;
    final updatedConvList = _updateConversationsList(
      conversations: state.conversations,
      target: sender,
      lastMessage: message,
      timestamp: now,
      isIncoming: true,
      incrementUnread: !isChatActive,
    );

    await notifier.persistence.setChatMessages(sender.fingerprint, updatedMsgs);
    await notifier.persistence.setChatConversations(updatedConvList);

    return state.copyWith(
      conversations: updatedConvList,
      messages: {
        ...state.messages,
        sender.fingerprint: updatedMsgs,
      },
    );
  }
}

/// Action to update single message status (success/failed)
class UpdateMessageStatusAction extends AsyncReduxAction<ChatService, ChatState> {
  final String fingerprint;
  final String messageId;
  final ChatMessageStatus status;
  final String? sessionId;

  UpdateMessageStatusAction({
    required this.fingerprint,
    required this.messageId,
    required this.status,
    this.sessionId,
  });

  @override
  Future<ChatState> reduce() async {
    final currentMsgs = state.messages[fingerprint] ?? notifier.persistence.getChatMessages(fingerprint);
    final index = currentMsgs.indexWhere((m) => m.id == messageId);
    if (index == -1) return state;

    final updatedMsg = currentMsgs[index].copyWith(
      status: status,
      sessionId: sessionId ?? currentMsgs[index].sessionId,
    );
    final updatedMsgs = [...currentMsgs]..[index] = updatedMsg;

    await notifier.persistence.setChatMessages(fingerprint, updatedMsgs);

    return state.copyWith(
      messages: {
        ...state.messages,
        fingerprint: updatedMsgs,
      },
    );
  }
}

/// Action to retry sending a failed message
class RetryChatMessageAction extends AsyncReduxAction<ChatService, ChatState> {
  final Device target;
  final ChatMessage message;

  RetryChatMessageAction({
    required this.target,
    required this.message,
  });

  @override
  Future<ChatState> reduce() async {
    // Set status to sending
    await dispatchAsync(UpdateMessageStatusAction(
      fingerprint: target.fingerprint,
      messageId: message.id,
      status: ChatMessageStatus.sending,
    ));

    if (message.type == ChatMessageType.text) {
      try {
        await notifier.sendNotifier.startSession(
              target: target,
              files: [
                CrossFile(
                  name: '${message.id}.txt',
                  fileType: FileType.text,
                  size: utf8.encode(message.content).length,
                  thumbnail: null,
                  asset: null,
                  path: null,
                  bytes: utf8.encode(message.content),
                  lastModified: null,
                  lastAccessed: null,
                ),
              ],
              background: true,
            );
        await dispatchAsync(UpdateMessageStatusAction(
          fingerprint: target.fingerprint,
          messageId: message.id,
          status: ChatMessageStatus.success,
        ));
      } catch (e) {
        await dispatchAsync(UpdateMessageStatusAction(
          fingerprint: target.fingerprint,
          messageId: message.id,
          status: ChatMessageStatus.failed,
        ));
      }
    }

    return state;
  }
}

/// Action to delete a single message
class DeleteChatMessageAction extends AsyncReduxAction<ChatService, ChatState> {
  final String fingerprint;
  final String messageId;

  DeleteChatMessageAction({
    required this.fingerprint,
    required this.messageId,
  });

  @override
  Future<ChatState> reduce() async {
    final currentMsgs = state.messages[fingerprint] ?? notifier.persistence.getChatMessages(fingerprint);
    final updatedMsgs = currentMsgs.where((m) => m.id != messageId).toList();

    await notifier.persistence.setChatMessages(fingerprint, updatedMsgs);

    // Update conversation lastMessage
    final convIndex = state.conversations.indexWhere((c) => c.deviceFingerprint == fingerprint);
    List<ChatConversation> updatedConvs = state.conversations;
    if (convIndex != -1) {
      final oldConv = state.conversations[convIndex];
      final newLastMsg = updatedMsgs.isNotEmpty ? updatedMsgs.last : null;
      updatedConvs = [...state.conversations]..[convIndex] = oldConv.copyWith(lastMessage: newLastMsg);
      await notifier.persistence.setChatConversations(updatedConvs);
    }

    return state.copyWith(
      conversations: updatedConvs,
      messages: {
        ...state.messages,
        fingerprint: updatedMsgs,
      },
    );
  }
}

/// Action to clear the full history with a device
class ClearChatHistoryAction extends AsyncReduxAction<ChatService, ChatState> {
  final String fingerprint;

  ClearChatHistoryAction(this.fingerprint);

  @override
  Future<ChatState> reduce() async {
    await notifier.persistence.clearChatMessages(fingerprint);

    final updatedConvs = state.conversations.where((c) => c.deviceFingerprint != fingerprint).toList();
    await notifier.persistence.setChatConversations(updatedConvs);

    final updatedMessages = {...state.messages}..remove(fingerprint);

    return state.copyWith(
      conversations: updatedConvs,
      messages: updatedMessages,
    );
  }
}

List<ChatConversation> _updateConversationsList({
  required List<ChatConversation> conversations,
  required Device target,
  required ChatMessage lastMessage,
  required DateTime timestamp,
  required bool isIncoming,
  bool incrementUnread = false,
}) {
  final existingIndex = conversations.indexWhere((c) => c.deviceFingerprint == target.fingerprint);

  final unread = (existingIndex != -1 ? conversations[existingIndex].unreadCount : 0) + (incrementUnread ? 1 : 0);

  final updatedConv = ChatConversation(
    deviceFingerprint: target.fingerprint,
    alias: target.alias,
    deviceModel: target.deviceModel,
    deviceType: target.deviceType,
    lastMessage: lastMessage,
    unreadCount: unread,
    updatedAt: timestamp,
  );

  final list = [...conversations];
  if (existingIndex != -1) {
    list.removeAt(existingIndex);
  }
  list.insert(0, updatedConv);
  return list;
}
