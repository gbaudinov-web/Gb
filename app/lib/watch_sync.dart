import 'dart:async';

import 'package:flutter/services.dart';

import 'progress.dart';

/// Синхронизация выученных слов с Apple Watch.
///
/// На iPhone канал обслуживает AppDelegate.swift (WatchConnectivity).
/// На Android и в браузере часов нет — вызовы тихо ничего не делают.
class WatchSync {
  WatchSync(this.progress, {MethodChannel? channel})
    : _channel = channel ?? const MethodChannel('slovar500/watch');

  final Progress progress;
  final MethodChannel _channel;
  Timer? _debounce;
  String? _lastSent;
  bool _available = true;

  Future<void> start() async {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'fromWatch' && call.arguments is String) {
        progress.merge(call.arguments as String);
      }
    });
    // Что часы прислали, пока приложение было закрыто.
    final pending = await _call<String>('pull');
    if (pending != null && pending.isNotEmpty) progress.merge(pending);
    progress.addListener(_schedulePush);
    _push();
  }

  void dispose() {
    _debounce?.cancel();
    progress.removeListener(_schedulePush);
  }

  // Несколько отметок подряд отправляем одним пакетом.
  void _schedulePush() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 800), _push);
  }

  void _push() {
    final json = progress.toJson();
    if (json == _lastSent) return;
    _lastSent = json;
    _call<void>('push', json);
  }

  Future<T?> _call<T>(String method, [Object? args]) async {
    if (!_available) return null;
    try {
      return await _channel.invokeMethod<T>(method, args);
    } on MissingPluginException {
      _available = false; // не iPhone
      return null;
    } on PlatformException {
      return null; // часы не подключены — отправим позже
    }
  }
}
