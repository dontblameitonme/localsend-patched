import 'dart:async';
import 'package:flutter/material.dart';
import 'package:localsend_app/model/chat/chat_conversation.dart';
import 'package:localsend_app/model/chat/chat_message.dart';
import 'package:localsend_app/pages/chat/chat_room_page.dart';
import 'package:localsend_app/provider/chat/chat_provider.dart';
import 'package:localsend_app/provider/network/nearby_devices_provider.dart';
import 'package:localsend_app/util/device_type_ext.dart';
import 'package:localsend_app/widget/responsive_builder.dart';
import 'package:localsend_isolates/model/device.dart';
import 'package:refena_flutter/refena_flutter.dart';
import 'package:routerino/routerino.dart';

class ChatTab extends StatefulWidget {
  const ChatTab({super.key});

  @override
  State<ChatTab> createState() => _ChatTabState();
}

class _ChatTabState extends State<ChatTab> with Refena {
  String? _selectedFingerprint;
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final chatState = context.watch(chatProvider);
    final nearbyDevices = context.watch(nearbyDevicesProvider).allDevices;
    final conversations = chatState.conversations;

    // Devices that are online and not in conversations yet
    final onlineNewDevices = nearbyDevices.values.where(
      (d) => !conversations.any((c) => c.deviceFingerprint == d.fingerprint),
    ).toList();

    return ResponsiveBuilder(
      builder: (sizingInformation) {
        final isMasterDetail = !sizingInformation.isMobile;

        Widget listContent = _buildConversationList(
          context: context,
          conversations: conversations,
          onlineNewDevices: onlineNewDevices,
          nearbyDevices: nearbyDevices,
          isMasterDetail: isMasterDetail,
        );

        if (!isMasterDetail) {
          return Scaffold(
            appBar: AppBar(
              title: const Text('局域网消息'),
            ),
            body: listContent,
          );
        }

        // Master-Detail Layout (Desktop & Tablet)
        Device? selectedDevice;
        if (_selectedFingerprint != null) {
          if (nearbyDevices.containsKey(_selectedFingerprint)) {
            selectedDevice = nearbyDevices[_selectedFingerprint];
          } else {
            final conv = conversations.where((c) => c.deviceFingerprint == _selectedFingerprint).firstOrNull;
            if (conv != null) {
              selectedDevice = Device(
                signalingId: null,
                ip: '0.0.0.0',
                version: '1.0.0',
                port: 8080,
                https: false,
                fingerprint: conv.deviceFingerprint,
                alias: conv.alias,
                deviceModel: conv.deviceModel,
                deviceType: conv.deviceType,
                download: false,
                channels: const [],
              );
            }
          }
        }

        return Row(
          children: [
            SizedBox(
              width: 320,
              child: Scaffold(
                appBar: AppBar(
                  title: const Text('局域网消息'),
                ),
                body: listContent,
              ),
            ),
            VerticalDivider(width: 1, color: Theme.of(context).dividerColor.withValues(alpha: 0.15)),
            Expanded(
              child: selectedDevice != null
                  ? ChatRoomPage(
                      key: ValueKey(selectedDevice.fingerprint),
                      device: selectedDevice,
                      embedded: true,
                    )
                  : Scaffold(
                      body: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.chat_outlined,
                              size: 72,
                              color: Theme.of(context).hintColor.withValues(alpha: 0.3),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              '选择一个在线设备或历史会话开始聊天',
                              style: TextStyle(
                                color: Theme.of(context).hintColor,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildConversationList({
    required BuildContext context,
    required List<ChatConversation> conversations,
    required List<Device> onlineNewDevices,
    required Map<String, Device> nearbyDevices,
    required bool isMasterDetail,
  }) {
    final theme = Theme.of(context);

    final filteredConversations = conversations.where((c) {
      if (_searchQuery.isEmpty) return true;
      return c.alias.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();

    final filteredOnlineNew = onlineNewDevices.where((d) {
      if (_searchQuery.isEmpty) return true;
      return d.alias.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: TextField(
            onChanged: (val) => setState(() => _searchQuery = val),
            decoration: InputDecoration(
              hintText: '搜索设备或消息...',
              prefixIcon: const Icon(Icons.search, size: 20),
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              filled: true,
              fillColor: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
            ),
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 4),
            children: [
              if (filteredOnlineNew.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.green),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '在线设备 (${filteredOnlineNew.length})',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: theme.hintColor),
                      ),
                    ],
                  ),
                ),
                ...filteredOnlineNew.map((device) {
                  final isSelected = isMasterDetail && _selectedFingerprint == device.fingerprint;
                  return ListTile(
                    selected: isSelected,
                    selectedTileColor: theme.colorScheme.primaryContainer.withValues(alpha: 0.35),
                    leading: Stack(
                      children: [
                        CircleAvatar(
                          backgroundColor: theme.colorScheme.primaryContainer,
                          child: Icon(device.deviceType.icon, color: theme.colorScheme.onPrimaryContainer),
                        ),
                        Positioned(
                          right: 0,
                          bottom: 0,
                          child: Container(
                            width: 11,
                            height: 11,
                            decoration: BoxDecoration(
                              color: Colors.green,
                              shape: BoxShape.circle,
                              border: Border.all(color: theme.scaffoldBackgroundColor, width: 1.5),
                            ),
                          ),
                        ),
                      ],
                    ),
                    title: Text(device.alias, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('${device.deviceModel ?? device.deviceType.label} • ${device.ip}'),
                    onTap: () => _onSelectDevice(device, isMasterDetail),
                  );
                }),
                const Divider(height: 16),
              ],
              if (filteredConversations.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: Text(
                    '会话列表',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: theme.hintColor),
                  ),
                ),
                ...filteredConversations.map((conv) {
                  final isOnline = nearbyDevices.containsKey(conv.deviceFingerprint);
                  final isSelected = isMasterDetail && _selectedFingerprint == conv.deviceFingerprint;
                  final timeString =
                      '${conv.updatedAt.hour.toString().padLeft(2, '0')}:${conv.updatedAt.minute.toString().padLeft(2, '0')}';

                  final Device device = nearbyDevices[conv.deviceFingerprint] ??
                      Device(
                        signalingId: null,
                        ip: '0.0.0.0',
                        version: '1.0.0',
                        port: 8080,
                        https: false,
                        fingerprint: conv.deviceFingerprint,
                        alias: conv.alias,
                        deviceModel: conv.deviceModel,
                        deviceType: conv.deviceType,
                        download: false,
                        channels: const [],
                      );

                  return ListTile(
                    selected: isSelected,
                    selectedTileColor: theme.colorScheme.primaryContainer.withValues(alpha: 0.35),
                    leading: Stack(
                      children: [
                        CircleAvatar(
                          backgroundColor: isOnline
                              ? theme.colorScheme.primaryContainer
                              : theme.colorScheme.surfaceContainerHighest,
                          child: Icon(
                            conv.deviceType.icon,
                            color: isOnline
                                ? theme.colorScheme.onPrimaryContainer
                                : theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        if (isOnline)
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: Container(
                              width: 11,
                              height: 11,
                              decoration: BoxDecoration(
                                color: Colors.green,
                                shape: BoxShape.circle,
                                border: Border.all(color: theme.scaffoldBackgroundColor, width: 1.5),
                              ),
                            ),
                          ),
                      ],
                    ),
                    title: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            conv.alias,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          timeString,
                          style: TextStyle(fontSize: 11, color: theme.hintColor),
                        ),
                      ],
                    ),
                    subtitle: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            _getLastMessagePreview(conv.lastMessage),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 13, color: theme.hintColor),
                          ),
                        ),
                        if (conv.unreadCount > 0)
                          Badge(
                            label: Text('${conv.unreadCount}'),
                            backgroundColor: theme.colorScheme.primary,
                          ),
                      ],
                    ),
                    onTap: () => _onSelectDevice(device, isMasterDetail),
                  );
                }),
              ],
              if (filteredConversations.isEmpty && filteredOnlineNew.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 80),
                  child: Center(
                    child: Column(
                      children: [
                        Icon(Icons.devices, size: 48, color: theme.hintColor.withValues(alpha: 0.4)),
                        const SizedBox(height: 12),
                        Text('未发现局域网设备或聊天记录', style: TextStyle(color: theme.hintColor)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  void _onSelectDevice(Device device, bool isMasterDetail) {
    if (isMasterDetail) {
      setState(() {
        _selectedFingerprint = device.fingerprint;
      });
      ref.redux(chatProvider).dispatch(SetActiveChatAction(device.fingerprint));
    } else {
      unawaited(Routerino.context.push(() => ChatRoomPage(device: device)));
    }
  }

  String _getLastMessagePreview(ChatMessage? message) {
    if (message == null) return '';
    switch (message.type) {
      case ChatMessageType.text:
        return message.content;
      case ChatMessageType.image:
        return '[图片]';
      case ChatMessageType.file:
        return '[文件] ${message.content}';
    }
  }
}
