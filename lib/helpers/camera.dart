import 'dart:io';
import 'package:anxeb_flutter/middleware/action.dart';
import 'package:anxeb_flutter/middleware/application.dart';
import 'package:anxeb_flutter/screen/screen.dart';
import 'package:anxeb_flutter/widgets/actions/float.dart';
import 'package:anxeb_flutter/widgets/blocks/empty.dart';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_translate/flutter_translate.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import '../middleware/device.dart';
import 'preview.dart';

class CameraHelper extends ScreenWidget {
  final String? title;
  final bool? allowMainCamera;
  final Image? frameImage;
  final bool? initFaceCamera;
  final bool? fullImage;
  final bool? flash;
  final ResolutionPreset? resolution;
  final String? fileName;

  CameraHelper({
    this.title,
    this.allowMainCamera,
    this.initFaceCamera,
    this.frameImage,
    this.fullImage,
    this.flash,
    this.resolution,
    this.fileName,
  }) : super('anxeb_camera_helper', title: title);

  @override
  _CameraHelperState createState() => new _CameraHelperState();
}

class _CameraHelperState extends ScreenView<CameraHelper, Application> {
  CameraController? _camera;
  CameraDescription? _mainCamera;
  CameraDescription? _faceCamera;
  Future<void>? _initializeControllerFuture;
  bool _diabled = false;
  bool _initilized = false;

  @override
  Future init() async {
    availableCameras().then((cameras) {
      _mainCamera = cameras.length > 0 ? cameras.first : null;
      _faceCamera = cameras.length > 1 ? cameras[1] : null;

      if (widget.initFaceCamera == true) {
        _initCamera(_faceCamera);
      } else {
        _initCamera(_mainCamera);
      }
    });
  }

  @override
  void dispose() {
    _camera?.dispose();
    window!.overlay!.extendBodyFullScreen = false;
    window!.overlay!.apply();
    super.dispose();
  }

  @override
  void setup() {
    window!.overlay!.brightness = Brightness.dark;
    window!.overlay!.extendBodyFullScreen = true;
  }

  void _submit(File result) {
    pop(result: result);
  }

  void _debug(String text) {
    //print(text);
  }

  void _takePicture({bool? preview, bool? canRemove}) async {
    if (_noCamera || _diabled == true) {
      return;
    }

    setState(() {
      _diabled = true;
    });
    try {
      final _topOffset = 0.14577;
      final _reduceSize = 1000;

      await _initializeControllerFuture;
      final path = join((await getTemporaryDirectory()).path, '${widget.fileName ?? DateTime.now()}.jpg');

      _debug('TAKING PICTURE...');
      var xfile = await _camera!.takePicture();
      xfile.saveTo(path);

      _debug('NORMALIZING...');
      File original = File(xfile.path);

      var properties = await _getImageOptions(original);

      _debug('NORMALIZED');
      _debug(' WIDTH  ${properties.width}');
      _debug(' HEIGHT ${properties.height}');

      File reduced;
      if (widget.fullImage != true) {
        reduced = await _sampleImage(original, _reduceSize);
      } else {
        reduced = await _sampleImage(original, properties.width);
      }

      _debug('REFRESHING IMAGE PROPERTIES');
      properties = await _getImageOptions(reduced);

      _debug('REDUCED');
      _debug(' WIDTH  ${properties.width} vs $_reduceSize');
      _debug(' HEIGHT ${properties.height} vs $_reduceSize');

      var cropped;
      if (widget.fullImage != true) {
        bool $horizontal = properties.width > properties.height;
        int $width = properties.width;
        int $height = properties.height;
        double $t;
        double $l;
        double $size;

        if ($horizontal) {
          _debug('HORIZONTAL CALC');
          $size = $height * 0.9;
          $l = (properties.height / properties.width) * _topOffset;
          $t = ((properties.height - $size) / 2) / properties.height;
        } else {
          _debug('VERTICAL CALC');
          $size = $width * 0.9;
          $l = ((properties.width - $size) / 2) / properties.width;
          $t = (properties.width / properties.height) * _topOffset;
        }

        double $w = $size / properties.width;
        double $h = $size / properties.height;

        _debug('CROPPING RATIOS');
        _debug(' T ${$t}');
        _debug(' L ${$l}');
        _debug(' S ${$w} x ${$h}');

        cropped = await _cropImage(
          reduced,
          Rect.fromLTWH($l, $t, $w, $h),
        );

        properties = await _getImageOptions(cropped);

        _debug('CROPPED');
        _debug(' WIDTH  ${properties.width}');
        _debug(' HEIGHT ${properties.height}');
        _debug(' SIZE   ${(cropped.readAsBytesSync().length / 1024).round()}KB');
      }

      File $finalFile = cropped ?? reduced ?? original;

      $finalFile = await $finalFile.copy(path);

      if (preview == true) {
        var previewImage = Image.file($finalFile).image;
        setState(() {
          _diabled = false;
        });

        var result = await push(ImagePreviewHelper(
          title: title,
          image: previewImage,
          fullImage: widget.fullImage,
          canRemove: canRemove,
          fromCamera: true,
        ));

        if (result == true) {
          _submit($finalFile);
        }
      } else {
        await scope!.idle();
        setState(() {
          _diabled = false;
        });
        _submit($finalFile);
      }
    } catch (err) {
      await scope!.dialogs!.error(err).show();
      setState(() {
        _diabled = false;
      });
    }
  }

  void _swapCameras() {
    if (_faceCamera != null && !_noCamera) {
      if (_camera!.description == _mainCamera) {
        _initCamera(_faceCamera);
      } else {
        _initCamera(_mainCamera);
      }
    }
  }

  void _initCamera(CameraDescription? camera) {
    if (camera != null) {
      _camera = CameraController(
        camera,
        widget.resolution ?? ResolutionPreset.high,
        enableAudio: false,
      );
      _initializeControllerFuture = _camera!.initialize();
      _initializeControllerFuture!.then((value) {
        setState(() {});
      });
    }
  }

  @override
  void prebuild() {}

  @override
  Widget content() {
    if (_initializeControllerFuture == null) {
      return EmptyBlock(
        scope: scope,
        message: translate('anxeb.helpers.camera.empty_block.no_camera'), //TR 'Sin Cámara',
        icon: Icons.error_outline,
      );
    }
    return FutureBuilder<void>(
      future: _initializeControllerFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.done) {
          if (!_camera!.value.isInitialized) {
            return EmptyBlock(
              scope: scope,
              message: translate('anxeb.helpers.camera.empty_block.no_camera'), //TR 'Sin Cámara',
              icon: Icons.error_outline,
            );
          }

          if (_initilized == false) {
            _initilized = true;
            Future.delayed(new Duration(milliseconds: 50), () {
              setState(() {});
            });
          }

          if (widget.fullImage == true) {
            return Container(
              color: scope!.application!.settings!.colors!.navigation,
              child: Center(
                child: AspectRatio(
                  aspectRatio: 1 / _camera!.value.aspectRatio,
                  child: CameraPreview(_camera!),
                ),
              ),
            );
          }
          return Stack(
            children: <Widget>[
              Container(
                width: window!.size.width,
                child: ClipRect(
                  child: OverflowBox(
                    alignment: Alignment.topCenter,
                    child: FittedBox(
                      alignment: Alignment.topCenter,
                      fit: BoxFit.fitWidth,
                      child: Container(
                        width: window!.size.width,
                        height: window!.size.width * _camera!.value.aspectRatio,
                        child: CameraPreview(
                          _camera!,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Container(
                width: window!.size.width,
                padding: EdgeInsets.only(top: 0),
                child: widget.frameImage ??
                    Image.asset(
                      'assets/images/common/camera-frame.png',
                      fit: BoxFit.cover,
                      alignment: Alignment.topCenter,
                    ),
              ),
            ],
          );
        } else {
          return Center(child: CircularProgressIndicator());
        }
      },
    );
  }

  @override
  ScreenAction action() {
    return ScreenAction(
      scope: scope,
      icon: () => Icons.camera_alt,
      color: () => scope!.application!.settings!.colors!.secudary,
      onPressed: () => {
        _takePicture(
          preview: widget.fullImage == true,
          canRemove: widget.fullImage == true,
        )
      },
      alternates: [
        AltAction(
          color: () => scope!.application!.settings!.colors!.secudary,
          icon: () => (Device.isAndroid ? Icons.arrow_back : Icons.chevron_left),
          onPressed: () => dismiss(),
        ),
        AltAction(
          color: () => scope!.application!.settings!.colors!.secudary,
          icon: () => _mainCameraActive ? Icons.camera_rear : Icons.camera_front,
          onPressed: _swapCameras,
          isDisabled: () => _noCamera,
          isVisible: () => _mainCameraAvailable == true,
        ),
        AltAction(
          color: () => scope!.application!.settings!.colors!.secudary,
          icon: () => Icons.image,
          onPressed: () => _takePicture(preview: true),
          isVisible: () => widget.fullImage != true,
          isDisabled: () => _noCamera || _diabled == true,
        ),
      ],
      isDisabled: () => _noCamera,
    );
  }

  bool get _noCamera => _camera == null || _camera!.value == null || _camera!.value.isInitialized != true;

  bool get _mainCameraAvailable => _mainCamera != null && widget.allowMainCamera == true;

  bool get _mainCameraActive => _camera?.description == _mainCamera;
}

class _ImageProps {
  final int width;
  final int height;

  _ImageProps(this.width, this.height);
}

// Image processing helpers backed by the pure-Dart `image` package, replacing
// the discontinued `image_crop` plugin. Coordinates for [_cropImage] are
// relative (0..1), matching the old ImageCrop.cropImage contract.
Future<_ImageProps> _getImageOptions(File file) async {
  final decoded = img.decodeImage(await file.readAsBytes());
  if (decoded == null) {
    throw Exception('Unable to decode image: ${file.path}');
  }
  return _ImageProps(decoded.width, decoded.height);
}

Future<File> _sampleImage(File file, int preferredSize) async {
  var decoded = img.decodeImage(await file.readAsBytes());
  if (decoded == null) {
    throw Exception('Unable to decode image: ${file.path}');
  }
  decoded = img.bakeOrientation(decoded);

  img.Image output;
  if (decoded.width >= decoded.height) {
    output = decoded.width > preferredSize ? img.copyResize(decoded, width: preferredSize) : decoded;
  } else {
    output = decoded.height > preferredSize ? img.copyResize(decoded, height: preferredSize) : decoded;
  }

  final out = File('${file.path}.sampled.jpg');
  await out.writeAsBytes(img.encodeJpg(output));
  return out;
}

Future<File> _cropImage(File file, Rect area) async {
  final decoded = img.decodeImage(await file.readAsBytes());
  if (decoded == null) {
    throw Exception('Unable to decode image: ${file.path}');
  }

  final x = (area.left * decoded.width).round().clamp(0, decoded.width);
  final y = (area.top * decoded.height).round().clamp(0, decoded.height);
  final width = (area.width * decoded.width).round().clamp(0, decoded.width - x);
  final height = (area.height * decoded.height).round().clamp(0, decoded.height - y);

  final output = img.copyCrop(decoded, x: x, y: y, width: width, height: height);
  final out = File('${file.path}.cropped.jpg');
  await out.writeAsBytes(img.encodeJpg(output));
  return out;
}
