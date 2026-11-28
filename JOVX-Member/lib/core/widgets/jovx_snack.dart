import 'dart:async';

import 'package:flutter/material.dart';

/// Shows a message with the theme's snack bar styling. Messages appear one
/// after another, leave on their own and can be swiped away.
void showJovxSnack(BuildContext context, String message, {SnackBarAction? action}) =>
    showJovxMessage(ScaffoldMessenger.of(context), message, action: action);

/// [showJovxSnack] for callers that hold the messenger rather than a context.
void showJovxMessage(ScaffoldMessengerState messenger, String message, {SnackBarAction? action}) =>
    (_queues[messenger] ??= _MessageQueue(messenger)).add(_Message(message, action));

final Expando<_MessageQueue> _queues = Expando<_MessageQueue>('jovx.messages');

/// How long a message stays when nothing is waiting behind it.
const _plainDuration = Duration(seconds: 3);
const _actionDuration = Duration(seconds: 6);

/// The shortest time a message is readable before a waiting one replaces it.
const _plainMinimum = Duration(milliseconds: 1500);
const _actionMinimum = Duration(seconds: 4);

class _Message {
  const _Message(this.text, this.action);

  final String text;
  final SnackBarAction? action;
}

class _MessageQueue {
  _MessageQueue(this._messenger);

  final ScaffoldMessengerState _messenger;
  final List<_Message> _waiting = [];
  _Message? _current;
  ScaffoldFeatureController<SnackBar, SnackBarClosedReason>? _controller;
  final Stopwatch _shown = Stopwatch();
  Timer? _hurry;

  void add(_Message message) {
    if (!_messenger.mounted) return;
    // The same text twice in a row says nothing new.
    final last = _waiting.isEmpty ? _current : _waiting.last;
    if (last?.text == message.text) return;
    _waiting.add(message);
    if (_current == null) {
      _showNext();
    } else {
      _hurryCurrent();
    }
  }

  void _showNext() {
    _hurry?.cancel();
    _hurry = null;
    if (_waiting.isEmpty || !_messenger.mounted) {
      _current = null;
      _controller = null;
      return;
    }
    final message = _waiting.removeAt(0);
    _current = message;
    _shown
      ..reset()
      ..start();
    final controller = _messenger.showSnackBar(
      SnackBar(
        content: Text(message.text),
        action: message.action,
        duration: message.action == null ? _plainDuration : _actionDuration,
        // Without this a message with a button stays until the button is used.
        persist: false,
        dismissDirection: DismissDirection.horizontal,
      ),
    );
    _controller = controller;
    controller.closed.whenComplete(_showNext);
    if (_waiting.isNotEmpty) _hurryCurrent();
  }

  /// A message is waiting: close the current one once it has been readable.
  void _hurryCurrent() {
    final current = _current;
    if (current == null || _hurry != null) return;
    final minimum = current.action == null ? _plainMinimum : _actionMinimum;
    final left = minimum - _shown.elapsed;
    _hurry = Timer(left.isNegative ? Duration.zero : left, () {
      _hurry = null;
      if (_messenger.mounted && identical(_current, current)) _controller?.close();
    });
  }
}
