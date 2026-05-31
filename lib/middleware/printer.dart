import 'package:anxeb_flutter/anxeb.dart' as Anxeb;
import 'application.dart';
import 'scope.dart';

class Printer {
  final Application application;

  Printer(this.application);

  Future init({Future Function(dynamic)? persistDevice, dynamic Function()? fetchDevice, int? autoDiesconnectDelay}) async {}

  void set({int? autoDiesconnectDelay}) {}

  Future send({required Scope scope, dynamic data, String? layout}) async {
    scope.alerts!.error(Anxeb.translate('anxeb.middleware.printer.error_connecting')).show();
  }

  Future<bool> isConnected() async => false;
}
