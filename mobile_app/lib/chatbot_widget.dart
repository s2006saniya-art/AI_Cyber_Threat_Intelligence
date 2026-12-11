import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class CyberIntelChatButton extends StatelessWidget {
  const CyberIntelChatButton({super.key});

  @override
  Widget build(BuildContext context) {
    return FloatingActionButton.extended(
      heroTag: 'cyberintel_chat_fab',
      onPressed: () => showDialog<void>(
        context: context,
        barrierDismissible: true,
        builder: (_) => const CyberIntelChatDialog(),
      ),
      backgroundColor: const Color(0xFF1E3A5F),
      foregroundColor: Colors.white,
      elevation: 5,
      icon: const Icon(Icons.auto_awesome_rounded),
      label: const Text(
        'CyberIntel AI',
        style: TextStyle(fontWeight: FontWeight.w600),
      ),
    );
  }
}

class CyberIntelChatDialog extends StatefulWidget {
  const CyberIntelChatDialog({super.key});

  @override
  State<CyberIntelChatDialog> createState() => _CyberIntelChatDialogState();
}

class _CyberIntelChatDialogState extends State<CyberIntelChatDialog> {
  static const String chatUrl = 'http://127.0.0.1:8000/api/chat';
  static const Color navy = Color(0xFF1E3A5F);
  static const Color page = Color(0xFFF3F6FB);
  static const Color ink = Color(0xFF172B45);
  static const Color muted = Color(0xFF71839B);

  final TextEditingController controller = TextEditingController();
  final ScrollController scrollController = ScrollController();

  final List<_ChatMessage> messages = [
    const _ChatMessage(
      'Hello! I am CyberIntel AI Assistant, the official AI assistant for our project.\n\nHow can I help you today? You can ask about our platform, dataset, machine learning model, or cybersecurity threats.',
      false,
    ),
  ];

  static const List<String> suggestions = [
    'Explain DDoS attack',
    'Which model and dataset do we use?',
    'Does our platform monitor live traffic?',
  ];

  bool sending = false;

  @override
  void dispose() {
    controller.dispose();
    scrollController.dispose();
    super.dispose();
  }

  String formatReply(String reply) {
    return reply
        .replaceAll(r'\\n', '\n')
        .replaceAll(r'\n', '\n')
        .replaceAll(r'\r\n', '\n')
        .replaceAll('\r\n', '\n')
        .trim();
  }

  Future<void> sendMessage([String? suggestedMessage]) async {
    final message = (suggestedMessage ?? controller.text).trim();
    if (message.isEmpty || sending) return;

    setState(() {
      messages.add(_ChatMessage(message, true));
      controller.clear();
      sending = true;
    });
    scrollToBottom();

    try {
      final response = await http
          .post(
            Uri.parse(chatUrl),
            headers: const {
              'Content-Type': 'application/json',
              'Accept': 'application/json',
            },
            body: jsonEncode({'message': message}),
          )
          .timeout(const Duration(seconds: 60));

      if (!mounted) return;

      dynamic data;
      try {
        data = jsonDecode(response.body);
      } catch (_) {
        data = null;
      }

      if (response.statusCode >= 200 &&
          response.statusCode < 300 &&
          data is Map &&
          data['reply'] != null) {
        setState(() {
          messages.add(_ChatMessage(formatReply(data['reply'].toString()), false));
        });
      } else {
        final detail = data is Map ? data['detail'] : null;
        setState(() {
          messages.add(_ChatMessage(
            detail?.toString() ??
                'The assistant could not process your request. Please try again.',
            false,
          ));
        });
      }
    } catch (e) {
      debugPrint('CYBERINTEL CHATBOT ERROR: $e');
      if (!mounted) return;

      final errorMessage = e.toString().contains('TimeoutException')
          ? 'The assistant is taking too long to respond. Please try again.'
          : 'Could not connect to the server. Please check that FastAPI is running.';
      setState(() {
        messages.add(_ChatMessage(errorMessage, false));
      });
    } finally {
      if (mounted) {
        setState(() => sending = false);
        scrollToBottom();
      }
    }
  }

  void scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scrollController.hasClients) {
        scrollController.animateTo(
          scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOut,
        );
      }
    });
  }

  TextSpan _inlineMarkdown(String text, TextStyle baseStyle) {
    final spans = <TextSpan>[];
    final expression = RegExp(r'(\*\*.+?\*\*|`[^`]+`)');
    var last = 0;
    for (final match in expression.allMatches(text)) {
      if (match.start > last) {
        spans.add(TextSpan(text: text.substring(last, match.start)));
      }
      final token = match.group(0)!;
      if (token.startsWith('**')) {
        spans.add(TextSpan(
          text: token.substring(2, token.length - 2),
          style: baseStyle.copyWith(fontWeight: FontWeight.w700),
        ));
      } else {
        spans.add(TextSpan(
          text: token.substring(1, token.length - 1),
          style: baseStyle.copyWith(
            fontFamily: 'monospace',
            backgroundColor: const Color(0xFFEAF0F7),
          ),
        ));
      }
      last = match.end;
    }
    if (last < text.length) spans.add(TextSpan(text: text.substring(last)));
    return TextSpan(style: baseStyle, children: spans);
  }

  Widget _formattedMessage(String text, bool isUser) {
    final baseStyle = TextStyle(
      color: isUser ? Colors.white : ink,
      fontSize: 13,
      height: 1.48,
    );
    final lines = text.split('\n');
    final children = <Widget>[];

    for (var i = 0; i < lines.length; i++) {
      final raw = lines[i].trimRight();
      if (raw.isEmpty) {
        children.add(const SizedBox(height: 7));
        continue;
      }

      final heading = raw.startsWith('### ')
          ? raw.substring(4)
          : raw.startsWith('## ')
              ? raw.substring(3)
              : raw.startsWith('# ')
                  ? raw.substring(2)
                  : null;
      final bullet = RegExp(r'^\s*[-•]\s+').hasMatch(raw);
      final numbered = RegExp(r'^\s*\d+[.)]\s+').hasMatch(raw);
      final content = heading ?? raw.replaceFirst(
        RegExp(r'^\s*(?:[-•]\s+|\d+[.)]\s+)'),
        '',
      );

      if (heading != null) {
        children.add(Padding(
          padding: const EdgeInsets.only(top: 5, bottom: 3),
          child: RichText(
            text: _inlineMarkdown(
              heading.replaceAll('**', ''),
              baseStyle.copyWith(fontWeight: FontWeight.w700, fontSize: 13.5),
            ),
          ),
        ));
      } else if (bullet || numbered) {
        children.add(Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 3),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(bullet ? '•  ' : '', style: baseStyle.copyWith(fontWeight: FontWeight.bold)),
              Expanded(child: RichText(text: _inlineMarkdown(content, baseStyle))),
            ],
          ),
        ));
      } else {
        children.add(RichText(text: _inlineMarkdown(raw, baseStyle)));
      }
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: children);
  }

  Widget _buildMessage(_ChatMessage item) {
    return Align(
      alignment: item.isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 330),
        child: Container(
          margin: const EdgeInsets.only(bottom: 11),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: item.isUser ? navy : Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(17),
              topRight: const Radius.circular(17),
              bottomLeft: Radius.circular(item.isUser ? 17 : 5),
              bottomRight: Radius.circular(item.isUser ? 5 : 17),
            ),
            border: item.isUser ? null : Border.all(color: const Color(0xFFE2EAF3)),
            boxShadow: item.isUser
                ? const []
                : [
                    BoxShadow(
                      color: navy.withValues(alpha: 0.045),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
          ),
          child: SelectableText.rich(
            TextSpan(children: [
              WidgetSpan(child: _formattedMessage(item.text, item.isUser)),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _buildSuggestions() {
    if (messages.length != 1 || sending) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
      child: Wrap(
        spacing: 7,
        runSpacing: 7,
        children: suggestions.map((suggestion) {
          return ActionChip(
            label: Text(suggestion, style: const TextStyle(fontSize: 11, color: navy)),
            backgroundColor: Colors.white,
            side: const BorderSide(color: Color(0xFFDCE6F1)),
            shape: const StadiumBorder(),
            onPressed: sending ? null : () => sendMessage(suggestion),
          );
        }).toList(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.of(context).size;
    final dialogWidth = screen.width < 520 ? screen.width - 24 : 460.0;
    final dialogHeight = screen.height < 650 ? screen.height * 0.82 : screen.height * 0.72;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 20),
      backgroundColor: Colors.transparent,
      elevation: 0,
      child: SizedBox(
        width: dialogWidth,
        height: dialogHeight,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: Material(
            color: page,
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
                  decoration: const BoxDecoration(
                    color: navy,
                    boxShadow: [
                      BoxShadow(color: Color(0x22000000), blurRadius: 8, offset: Offset(0, 2)),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: const Icon(Icons.shield_rounded, color: Colors.white, size: 23),
                      ),
                      const SizedBox(width: 11),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('CyberIntel AI Assistant', style: TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w700)),
                            SizedBox(height: 4),
                            Row(children: [
                              Icon(Icons.circle, color: Color(0xFF45D19A), size: 7),
                              SizedBox(width: 6),
                              Text('Cybersecurity help and project insights', style: TextStyle(color: Colors.white70, fontSize: 10.5)),
                            ]),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Close assistant',
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded, color: Colors.white, size: 22),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    controller: scrollController,
                    padding: const EdgeInsets.fromLTRB(14, 15, 14, 8),
                    itemCount: messages.length + (sending ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (sending && index == messages.length) {
                        return Align(
                          alignment: Alignment.centerLeft,
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
                            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                            child: const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: navy),
                            ),
                          ),
                        );
                      }
                      return _buildMessage(messages[index]);
                    },
                  ),
                ),
                _buildSuggestions(),
                Container(
                  padding: const EdgeInsets.fromLTRB(13, 10, 13, 13),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(top: BorderSide(color: Color(0xFFE2EAF3))),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: TextField(
                          controller: controller,
                          minLines: 1,
                          maxLines: 3,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => sendMessage(),
                          decoration: InputDecoration(
                            hintText: 'Ask about a cyber threat...',
                            hintStyle: const TextStyle(color: muted, fontSize: 13),
                            filled: true,
                            fillColor: page,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(15),
                              borderSide: const BorderSide(color: Color(0xFFE3EAF2)),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(15),
                              borderSide: const BorderSide(color: navy, width: 1.2),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        height: 46,
                        width: 46,
                        child: IconButton.filled(
                          onPressed: sending ? null : () => sendMessage(),
                          style: IconButton.styleFrom(backgroundColor: navy, foregroundColor: Colors.white),
                          icon: const Icon(Icons.arrow_upward_rounded, size: 22),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ChatMessage {
  final String text;
  final bool isUser;

  const _ChatMessage(this.text, this.isUser);
}
