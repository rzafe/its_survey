import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gap/gap.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';

import '../../bloc/common/_common.dart';
import '../../utilities/_utils.dart';
import '../widgets/appbar/app_bar_widget.dart';
import '../widgets/custom_text.dart';

class FaceDetectionScreen extends StatefulWidget {
  const FaceDetectionScreen({
    super.key,
    this.cameras,
    required this.transactionType,
    required this.redirection,
  });

  final List<CameraDescription>? cameras;
  final String transactionType;
  final String redirection;

  @override
  State<FaceDetectionScreen> createState() => _FaceDetectionScreenState();
}

class _FaceDetectionScreenState extends State<FaceDetectionScreen> {
  final FaceDetector faceDetector = FaceDetector(
      options: FaceDetectorOptions(
        enableContours: true,
        enableClassification: true,
        minFaceSize: 0.3,
        performanceMode: FaceDetectorMode.accurate,
    ),
  );

  CameraController? cameraController;
  bool isCameraInitialized = false;
  bool isCaptureButton = false;
  bool isDetecting = false;
  bool isFrontCamera = true;
  List<String> challengeActions = ['smile', 'blink'];
  int currentActionIndex = 0;
  bool waitingForNeutral = false;

  double? smilingProbability;
  double? leftEyeOpenProbability;
  double? rightEyeOpenProbability;
  double? headEulerAngleY;

  @override
  void initState() {
    super.initState();
    initializeCamera();
    challengeActions.shuffle();
    setState(() {
      isCaptureButton = true;
    });
  }

  Future<void> initializeCamera() async {
    try {
      final cameras = await availableCameras();
      final frontCamera = cameras.firstWhere((camera) => camera.lensDirection == CameraLensDirection.front);

      /// Dispose existing controller if any
      await cameraController?.dispose();

      cameraController = CameraController(frontCamera, ResolutionPreset.medium, enableAudio: false);

      /// Initialize only if widget is still mounted
      if (!mounted) return;

      await cameraController?.initialize();

      if (mounted && cameraController?.value.isInitialized == true) {
        setState(() {
          isCameraInitialized = true;
        });
        startFaceDetection();
      }
    } catch (e) {
      debugPrint("Camera initialization failed: $e");
    }
  }

  void startFaceDetection() {
    if (isCameraInitialized && cameraController != null) {
      cameraController!.startImageStream((CameraImage image) {
        if (!isDetecting) {
          isDetecting = true;
          if (Platform.isIOS) {
            detectFacesIOS(image).then((_) {
              isDetecting = false;
            });
          } else {
            detectFaces(image).then((_) {
              isDetecting = false;
            });
          }
        }
      });
    }
  }

  Future<void> detectFaces(CameraImage image) async {
    try {
      final WriteBuffer allBytes = WriteBuffer();
      for (Plane plane in image.planes) {
        allBytes.putUint8List(plane.bytes);
      }
      final bytes = allBytes.done().buffer.asUint8List();

      final inputImage = InputImage.fromBytes(
        bytes: bytes,
        metadata: InputImageMetadata(
          size: Size(image.width.toDouble(), image.height.toDouble()),
          rotation: InputImageRotation.rotation270deg,
          format: InputImageFormat.nv21,
          bytesPerRow: image.planes[0].bytesPerRow,
        ),
      );

      final faces = await faceDetector.processImage(inputImage);

      if (!mounted) return;

      if (faces.isNotEmpty) {
        final face = faces.first;
        setState(() {
          smilingProbability = face.smilingProbability;
          leftEyeOpenProbability = face.leftEyeOpenProbability;
          rightEyeOpenProbability = face.rightEyeOpenProbability;
          headEulerAngleY = face.headEulerAngleY;
        });
        checkChallenge(face);
      }
    } catch (e) {
      debugPrint('Error in face detection: $e');
    }
  }

  Future<void> detectFacesIOS(CameraImage image) async {
    try {
      final WriteBuffer allBytes = WriteBuffer();
      for (Plane plane in image.planes) {
        allBytes.putUint8List(plane.bytes);
      }
      final bytes = allBytes.done().buffer.asUint8List();

      final inputImage = InputImage.fromBytes(
        bytes: bytes,
        metadata: InputImageMetadata(
          size: Size(image.width.toDouble(), image.height.toDouble()),
          rotation: _rotationFromCamera(),
          format: Platform.isIOS ? InputImageFormat.bgra8888 : InputImageFormat.nv21,
          bytesPerRow: image.planes[0].bytesPerRow,
        ),
      );

      final faces = await faceDetector.processImage(inputImage);

      if (!mounted) return;

      if (faces.isNotEmpty) {
        final face = faces.first;
        setState(() {
          smilingProbability = face.smilingProbability;
          leftEyeOpenProbability = face.leftEyeOpenProbability;
          rightEyeOpenProbability = face.rightEyeOpenProbability;
          headEulerAngleY = face.headEulerAngleY;
        });
        checkChallenge(face);
      }
    } catch (e) {
      debugPrint('Face detection error: $e');
    }
  }

  InputImageRotation _rotationFromCamera() {
    final int rotation = cameraController?.description.sensorOrientation ?? 0;

    switch (rotation) {
      case 90:
        return InputImageRotation.rotation90deg;
      case 180:
        return InputImageRotation.rotation180deg;
      case 270:
        return InputImageRotation.rotation270deg;
      default:
        return InputImageRotation.rotation0deg;
    }
  }

  void checkChallenge(Face face) async {
    if (waitingForNeutral) {
      if (isNeutralPosition(face)) {
        waitingForNeutral = false;
      } else {
        return;
      }
    }

    String currentAction = challengeActions[currentActionIndex];
    bool actionCompleted = false;

    switch (currentAction) {
      case 'smile':
        actionCompleted = face.smilingProbability != null && face.smilingProbability! > 0.7;
        break;
      case 'blink':
        actionCompleted = (face.leftEyeOpenProbability != null && face.leftEyeOpenProbability! < 0.5) ||
            (face.rightEyeOpenProbability != null && face.rightEyeOpenProbability! < 0.5);
        break;
    }

    if (actionCompleted) {
      currentActionIndex++;
      if (currentActionIndex >= challengeActions.length) {
        currentActionIndex = 0;
        if (mounted) {
          _proceedToNextPage();
        }
      } else {
        waitingForNeutral = true;
      }
    }
  }

  bool isNeutralPosition(Face face) {
    return (face.smilingProbability == null || face.smilingProbability! < 0.5) &&
        (face.leftEyeOpenProbability == null || face.leftEyeOpenProbability! > 0.7) &&
        (face.rightEyeOpenProbability == null || face.rightEyeOpenProbability! > 0.7) &&
        (face.headEulerAngleY == null || (face.headEulerAngleY! > -10 && face.headEulerAngleY! < 10));
  }

  String getActionDescription(String action) {
    switch (action) {
      case 'smile':
        return 'smile';
      case 'blink':
        return 'blink';
      default:
        return '';
    }
  }

  void _proceedToNextPage() async {
    printDebug('Proceeding to the next page...');
    setState(() {
      isCaptureButton = true;
    });
  }

  Future<void> finishCapture({
    required BuildContext context,
    required File capturedImagePath,
  }) async {
    final imagePath = capturedImagePath.path;

    /// Map transaction type to form widget
    final forms = {
      // 'Health Survey': HealthFormView(
      //   gender: widget.transactionType,
      //   capture: imagePath,
      // ),
    };
    if (cameraController != null) {
      if (cameraController!.value.isStreamingImages) {
        await cameraController!.stopImageStream();
      }
      await cameraController!.dispose();
    }
    final form = forms[widget.redirection];
    if (form != null) {
      routes.pushNav(context, widget: form);
    }

    context.read<LoadingCubit>().emitSetValue(false);
  }

  @override
  void dispose() {
    if (cameraController != null) {
      if (cameraController!.value.isStreamingImages) {
        cameraController!.stopImageStream();
      }
      cameraController!.dispose();
    }

    faceDetector.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (cameraController == null || !cameraController!.value.isInitialized) {
      return PopScope(
        canPop: false,
        onPopInvokedWithResult: (bool didPop, result) async {
          if (didPop) return;
        },
        child: Scaffold(
          backgroundColor: Colors.white,
          body: Center(
            child: Image.asset(
              Assets.transparentLogo,
              fit: BoxFit.contain,
              width: width(context) * .45,
              height: height(context) * .45,
            ),
          ),
        ),
      );
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (bool didPop, result) async {
        if (didPop) return;
      },
      child: Scaffold(
        backgroundColor: primaryColor,
        appBar: appBarWidget(
          context,
          title: 'Face Liveliness',
          textColor: Colors.white,
          iconColor: Colors.white,
        ),
        body: SafeArea(
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: ClipRRect(
                  borderRadius: const BorderRadius.all(Radius.circular(25)),
                  child: CameraPreview(cameraController!),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: ClipRRect(
                  borderRadius: const BorderRadius.all(Radius.circular(25)),
                  child: CustomPaint(painter: HeadMaskPainter(), child: Container()),
                ),
              ),
              Align(
                alignment: Alignment.bottomCenter,
                child: Container(
                  width: width(context),
                  height: 200,
                  padding: const EdgeInsets.all(9),
                  margin: const EdgeInsets.only(bottom: 10, left: 8, right: 8),
                  decoration: const BoxDecoration(
                    // color: Colors.black54,
                    borderRadius: BorderRadius.only(bottomLeft: Radius.circular(25), bottomRight: Radius.circular(25)),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              IconButton(
                                icon: Icon(
                                  isFrontCamera ? Icons.camera_rear : Icons.camera_front,
                                  color: Colors.white,
                                  size: 35,
                                ),
                                onPressed: switchCamera,
                              ),

                              IconButton(
                                onPressed: () async {
                                  try {
                                    await faceDetector.close();
                                    await cameraController?.stopImageStream();
                                    context.read<LoadingCubit>().emitSetValue(true);
                                    cameraController!.setFlashMode(FlashMode.off);

                                    final XFile imageFile = await cameraController!.takePicture();

                                    final compressedImage = await FlutterImageCompress.compressAndGetFile(imageFile.path, '${imageFile.path}_compressed.jpg', quality: 70, minWidth: 1280);

                                    await finishCapture(context: context, capturedImagePath: File(compressedImage?.path ?? imageFile.path));

                                    printDebug('Captured image path: ${compressedImage?.path ?? imageFile.path}');
                                  } catch (e) {
                                    printDebug('Error proceeding to next page: $e');
                                  }
                                },
                                icon: Icon(Icons.camera, size: 70, color: Colors.white),
                              ),
                              IconButton(
                                icon: Icon(
                                  isFrontCamera ? Icons.camera_rear : Icons.camera_front,
                                  color: Colors.transparent,
                                  size: 35,
                                ),
                                onPressed: null,
                              ),
                            ],
                          ),
                          const Gap(20),
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              CustomText(
                                title: 'Please take a picture to verify your identity.',
                                textColor: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ],
                      ),
                      // : Column(
                      //     mainAxisAlignment: MainAxisAlignment.center,
                      //     children: [
                      //       Text(
                      //         'Please ${getActionDescription(challengeActions[currentActionIndex])}',
                      //         style: GoogleFonts.poppins(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                      //         textAlign: TextAlign.center,
                      //       ),
                      //       const SizedBox(height: 8),
                      //       Text(
                      //         'Step ${currentActionIndex + 1} of ${challengeActions.length}',
                      //         style: GoogleFonts.poppins(color: Colors.white, fontSize: 16),
                      //         textAlign: TextAlign.center,
                      //       ),
                      //     ],
                      //   ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> switchCamera() async {
    if (cameraController == null) return;

    try {
      isFrontCamera = !isFrontCamera;

      /// Stop current camera
      await cameraController!.stopImageStream();
      await cameraController!.dispose();

      final cameras = await availableCameras();

      CameraDescription selectedCamera = cameras.firstWhere((camera) => camera.lensDirection == (isFrontCamera ? CameraLensDirection.front : CameraLensDirection.back), orElse: () => cameras.first);

      cameraController = CameraController(selectedCamera, ResolutionPreset.medium, enableAudio: false);

      await cameraController!.initialize();

      if (mounted) {
        setState(() {});
        startFaceDetection();
      }
    } catch (e) {
      debugPrint('Error switching camera: $e');
    }
  }
}

/// Custom painter for head mask -----------------------------------------------
class HeadMaskPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.black.withValues(alpha: 0.5)
      ..style = PaintingStyle.fill;

    final center = Offset(size.width / 2, size.height / 3);
    final radius = size.width * 0.4;

    final path = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height))
      ..addOval(Rect.fromCircle(center: center, radius: radius))
      ..fillType = PathFillType.evenOdd;

    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) {
    return false;
  }
}
