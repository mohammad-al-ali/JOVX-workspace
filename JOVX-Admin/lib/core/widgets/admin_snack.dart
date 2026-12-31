import 'dart:async';

import 'package:flutter/material.dart';

import '../theme/admin_tokens.dart';

/// Shows a message at the top of the screen, with the theme's snack bar colours.
///
/// The newest message takes the top place and the earlier ones move down,
/// each a little narrower. A message leaves after [adminMessageDuration], or
/// [adminActionMessageDuration] when it has a button, unless it is swiped away
/// first.
void showAdminSnack(BuildContext context, String message, {bool error = false, SnackBarAction? action}) {
  final overlay = Overlay.maybeOf(context, rootOverlay: true);
  if (overlay == null) return;
  showAdminMessage(overlay, message, error: error, action: action, textDirection: Directionality.maybeOf(context));
}

/// [showAdminSnack] for callers that hold the app's overlay rather than a context.
void showAdminMessage(
  OverlayState overlay,
  String message, {
  bool error = false,
  SnackBarAction? action,
  TextDirection? textDirection,
}) =>
    (_stacks[overlay] ??= _MessageStack(overlay)).add(message, error, action, textDirection);

const adminMessageDuration = Duration(seconds: 3);

/// Longer, so there is time to use the button.
const adminActionMessageDuration = Duration(seconds: 6);

/// How much narrower, on each side, every step down the stack is.
const _narrowing = 14.0;

/// Past this many steps down the width stays, so the text stays readable.
const _narrowestStep = 4;
const _motion = Duration(milliseconds: 240);

final Expando<_MessageStack> _stacks = Expando<_MessageStack>('admin.messages');

class _Message {
  _Message(this.text, this.error, this.action, this.textDirection);

  final String text;

  /// Shown in the danger colour.
  final bool error;
  final SnackBarAction? action;
  final TextDirection? textDirection;
  final Key key = UniqueKey();

  /// Counts repeats of the same text, so its time on screen starts again.
  int repeats = 0;
}

/// The messages of one overlay, newest first.
class _MessageStack extends ChangeNotifier {
  _MessageStack(this._overlay);

  final OverlayState _overlay;
  final List<_Message> messages = [];
  OverlayEntry? _entry;

  void add(String text, bool error, SnackBarAction? action, TextDirection? textDirection) {
    if (!_overlay.mounted) return;
    if (messages.isNotEmpty && messages.first.text == text) {
      // The same text again says nothing new: keep one and restart its time.
      messages.first.repeats++;
    } else {
      messages.insert(0, _Message(text, error, action, textDirection));
    }
    if (_entry == null) {
      _entry = OverlayEntry(builder: (_) => _MessageStackView(this));
      _overlay.insert(_entry!);
    }
    notifyListeners();
  }

  void remove(_Message message) {
    if (!messages.remove(message)) return;
    if (messages.isEmpty) {
      _entry?.remove();
      _entry?.dispose();
      _entry = null;
    }
    notifyListeners();
  }
}

class _MessageStackView extends StatelessWidget {
  const _MessageStackView(this.stack);

  final _MessageStack stack;

  @override
  Widget build(BuildContext context) => Positioned(
        top: 0,
        left: 0,
        right: 0,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: ListenableBuilder(
              listenable: stack,
              builder: (context, _) => Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (final (index, message) in stack.messages.indexed)
                    _MessageCard(
                      key: message.key,
                      message: message,
                      repeats: message.repeats,
                      depth: index,
                      onGone: () => stack.remove(message),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
}

class _MessageCard extends StatefulWidget {
  const _MessageCard({
    super.key,
    required this.message,
    required this.repeats,
    required this.depth,
    required this.onGone,
  });

  final _Message message;
  final int repeats;

  /// 0 for the newest message at the top.
  final int depth;
  final VoidCallback onGone;

  @override
  State<_MessageCard> createState() => _MessageCardState();
}

class _MessageCardState extends State<_MessageCard> with SingleTickerProviderStateMixin {
  late final AnimationController _presence = AnimationController(vsync: this, duration: _motion)..forward();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void didUpdateWidget(covariant _MessageCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.repeats != widget.repeats) {
      _presence.forward();
      _startTimer();
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer(widget.message.action == null ? adminMessageDuration : adminActionMessageDuration, _leave);
  }

  Future<void> _leave() async {
    if (!mounted) return;
    await _presence.reverse().orCancel.catchError((_) {});
    // A repeat while leaving brings the message back.
    if (mounted && _presence.isDismissed) widget.onGone();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _presence.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final style = theme.snackBarTheme;
    final action = widget.message.action;
    final shape = CurvedAnimation(parent: _presence, curve: Curves.easeOutCubic);
    final side = 12 + (widget.depth < _narrowestStep ? widget.depth : _narrowestStep) * _narrowing;
    return SizeTransition(
      sizeFactor: shape,
      alignment: Alignment.bottomCenter,
      child: FadeTransition(
        opacity: shape,
        child: AnimatedPadding(
          duration: _motion,
          curve: Curves.easeOutCubic,
          padding: EdgeInsets.fromLTRB(side, 0, side, 8),
          child: Dismissible(
            key: ValueKey(widget.message),
            onDismissed: (_) => widget.onGone(),
            child: Directionality(
              textDirection: widget.message.textDirection ?? Directionality.of(context),
              child: Semantics(
                container: true,
                liveRegion: true,
                child: Material(
                  color: widget.message.error ? AdminPalette.danger : style.backgroundColor ?? theme.colorScheme.inverseSurface,
                  elevation: 6,
                  borderRadius: BorderRadius.circular(AdminRadius.small),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(16, 6, 8, 6),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 40),
                      child: Row(
                        children: [
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              child: Text(
                                widget.message.text,
                                style: style.contentTextStyle ??
                                    TextStyle(color: theme.colorScheme.onInverseSurface),
                              ),
                            ),
                          ),
                          if (action != null)
                            TextButton(
                              style: TextButton.styleFrom(
                                foregroundColor:
                                    style.actionTextColor ?? theme.colorScheme.inversePrimary,
                              ),
                              onPressed: () {
                                action.onPressed();
                                widget.onGone();
                              },
                              child: Text(action.label),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
