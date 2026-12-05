import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:localsend_app/config/theme.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/model/cross_file.dart';
import 'package:localsend_app/provider/selection/selected_sending_files_provider.dart';
import 'package:localsend_app/util/native/file_picker.dart';
import 'package:localsend_app/util/native/platform_check.dart';
import 'package:refena_flutter/refena_flutter.dart';

class ChatInputBar extends StatefulWidget {
  final Future<void> Function(String text) onSendText;
  final Future<void> Function(List<CrossFile> files) onSendFiles;

  const ChatInputBar({
    required this.onSendText,
    required this.onSendFiles,
    super.key,
  });

  @override
  State<ChatInputBar> createState() => _ChatInputBarState();
}

class _ChatInputBarState extends State<ChatInputBar> {
  final _textController = TextEditingController();
  final _focusNode = FocusNode();
  bool _canSend = false;

  @override
  void initState() {
    super.initState();
    _textController.addListener(_onTextChanged);
  }

  void _onTextChanged() {
    final canSend = _textController.text.trim().isNotEmpty;
    if (canSend != _canSend) {
      setState(() {
        _canSend = canSend;
      });
    }
  }

  @override
  void dispose() {
    _textController.removeListener(_onTextChanged);
    _textController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final text = _textController.text.trim();
    if (text.isEmpty) return;

    _textController.clear();
    await widget.onSendText(text);
  }

  void _insertText(String pasteText) {
    final text = _textController.text;
    final selection = _textController.selection;
    if (selection.start >= 0 && selection.end >= 0 && selection.start <= text.length && selection.end <= text.length) {
      final newText = text.replaceRange(selection.start, selection.end, pasteText);
      final newSelectionIndex = selection.start + pasteText.length;
      _textController.value = TextEditingValue(
        text: newText,
        selection: TextSelection.collapsed(offset: newSelectionIndex),
      );
    } else {
      final newText = text + pasteText;
      _textController.value = TextEditingValue(
        text: newText,
        selection: TextSelection.collapsed(offset: newText.length),
      );
    }
  }

  Future<void> _pasteFromClipboard() async {
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      if (data?.text != null && data!.text!.isNotEmpty) {
        _insertText(data.text!);
      }
    } catch (_) {}
  }

  Future<void> _pickAttachment(FilePickerOption option) async {
    final ref = context.ref;
    // Clear any previous selection
    ref.redux(selectedSendingFilesProvider).dispatch(ClearSelectionAction());

    await ref.global.dispatchAsync(PickFileAction(option: option, context: context));

    final selected = ref.read(selectedSendingFilesProvider);
    if (selected.isNotEmpty) {
      ref.redux(selectedSendingFilesProvider).dispatch(ClearSelectionAction());
      await widget.onSendFiles(selected);
    }
  }

  void _showAttachmentMenu() {
    final options = FilePickerOption.getOptionsForPlatform()
        .where((opt) => opt != FilePickerOption.text) // Text is handled in the text field
        .toList();

    unawaited(
      showModalBottomSheet(
        context: context,
        backgroundColor: Theme.of(context).cardColorWithElevation,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (context) {
          return SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
              child: Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.spaceAround,
                children: options.map((opt) {
                  return InkWell(
                    onTap: () {
                      Navigator.of(context).pop();
                      unawaited(_pickAttachment(opt));
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 80,
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.primaryContainer,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(opt.icon, color: Theme.of(context).colorScheme.onPrimaryContainer, size: 24),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            opt.label,
                            style: const TextStyle(fontSize: 12),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDesktop = checkPlatform([TargetPlatform.windows, TargetPlatform.macOS, TargetPlatform.linux]);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: theme.cardColorWithElevation,
        border: Border(
          top: BorderSide(
            color: theme.dividerColor.withValues(alpha: 0.15),
            width: 1,
          ),
        ),
      ),
      child: SafeArea(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            IconButton(
              icon: Icon(Icons.add_circle_outline, color: theme.colorScheme.primary, size: 28),
              tooltip: t.general.add,
              onPressed: _showAttachmentMenu,
            ),
            const SizedBox(width: 4),
            Expanded(
              child: Actions(
                actions: {
                  PasteTextIntent: CallbackAction<PasteTextIntent>(
                    onInvoke: (intent) {
                      unawaited(_pasteFromClipboard());
                      return null;
                    },
                  ),
                },
                child: CallbackShortcuts(
                  bindings: {
                    if (isDesktop) ...{
                      const SingleActivator(LogicalKeyboardKey.enter): () {
                        unawaited(_submit());
                      },
                      const SingleActivator(LogicalKeyboardKey.keyV, control: true): () {
                        unawaited(_pasteFromClipboard());
                      },
                    },
                  },
                  child: TextField(
                    controller: _textController,
                    focusNode: _focusNode,
                    minLines: 1,
                    maxLines: 5,
                    textInputAction: isDesktop ? TextInputAction.none : TextInputAction.send,
                    onSubmitted: (_) => unawaited(_submit()),
                    decoration: InputDecoration(
                      hintText: isDesktop ? '输入消息 (Enter 发送, Shift+Enter 换行)' : '输入消息...',
                      hintStyle: TextStyle(fontSize: 14, color: theme.hintColor),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      isDense: true,
                      filled: true,
                      fillColor: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(22),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            IconButton.filled(
              icon: const Icon(Icons.send, size: 20),
              tooltip: t.sendTab.title,
              onPressed: _canSend ? () => unawaited(_submit()) : null,
              style: IconButton.styleFrom(
                backgroundColor: _canSend ? theme.colorScheme.primary : theme.disabledColor.withValues(alpha: 0.2),
                foregroundColor: _canSend ? theme.colorScheme.onPrimary : theme.disabledColor,
                padding: const EdgeInsets.all(10),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
