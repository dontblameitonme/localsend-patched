import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/model/chat/chat_message.dart';
import 'package:localsend_app/provider/file_transfer_provider.dart';
import 'package:localsend_app/provider/network/send_provider.dart';
import 'package:localsend_app/provider/network/server/server_provider.dart';
import 'package:localsend_app/util/native/open_file.dart';
import 'package:localsend_isolates/model/file_type.dart';
import 'package:localsend_isolates/util/file_size_helper.dart';
import 'package:localsend_isolates/util/file_speed_helper.dart';
import 'package:refena_flutter/refena_flutter.dart';

class ChatBubble extends StatelessWidget {
  final ChatMessage message;
  final VoidCallback? onRetry;
  final VoidCallback? onDelete;

  const ChatBubble({
    required this.message,
    this.onRetry,
    this.onDelete,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final isMine = message.isMine;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // High contrast bubble colors
    // My bubble: Vibrant Royal/Navy Blue with pure crisp white text (AAA contrast)
    final myBubbleColor = isDark ? const Color(0xFF2563EB) : const Color(0xFF3B82F6);
    const myTextColor = Colors.white;

    // Other party bubble: Solid elevated slate card with high contrast text
    final otherBubbleColor = isDark
        ? const Color(0xFF252733) // High contrast slate card
        : Colors.white; // Pure white card in light mode
    final otherTextColor = isDark ? const Color(0xFFF3F4F6) : const Color(0xFF1F2937);

    final border = isMine
        ? Border.all(color: Colors.white.withValues(alpha: 0.2), width: 0.8)
        : Border.all(
            color: isDark ? Colors.white.withValues(alpha: 0.15) : Colors.black.withValues(alpha: 0.08),
            width: 0.8,
          );

    final boxShadow = [
      BoxShadow(
        color: isMine
            ? myBubbleColor.withValues(alpha: 0.3)
            : (isDark ? Colors.black.withValues(alpha: 0.3) : Colors.black.withValues(alpha: 0.06)),
        blurRadius: 4,
        offset: const Offset(0, 1.5),
      ),
    ];

    final timeString =
        '${message.timestamp.hour.toString().padLeft(2, '0')}:${message.timestamp.minute.toString().padLeft(2, '0')}';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Row(
        mainAxisAlignment: isMine ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (isMine && message.status == ChatMessageStatus.failed)
            IconButton(
              icon: Icon(Icons.error_outline, color: theme.colorScheme.error, size: 20),
              tooltip: t.general.reset,
              onPressed: onRetry,
            ),
          Flexible(
            child: GestureDetector(
              onSecondaryTapDown: (details) => _showContextMenu(context, details.globalPosition),
              onLongPressStart: (details) => _showContextMenu(context, details.globalPosition),
              child: Container(
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.sizeOf(context).width * 0.76,
                ),
                decoration: BoxDecoration(
                  color: isMine ? myBubbleColor : otherBubbleColor,
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(16),
                    topRight: const Radius.circular(16),
                    bottomLeft: Radius.circular(isMine ? 16 : 4),
                    bottomRight: Radius.circular(isMine ? 4 : 16),
                  ),
                  border: border,
                  boxShadow: boxShadow,
                ),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Column(
                  crossAxisAlignment: isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                  children: [
                    if (!isMine)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          message.senderAlias,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: isDark ? const Color(0xFF93C5FD) : theme.colorScheme.primary,
                          ),
                        ),
                      ),
                    _buildContent(context, isMine, myTextColor, otherTextColor, isDark),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          timeString,
                          style: TextStyle(
                            fontSize: 10,
                            color: (isMine ? myTextColor : otherTextColor).withValues(alpha: 0.7),
                          ),
                        ),
                        if (isMine) ...[
                          const SizedBox(width: 4),
                          _buildStatusIcon(context, myTextColor),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    bool isMine,
    Color myTextColor,
    Color otherTextColor,
    bool isDark,
  ) {
    final textColor = isMine ? myTextColor : otherTextColor;

    switch (message.type) {
      case ChatMessageType.text:
        return _CollapsibleText(
          text: message.content,
          style: TextStyle(
            fontSize: 15,
            color: textColor,
            height: 1.4,
          ),
          isMine: isMine,
          actionColor: isMine
              ? Colors.white.withValues(alpha: 0.9)
              : (isDark ? const Color(0xFF93C5FD) : Theme.of(context).colorScheme.primary),
        );

      case ChatMessageType.image:
        final hasLocalFile = message.localPath != null && File(message.localPath!).existsSync();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (hasLocalFile)
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 240, maxWidth: 280),
                  child: InkWell(
                    onTap: () async => openFile(context, FileType.image, message.localPath!),
                    child: Image.file(
                      File(message.localPath!),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              )
            else
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.image, color: textColor, size: 24),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      message.content,
                      style: TextStyle(color: textColor, fontWeight: FontWeight.w500),
                    ),
                  ),
                ],
              ),
          ],
        );

      case ChatMessageType.file:
        final hasLocalFile = message.localPath != null && File(message.localPath!).existsSync();
        final sizeText = message.fileSize != null ? message.fileSize!.asReadableFileSize : '';
        final isSending = message.status == ChatMessageStatus.sending;

        return InkWell(
          onTap: hasLocalFile ? () async => openFile(context, FileType.other, message.localPath!) : null,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: isMine
                  ? Colors.black.withValues(alpha: 0.14)
                  : (isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.04)),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: isMine
                            ? Colors.white.withValues(alpha: 0.25)
                            : Theme.of(context).colorScheme.primaryContainer,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        _getFileIcon(message.content),
                        color: isMine ? myTextColor : Theme.of(context).colorScheme.onPrimaryContainer,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            message.content,
                            style: TextStyle(
                              color: textColor,
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (sizeText.isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              sizeText,
                              style: TextStyle(
                                color: textColor.withValues(alpha: 0.75),
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                if (isSending && message.sessionId != null) ...[
                  const SizedBox(height: 8),
                  _TransferProgressCard(
                    sessionId: message.sessionId!,
                    fileSize: message.fileSize ?? 1,
                    textColor: textColor,
                  ),
                ],
              ],
            ),
          ),
        );
    }
  }

  Widget _buildStatusIcon(BuildContext context, Color color) {
    switch (message.status) {
      case ChatMessageStatus.sending:
        return SizedBox(
          width: 10,
          height: 10,
          child: CircularProgressIndicator(
            strokeWidth: 1.5,
            valueColor: AlwaysStoppedAnimation<Color>(color.withValues(alpha: 0.85)),
          ),
        );
      case ChatMessageStatus.success:
        return Icon(Icons.done_all, size: 13, color: color.withValues(alpha: 0.85));
      case ChatMessageStatus.failed:
        return Icon(Icons.error, size: 13, color: Theme.of(context).colorScheme.error);
    }
  }

  IconData _getFileIcon(String filename) {
    final ext = filename.split('.').last.toLowerCase();
    switch (ext) {
      case 'apk':
        return Icons.android;
      case 'pdf':
        return Icons.picture_as_pdf;
      case 'doc':
      case 'docx':
      case 'txt':
        return Icons.description;
      case 'zip':
      case 'rar':
      case '7z':
      case 'tar':
      case 'gz':
        return Icons.folder_zip;
      case 'mp3':
      case 'flac':
      case 'wav':
      case 'm4a':
        return Icons.audiotrack;
      case 'mp4':
      case 'mkv':
      case 'mov':
      case 'avi':
        return Icons.movie;
      case 'png':
      case 'jpg':
      case 'jpeg':
      case 'webp':
      case 'gif':
        return Icons.image;
      default:
        return Icons.insert_drive_file;
    }
  }

  void _showContextMenu(BuildContext context, Offset position) {
    final RenderBox overlay = Overlay.of(context).context.findRenderObject() as RenderBox;
    final relativePosition = RelativeRect.fromRect(
      Rect.fromPoints(position, position),
      Offset.zero & overlay.size,
    );

    unawaited(
      showMenu<String>(
        context: context,
        position: relativePosition,
        items: [
          if (message.type == ChatMessageType.text)
            PopupMenuItem(
              value: 'copy',
              child: Row(
                children: [
                  const Icon(Icons.copy, size: 18),
                  const SizedBox(width: 8),
                  Text(t.general.copy),
                ],
              ),
            ),
          if (message.status == ChatMessageStatus.failed && onRetry != null)
            PopupMenuItem(
              value: 'retry',
              child: Row(
                children: [
                  const Icon(Icons.refresh, size: 18),
                  const SizedBox(width: 8),
                  Text(t.general.reset),
                ],
              ),
            ),
          if (onDelete != null)
            PopupMenuItem(
              value: 'delete',
              child: Row(
                children: [
                  Icon(Icons.delete, size: 18, color: Theme.of(context).colorScheme.error),
                  const SizedBox(width: 8),
                  Text(t.general.delete, style: TextStyle(color: Theme.of(context).colorScheme.error)),
                ],
              ),
            ),
        ],
      ).then((value) async {
        if (!context.mounted) return;
        if (value == 'copy') {
          await Clipboard.setData(ClipboardData(text: message.content));
          if (context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(content: Text(t.general.copiedToClipboard), duration: const Duration(seconds: 1)),
            );
          }
        } else if (value == 'retry') {
          onRetry?.call();
        } else if (value == 'delete') {
          onDelete?.call();
        }
      }),
    );
  }
}

/// Collapsible long text widget with 800-character threshold
class _CollapsibleText extends StatefulWidget {
  final String text;
  final TextStyle style;
  final bool isMine;
  final Color actionColor;

  const _CollapsibleText({
    required this.text,
    required this.style,
    required this.isMine,
    required this.actionColor,
  });

  @override
  State<_CollapsibleText> createState() => _CollapsibleTextState();
}

class _CollapsibleTextState extends State<_CollapsibleText> {
  bool _expanded = false;

  static const int _characterLimit = 800;
  static const int _newlineLimit = 12;

  bool get _isLongText =>
      widget.text.length > _characterLimit || '\n'.allMatches(widget.text).length >= _newlineLimit;

  @override
  Widget build(BuildContext context) {
    if (!_isLongText) {
      return SelectableText(
        widget.text,
        style: widget.style,
      );
    }

    final displayText = _expanded
        ? widget.text
        : '${widget.text.substring(0, _characterLimit.clamp(0, widget.text.length))}...';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SelectableText(
          displayText,
          style: widget.style,
        ),
        const SizedBox(height: 6),
        InkWell(
          onTap: () => setState(() => _expanded = !_expanded),
          borderRadius: BorderRadius.circular(6),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _expanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                  size: 16,
                  color: widget.actionColor,
                ),
                const SizedBox(width: 4),
                Text(
                  _expanded ? '收起' : '展开全文 (共 ${widget.text.length} 字)',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: widget.actionColor,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Real-time live transfer stats widget inside the file card
class _TransferProgressCard extends StatelessWidget {
  final String sessionId;
  final int fileSize;
  final Color textColor;

  const _TransferProgressCard({
    required this.sessionId,
    required this.fileSize,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    final ref = context.ref;
    final sendSession = ref.watch(sendProvider.select((s) => s[sessionId]));
    final receiveSession = ref.watch(serverProvider.select((s) => s?.session?.sessionId == sessionId ? s?.session : null));

    final startTime = sendSession?.startTime ?? receiveSession?.startTime;
    final endTime = sendSession?.endTime ?? receiveSession?.endTime;

    final transferNotifier = ref.watch(fileTransferProvider);
    final files = sendSession?.files.values.toList() ?? [];
    final double progress;
    if (files.isNotEmpty) {
      final totalProgress = files.map((f) => transferNotifier.getProgress(sessionId: sessionId, fileId: f.file.id)).fold<double>(0, (sum, p) => sum + p);
      progress = (totalProgress / files.length).clamp(0.0, 1.0);
    } else {
      progress = 0.0;
    }

    final currBytes = (progress * fileSize).toInt();
    final speedInBytes = measureSpeed(
      startTime: startTime,
      endTime: endTime,
      bytes: currBytes,
    );

    final speedText = speedInBytes != null ? '${speedInBytes.asReadableFileSize}/s' : '传输中...';
    final progressText = '${currBytes.asReadableFileSize} / ${fileSize.asReadableFileSize}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: progress > 0 ? progress : null,
            minHeight: 4,
            backgroundColor: textColor.withValues(alpha: 0.15),
            valueColor: AlwaysStoppedAnimation<Color>(
              textColor.withValues(alpha: 0.9),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              speedText,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: textColor.withValues(alpha: 0.85),
              ),
            ),
            Text(
              progressText,
              style: TextStyle(
                fontSize: 10,
                color: textColor.withValues(alpha: 0.7),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
