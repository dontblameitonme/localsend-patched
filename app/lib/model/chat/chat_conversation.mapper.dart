// coverage:ignore-file
// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
// ignore_for_file: type=lint
// ignore_for_file: invalid_use_of_protected_member
// ignore_for_file: unused_element, unnecessary_cast, override_on_non_overriding_member
// ignore_for_file: strict_raw_type, inference_failure_on_untyped_parameter

part of 'chat_conversation.dart';

class ChatConversationMapper extends ClassMapperBase<ChatConversation> {
  ChatConversationMapper._();

  static ChatConversationMapper? _instance;
  static ChatConversationMapper ensureInitialized() {
    if (_instance == null) {
      MapperContainer.globals.use(_instance = ChatConversationMapper._());
      DeviceTypeMapper.ensureInitialized();
      ChatMessageMapper.ensureInitialized();
    }
    return _instance!;
  }

  @override
  final String id = 'ChatConversation';

  static String _$deviceFingerprint(ChatConversation v) => v.deviceFingerprint;
  static const Field<ChatConversation, String> _f$deviceFingerprint = Field(
    'deviceFingerprint',
    _$deviceFingerprint,
  );
  static String _$alias(ChatConversation v) => v.alias;
  static const Field<ChatConversation, String> _f$alias = Field(
    'alias',
    _$alias,
  );
  static String? _$deviceModel(ChatConversation v) => v.deviceModel;
  static const Field<ChatConversation, String> _f$deviceModel = Field(
    'deviceModel',
    _$deviceModel,
    opt: true,
  );
  static DeviceType _$deviceType(ChatConversation v) => v.deviceType;
  static const Field<ChatConversation, DeviceType> _f$deviceType = Field(
    'deviceType',
    _$deviceType,
  );
  static ChatMessage? _$lastMessage(ChatConversation v) => v.lastMessage;
  static const Field<ChatConversation, ChatMessage> _f$lastMessage = Field(
    'lastMessage',
    _$lastMessage,
    opt: true,
  );
  static int _$unreadCount(ChatConversation v) => v.unreadCount;
  static const Field<ChatConversation, int> _f$unreadCount = Field(
    'unreadCount',
    _$unreadCount,
  );
  static DateTime _$updatedAt(ChatConversation v) => v.updatedAt;
  static const Field<ChatConversation, DateTime> _f$updatedAt = Field(
    'updatedAt',
    _$updatedAt,
  );

  @override
  final MappableFields<ChatConversation> fields = const {
    #deviceFingerprint: _f$deviceFingerprint,
    #alias: _f$alias,
    #deviceModel: _f$deviceModel,
    #deviceType: _f$deviceType,
    #lastMessage: _f$lastMessage,
    #unreadCount: _f$unreadCount,
    #updatedAt: _f$updatedAt,
  };

  static ChatConversation _instantiate(DecodingData data) {
    return ChatConversation(
      deviceFingerprint: data.dec(_f$deviceFingerprint),
      alias: data.dec(_f$alias),
      deviceModel: data.dec(_f$deviceModel),
      deviceType: data.dec(_f$deviceType),
      lastMessage: data.dec(_f$lastMessage),
      unreadCount: data.dec(_f$unreadCount),
      updatedAt: data.dec(_f$updatedAt),
    );
  }

  @override
  final Function instantiate = _instantiate;

  static ChatConversation fromJson(Map<String, dynamic> map) {
    return ensureInitialized().decodeMap<ChatConversation>(map);
  }

  static ChatConversation deserialize(String json) {
    return ensureInitialized().decodeJson<ChatConversation>(json);
  }
}

mixin ChatConversationMappable {
  String serialize() {
    return ChatConversationMapper.ensureInitialized()
        .encodeJson<ChatConversation>(this as ChatConversation);
  }

  Map<String, dynamic> toJson() {
    return ChatConversationMapper.ensureInitialized()
        .encodeMap<ChatConversation>(this as ChatConversation);
  }

  ChatConversationCopyWith<ChatConversation, ChatConversation, ChatConversation>
  get copyWith =>
      _ChatConversationCopyWithImpl<ChatConversation, ChatConversation>(
        this as ChatConversation,
        $identity,
        $identity,
      );
  @override
  String toString() {
    return ChatConversationMapper.ensureInitialized().stringifyValue(
      this as ChatConversation,
    );
  }

  @override
  bool operator ==(Object other) {
    return ChatConversationMapper.ensureInitialized().equalsValue(
      this as ChatConversation,
      other,
    );
  }

  @override
  int get hashCode {
    return ChatConversationMapper.ensureInitialized().hashValue(
      this as ChatConversation,
    );
  }
}

extension ChatConversationValueCopy<$R, $Out>
    on ObjectCopyWith<$R, ChatConversation, $Out> {
  ChatConversationCopyWith<$R, ChatConversation, $Out>
  get $asChatConversation =>
      $base.as((v, t, t2) => _ChatConversationCopyWithImpl<$R, $Out>(v, t, t2));
}

abstract class ChatConversationCopyWith<$R, $In extends ChatConversation, $Out>
    implements ClassCopyWith<$R, $In, $Out> {
  ChatMessageCopyWith<$R, ChatMessage, ChatMessage>? get lastMessage;
  $R call({
    String? deviceFingerprint,
    String? alias,
    String? deviceModel,
    DeviceType? deviceType,
    ChatMessage? lastMessage,
    int? unreadCount,
    DateTime? updatedAt,
  });
  ChatConversationCopyWith<$R2, $In, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  );
}

class _ChatConversationCopyWithImpl<$R, $Out>
    extends ClassCopyWithBase<$R, ChatConversation, $Out>
    implements ChatConversationCopyWith<$R, ChatConversation, $Out> {
  _ChatConversationCopyWithImpl(super.value, super.then, super.then2);

  @override
  late final ClassMapperBase<ChatConversation> $mapper =
      ChatConversationMapper.ensureInitialized();
  @override
  ChatMessageCopyWith<$R, ChatMessage, ChatMessage>? get lastMessage =>
      $value.lastMessage?.copyWith.$chain((v) => call(lastMessage: v));
  @override
  $R call({
    String? deviceFingerprint,
    String? alias,
    Object? deviceModel = $none,
    DeviceType? deviceType,
    Object? lastMessage = $none,
    int? unreadCount,
    DateTime? updatedAt,
  }) => $apply(
    FieldCopyWithData({
      if (deviceFingerprint != null) #deviceFingerprint: deviceFingerprint,
      if (alias != null) #alias: alias,
      if (deviceModel != $none) #deviceModel: deviceModel,
      if (deviceType != null) #deviceType: deviceType,
      if (lastMessage != $none) #lastMessage: lastMessage,
      if (unreadCount != null) #unreadCount: unreadCount,
      if (updatedAt != null) #updatedAt: updatedAt,
    }),
  );
  @override
  ChatConversation $make(CopyWithData data) => ChatConversation(
    deviceFingerprint: data.get(
      #deviceFingerprint,
      or: $value.deviceFingerprint,
    ),
    alias: data.get(#alias, or: $value.alias),
    deviceModel: data.get(#deviceModel, or: $value.deviceModel),
    deviceType: data.get(#deviceType, or: $value.deviceType),
    lastMessage: data.get(#lastMessage, or: $value.lastMessage),
    unreadCount: data.get(#unreadCount, or: $value.unreadCount),
    updatedAt: data.get(#updatedAt, or: $value.updatedAt),
  );

  @override
  ChatConversationCopyWith<$R2, ChatConversation, $Out2> $chain<$R2, $Out2>(
    Then<$Out2, $R2> t,
  ) => _ChatConversationCopyWithImpl<$R2, $Out2>($value, $cast, t);
}

