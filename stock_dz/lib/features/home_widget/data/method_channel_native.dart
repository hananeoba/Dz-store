import 'dart:async';

import 'package:flutter/services.dart';

import '../../../core/domain/money_formatter.dart';
import '../domain/entities/widget_snapshot.dart';
import '../domain/repositories/home_screen_widget.dart';

/// Talks to the Android MainActivity (see branding/android/kotlin).
/// On any other platform, or in tests, every call quietly does nothing.
final class MethodChannelNative implements HomeScreenWidget, LaunchActionSource {
  MethodChannelNative() {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'action' && call.arguments is String) {
        _actions.add(call.arguments as String);
      }
    });
  }

  static const _channel = MethodChannel('stockdz/native');
  static const _money = MoneyFormatter();

  final _actions = StreamController<String>.broadcast();

  @override
  Stream<String> get actions => _actions.stream;

  @override
  Future<String?> initialAction() async {
    try {
      return await _channel.invokeMethod<String>('initialAction');
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  @override
  Future<void> publish(WidgetSnapshot snapshot) async {
    try {
      await _channel.invokeMethod<void>('updateWidget', <String, String>{
        'shop': snapshot.shopName,
        'sales': _money.format(snapshot.salesToday),
        'profit': _money.format(snapshot.profitToday),
        'debt': _money.format(snapshot.totalDebt),
        'lowStock': '${snapshot.lowStockCount}',
      });
    } on PlatformException {
      // No widget support: ignore.
    } on MissingPluginException {
      // Not on Android: ignore.
    }
  }
}
