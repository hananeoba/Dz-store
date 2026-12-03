import '../entities/widget_snapshot.dart';

/// The widget on the phone's home screen. Implemented on the Android side.
abstract interface class HomeScreenWidget {
  Future<void> publish(WidgetSnapshot snapshot);
}

/// Buttons of the widget that open the app on a given screen.
/// Values: open, report, debts, stock, sale, scan.
abstract interface class LaunchActionSource {
  /// The button that started the app, if any. Returned once.
  Future<String?> initialAction();

  /// Buttons pressed while the app is already open.
  Stream<String> get actions;
}
