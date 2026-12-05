import 'package:localsend_app/model/chat/chat_conversation.dart';
import 'package:localsend_app/model/chat/chat_message.dart';
import 'package:localsend_app/provider/chat/chat_provider.dart';
import 'package:localsend_app/provider/network/send_provider.dart';
import 'package:localsend_isolates/model/device.dart';
import 'package:mockito/mockito.dart';
import 'package:refena_flutter/refena_flutter.dart';
import 'package:test/test.dart';

import '../../mocks.mocks.dart';

void main() {
  late MockPersistenceService persistenceService;

  setUp(() {
    persistenceService = MockPersistenceService();
    when(persistenceService.getChatConversations()).thenReturn([]);
    when(persistenceService.getChatMessages(any)).thenReturn([]);
    when(persistenceService.getAlias()).thenReturn('My Device');
  });

  test('Should initialize with empty chat state', () {
    final service = ReduxNotifier.test(
      redux: ChatService(
        persistence: persistenceService,
        sendNotifier: SendNotifier(),
      ),
    );

    expect(service.state.conversations, isEmpty);
    expect(service.state.messages, isEmpty);
    expect(service.state.activeFingerprint, isNull);
  });

  test('Should handle received chat message and increment unread count', () async {
    final service = ReduxNotifier.test(
      redux: ChatService(
        persistence: persistenceService,
        sendNotifier: SendNotifier(),
      ),
    );

    final sender = Device(
      signalingId: null,
      ip: '192.168.1.10',
      version: '1.0.0',
      port: 8080,
      https: false,
      fingerprint: 'peer-fingerprint',
      alias: 'Peer Phone',
      deviceModel: 'Pixel 8',
      deviceType: DeviceType.mobile,
      download: false,
      channels: const [],
    );

    await service.dispatchAsync(
      ReceiveChatMessageAction(
        sender: sender,
        senderAlias: 'Peer Phone',
        type: ChatMessageType.text,
        content: 'Hello LocalSend!',
      ),
    );

    expect(service.state.conversations.length, 1);
    expect(service.state.conversations.first.alias, 'Peer Phone');
    expect(service.state.conversations.first.unreadCount, 1);
    expect(service.state.messages['peer-fingerprint']?.length, 1);
    expect(service.state.messages['peer-fingerprint']?.first.content, 'Hello LocalSend!');
    expect(service.state.messages['peer-fingerprint']?.first.isMine, false);

    verify(persistenceService.setChatMessages('peer-fingerprint', any)).called(1);
    verify(persistenceService.setChatConversations(any)).called(1);
  });

  test('Should reset unread count when activating chat', () async {
    final initialConv = ChatConversation(
      deviceFingerprint: 'peer-fingerprint',
      alias: 'Peer Phone',
      deviceModel: 'Pixel 8',
      deviceType: DeviceType.mobile,
      lastMessage: null,
      unreadCount: 3,
      updatedAt: DateTime.now(),
    );

    final service = ReduxNotifier.test(
      redux: ChatService(
        persistence: persistenceService,
        sendNotifier: SendNotifier(),
      ),
      initialState: ChatState(
        conversations: [initialConv],
        messages: {'peer-fingerprint': []},
        activeFingerprint: null,
      ),
    );

    expect(service.state.conversations.first.unreadCount, 3);

    service.dispatch(SetActiveChatAction('peer-fingerprint'));

    expect(service.state.activeFingerprint, 'peer-fingerprint');
    expect(service.state.conversations.first.unreadCount, 0);

    // Leaving chat room
    service.dispatch(SetActiveChatAction(null));
    expect(service.state.activeFingerprint, isNull);
  });

  test('Should delete single message and clear conversation', () async {
    final msg = ChatMessage(
      id: 'msg-1',
      deviceFingerprint: 'peer-1',
      senderAlias: 'Me',
      isMine: true,
      type: ChatMessageType.text,
      content: 'Test message',
      status: ChatMessageStatus.success,
      timestamp: DateTime.now(),
    );

    final service = ReduxNotifier.test(
      redux: ChatService(
        persistence: persistenceService,
        sendNotifier: SendNotifier(),
      ),
      initialState: ChatState(
        conversations: [
          ChatConversation(
            deviceFingerprint: 'peer-1',
            alias: 'Peer',
            deviceType: DeviceType.desktop,
            lastMessage: msg,
            unreadCount: 0,
            updatedAt: DateTime.now(),
          ),
        ],
        messages: {
          'peer-1': [msg],
        },
        activeFingerprint: 'peer-1',
      ),
    );

    expect(service.state.messages['peer-1']?.length, 1);

    // Delete message
    await service.dispatchAsync(DeleteChatMessageAction(fingerprint: 'peer-1', messageId: 'msg-1'));
    expect(service.state.messages['peer-1'], isEmpty);

    // Clear history
    await service.dispatchAsync(ClearChatHistoryAction('peer-1'));
    expect(service.state.conversations, isEmpty);
    expect(service.state.messages['peer-1'], isNull);

    verify(persistenceService.clearChatMessages('peer-1')).called(1);
  });
}
