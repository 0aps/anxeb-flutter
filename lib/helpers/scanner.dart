import 'package:anxeb_flutter/middleware/action.dart';
import 'package:anxeb_flutter/middleware/application.dart';
import 'package:anxeb_flutter/screen/screen.dart';
import 'package:anxeb_flutter/parts/headers/actions.dart';
import 'package:anxeb_flutter/widgets/actions/float.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:flutter_translate/flutter_translate.dart';

class ScannerHelper extends ScreenWidget {
  final String? title;
  final bool? autoflash;

  ScannerHelper({
    this.title,
    this.autoflash,
  }) : super('anxeb_scanner_helper', title: title);

  @override
  _ScannerHelperState createState() => new _ScannerHelperState();
}

class _ScannerHelperState extends ScreenView<ScannerHelper, Application> {
  MobileScannerController? _scannerController;
  bool? _flashOn;
  bool _handled = false;

  @override
  Future init() async {
    _flashOn = widget.autoflash == true;
    _scannerController = MobileScannerController(
      torchEnabled: _flashOn == true,
    );
  }

  void _toggleFlash() {
    _scannerController?.toggleTorch();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_handled) {
      return;
    }
    final code = capture.barcodes.isNotEmpty ? capture.barcodes.first.rawValue : null;
    if (code != null) {
      _handled = true;
      pop(result: code, force: true);
    }
  }

  @override
  void dispose() {
    _scannerController?.dispose();
    super.dispose();
  }

  @override
  void setup() {
    window!.overlay!.brightness = Brightness.dark;
    window!.overlay!.extendBodyFullScreen = false;
  }

  @override
  void prebuild() {}

  @override
  ActionsHeader header() {
    return ActionsHeader(
      title: () => Text(widget.title ?? translate('anxeb.helpers.scanner.default_title')), //TR Enfoque el Código
      scope: scope,
    );
  }

  @override
  Widget content() {
    return Container(
      color: scope!.application!.settings!.colors!.navigation,
      child: Center(
        child: MobileScanner(
          controller: _scannerController,
          onDetect: _onDetect,
        ),
      ),
    );
  }

  @override
  ScreenAction action() {
    return ScreenAction(
      scope: scope,
      icon: () => _flashOn == true ? Icons.lightbulb : Icons.lightbulb_outline,
      color: () => scope!.application!.settings!.colors!.secudary,
      onPressed: () {
        rasterize(() {
          _flashOn = _flashOn != true;
        });
        _toggleFlash();
      },
      alternates: [
        AltAction(
          color: () => scope!.application!.settings!.colors!.secudary,
          icon: () => Icons.clear,
          onPressed: () => dismiss(),
        ),
      ],
    );
  }
}
