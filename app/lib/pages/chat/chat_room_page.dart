import 'dart:async';
import 'dart:io';
import 'package:desktop_drop/desktop_drop.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:localsend_app/config/theme.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/model/cross_file.dart';
import 'package:localsend_app/pages/chat/widget/chat_bubble.dart';
import 'package:localsend_app/pages/chat/widget/chat_input_bar.dart';
import 'package:localsend_app/pages/device_details_page.dart';
import 'package:localsend_app/provider/chat/chat_provider.dart';
import 'package:localsend_app/provider/network/nearby_devices_provider.dart';
import 'package:localsend_app/util/device_type_ext.dart';
import 'package:localsend_app/util/native/cross_file_converters.dart';
import 'package:localsend_isolates/model/device.dart';
import 'package:refena_flutter/refena_flutter.dart';
import 'package:routerino/routerino.dart';

class ChatRoomPage extends StatefulWidget {
  final Device device;
  final bool embedded;

  const ChatRoomPage({
    required this.device,
    this.embedded = false,
    super.key,
  });

  @override
  State<ChatRoomPage> createState() => _ChatRoomPageState();
}

class _ChatRoomPageState extends State<ChatRoomPage> with Refena {
  final _scrollController = ScrollController();
  bool _isDragging = false;

  @override
  void initState() {
    super.initState();
    ensureRef((ref) {
      ref.redux(chatProvider).dispatch(SetActiveChatAction(widget.device.fingerprint));
    });
  }

  @override
  void didUpdateWidget(covariant ChatRoomPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.device.fingerprint != widget.device.fingerprint) {
      ref.redux(chatProvider).dispatch(SetActiveChatAction(widget.device.fingerprint));
    }
  }

  @override
  void dispose() {
    if (!widget.embedded) {
      ensureRef((ref) {
        ref.redux(chatProvider).dispatch(SetActiveChatAction(null));
      });
    }
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        unawaited(
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent,
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
          ),
        );
      }
    });
  }

  Future<void> _handleDroppedFiles(List<XFile> files) async {
    final droppedFiles = <CrossFile>[];
    for (final file in files) {
      if (File(file.path).existsSync()) {
        final cross = await CrossFileConverters.convertXFile(file);
        droppedFiles.add(cross);
      }
    }
    if (droppedFiles.isNotEmpty) {
      await ref.redux(chatProvider).dispatchAsync(
            SendFilesMessageAction(
              target: widget.device,
              files: droppedFiles,
            ),
          );
      _scrollToBottom();
    }
  }

  @override
  Widget build(BuildContext context) {
    final chatState = context.watch(chatProvider);
    final messages = chatState.messages[widget.device.fingerprint] ?? [];
    final nearbyDevices = context.watch(nearbyDevicesProvider).allDevices;
    final isOnline = nearbyDevices.containsKey(widget.device.fingerprint);
    final currentDevice = nearbyDevices[widget.device.fingerprint] ?? widget.device;

    final theme = Theme.of(context);

    return DropTarget(
      onDragEntered: (_) => setState(() => _isDragging = true),
      onDragExited: (_) => setState(() => _isDragging = false),
      onDragDone: (event) async {
        setState(() => _isDragging = false);
        await _handleDroppedFiles(event.files);
      },
      child: Scaffold(
        backgroundColor: theme.brightness == Brightness.dark ? const Color(0xFF13141E) : const Color(0xFFF4F5F8),
        appBar: widget.embedded
            ? null
            : AppBar(
                title: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            currentDevice.alias,
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isOnline ? Colors.green : Colors.grey,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      isOnline ? '${currentDevice.deviceModel ?? currentDevice.deviceType.label} • ${currentDevice.ip}' : t.general.offline,
                      style: TextStyle(fontSize: 11, color: theme.hintColor),
                    ),
                  ],
                ),
                actions: [
                  IconButton(
                    icon: const Icon(Icons.info_outline),
                    tooltip: t.deviceDetailsPage.title,
                    onPressed: () => unawaited(context.push(() => DeviceDetailsPage(device: currentDevice))),
                  ),
                  PopupMenuButton<String>(
                    onSelected: (value) {
                      if (value == 'clear') {
                        unawaited(ref.redux(chatProvider).dispatchAsync(ClearChatHistoryAction(widget.device.fingerprint)));
                      }
                    },
                    itemBuilder: (context) => [
                      PopupMenuItem(
                        value: 'clear',
                        child: Row(
                          children: [
                            Icon(Icons.delete_sweep, color: theme.colorScheme.error, size: 20),
                            const SizedBox(width: 8),
                            Text(t.general.delete, style: TextStyle(color: theme.colorScheme.error)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
        body: Stack(
          children: [
            Column(
              children: [
                if (widget.embedded) ...[
                  // Embedded header for split screen
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: theme.cardColorWithElevation,
                      border: Border(
                        bottom: BorderSide(
                          color: theme.dividerColor.withValues(alpha: 0.15),
                          width: 1,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(currentDevice.deviceType.icon, size: 28, color: theme.colorScheme.primary),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      currentDevice.alias,
                                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: isOnline ? Colors.green : Colors.grey,
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                isOnline
                                    ? '${currentDevice.deviceModel ?? currentDevice.deviceType.label} • ${currentDevice.ip}'
                                    : t.general.offline,
                                style: TextStyle(fontSize: 12, color: theme.hintColor),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.info_outline),
                          tooltip: t.deviceDetailsPage.title,
                          onPressed: () => unawaited(context.push(() => DeviceDetailsPage(device: currentDevice))),
                        ),
                        IconButton(
                          icon: Icon(Icons.delete_sweep, color: theme.colorScheme.error),
                          tooltip: t.general.delete,
                          onPressed: () => unawaited(ref.redux(chatProvider).dispatchAsync(ClearChatHistoryAction(widget.device.fingerprint))),
                        ),
                      ],
                    ),
                  ),
                ],
                Expanded(
                  child: messages.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.chat_bubble_outline, size: 64, color: theme.hintColor.withValues(alpha: 0.4)),
                              const SizedBox(height: 12),
                              Text(
                                '开始与 ${currentDevice.alias} 发送消息或文件吧',
                                style: TextStyle(color: theme.hintColor, fontSize: 14),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          controller: _scrollController,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          itemCount: messages.length,
                          itemBuilder: (context, index) {
                            final msg = messages[index];
                            return ChatBubble(
                              message: msg,
                              onRetry: () => unawaited(ref.redux(chatProvider).dispatchAsync(
                                    RetryChatMessageAction(target: currentDevice, message: msg),
                                  )),
                              onDelete: () => unawaited(ref.redux(chatProvider).dispatchAsync(
                                    DeleteChatMessageAction(
                                      fingerprint: widget.device.fingerprint,
                                      messageId: msg.id,
                                    ),
                                  )),
                            );
                          },
                        ),
                ),
                ChatInputBar(
                  onSendText: (text) async {
                    await ref.redux(chatProvider).dispatchAsync(
                          SendTextMessageAction(
                            target: currentDevice,
                            text: text,
                          ),
                        );
                    _scrollToBottom();
                  },
                  onSendFiles: (files) async {
                    await ref.redux(chatProvider).dispatchAsync(
                          SendFilesMessageAction(
                            target: currentDevice,
                            files: files,
                          ),
                        );
                    _scrollToBottom();
                  },
                ),
              ],
            ),
            if (_isDragging)
              Container(
                color: theme.colorScheme.primary.withValues(alpha: 0.15),
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                    decoration: BoxDecoration(
                      color: theme.cardColorWithElevation,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withValues(alpha: 0.1), blurRadius: 10),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.file_upload, size: 48, color: theme.colorScheme.primary),
                        const SizedBox(height: 8),
                        Text(
                          '拖放文件至此以直接发送给 ${currentDevice.alias}',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
