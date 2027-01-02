import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../domain/shared_idea.dart';

/// Opens a new meal idea with the link shared from another app (Android only;
/// the channel is silent elsewhere).
class ShareReceiver {
  ShareReceiver(this.router);
  final GoRouter router;

  static const _channel = MethodChannel('crumb_trail/share');

  Future<void> start() async {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'sharedText' && call.arguments is String) {
        _open(call.arguments as String);
      }
    });
    try {
      final text = await _channel.invokeMethod<String>('takeSharedText');
      if (text != null) _open(text);
    } on MissingPluginException {
      // Not on Android.
    }
  }

  void _open(String text) =>
      router.push('/ideas/new', extra: SharedIdea.parse(text));
}
