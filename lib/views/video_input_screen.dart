import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:camera/camera.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:flutter_tts/flutter_tts.dart';

import '../ controllers/form_controller.dart';

class VideoInputScreen extends StatefulWidget {
  final String? fieldName; // Make fieldName nullable

  // Update constructor accordingly
  const VideoInputScreen({Key? key, this.fieldName}) : super(key: key);

  @override
  State<VideoInputScreen> createState() => _VideoInputScreenState();
}

class _VideoInputScreenState extends State<VideoInputScreen> {
  CameraController? cameraController;
  List<CameraDescription>? cameras;
  final FormController formController = Get.find<FormController>();
  String _currentLocaleId = '';

  final RxBool _isCameraInitialized = false.obs;
  final RxBool _hasCameraPermission = false.obs;
  final RxBool _isSpeechEnabled = false.obs;
  final RxBool _isListening = false.obs;
  final RxString _recognizedText = ''.obs;
  final RxDouble _confidenceLevel = 0.0.obs;

  final RxString _cameraErrorMessage = ''.obs; // To display specific camera errors

  late stt.SpeechToText _speech;
  late FlutterTts _flutterTts;
  final TextEditingController _videoTextController = TextEditingController();

  // New: RxString for selected field if launched without a specific fieldName
  late RxString _selectedFormField;

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
    _flutterTts = FlutterTts();
    _initializeTts();
    _checkPermissionsAndInitializeCamera();
    _initSpeechState();

    // Initialize _selectedFormField
    if (widget.fieldName != null) {
      _selectedFormField = widget.fieldName!.obs; // Use provided field if available
    } else {
      // Default to 'name' or first available field if none provided
      _selectedFormField = formController.defaultQuestions.keys.first.obs;
    }
  }

  void _initializeTts() {
    _flutterTts.setLanguage("en-US");
    _flutterTts.setSpeechRate(0.5);
    _flutterTts.setVolume(1.0);
    _flutterTts.setPitch(1.0);
  }

  // Requests both Camera and Microphone permissions
  Future<void> _checkPermissionsAndInitializeCamera() async {
    _hasCameraPermission.value = false;
    _cameraErrorMessage.value = ''; // Clear previous error messages

    final cameraStatus = await Permission.camera.request();
    final microphoneStatus = await Permission.microphone.request();

    if (cameraStatus.isGranted && microphoneStatus.isGranted) {
      _hasCameraPermission.value = true;
      debugPrint("Camera and Microphone permissions granted.");
      await _initializeCamera();
    } else {
      _hasCameraPermission.value = false;
      String deniedMessage = 'Permissions required:';
      if (!cameraStatus.isGranted) deniedMessage += ' Camera';
      if (!microphoneStatus.isGranted) deniedMessage += ' Microphone';
      deniedMessage += '. Please enable them in app settings.';

      _cameraErrorMessage.value = deniedMessage;
      debugPrint("Permissions denied: $deniedMessage");

      Get.snackbar(
        'Permissions Denied',
        deniedMessage,
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red,
        colorText: Colors.white,
        duration: const Duration(seconds: 5),
      );
    }
  }

  Future<void> _initializeCamera() async {
    // Only proceed if permissions are granted
    if (!_hasCameraPermission.value) {
      debugPrint("Camera initialization skipped: Permissions not granted.");
      _isCameraInitialized.value = false;
      return;
    }

    _isCameraInitialized.value = false; // Reset state
    _cameraErrorMessage.value = ''; // Clear previous error

    // Dispose existing controller if any, to ensure a clean slate
    await cameraController?.dispose();
    cameraController = null; // Set to null after disposing

    try {
      cameras = await availableCameras();
      if (cameras == null || cameras!.isEmpty) {
        _cameraErrorMessage.value = 'No cameras found on this device.';
        debugPrint(_cameraErrorMessage.value);
        if (mounted) {
          _isCameraInitialized.value = false;
        }
        return;
      }

      // --- FIND THE FRONT CAMERA ---
      CameraDescription? frontCamera;
      for (var cameraDescription in cameras!) {
        if (cameraDescription.lensDirection == CameraLensDirection.front) {
          frontCamera = cameraDescription;
          break; // Found the front camera, no need to continue
        }
      }

      // If a front camera is found, use it; otherwise, default to the first available camera.
      CameraDescription selectedCamera = frontCamera ?? cameras![0];

      // Initialize with the selected camera
      cameraController = CameraController(
        selectedCamera, // Use the selected camera (front or default)
        ResolutionPreset.medium,
        enableAudio: true,
      );

      await cameraController!.initialize();

      // Check if the widget is still mounted before updating state
      if (mounted) {
        _isCameraInitialized.value = true;
        debugPrint("Camera initialized successfully using: ${selectedCamera.lensDirection}");
      }
    } on CameraException catch (e) {
      _cameraErrorMessage.value = 'Failed to initialize camera: ${e.description}. Try again.';
      debugPrint("CameraException during initialization: ${_cameraErrorMessage.value}");
      if (mounted) {
        _isCameraInitialized.value = false;
      }
    } catch (e) {
      _cameraErrorMessage.value = 'An unexpected error occurred during camera setup: $e. Try again.';
      debugPrint("Generic error during camera initialization: $_cameraErrorMessage");
      if (mounted) {
        _isCameraInitialized.value = false;
      }
    }
  }

  Future<void> _initSpeechState() async {
    try {
      _isSpeechEnabled.value = await _speech.initialize(
        onStatus: (status) => debugPrint('Speech recognition status on video screen: $status'),
        onError: (error) {
          debugPrint('Speech recognition error on video screen: ${error.errorMsg}');
          Get.snackbar('Speech Error', 'Failed to initialize speech recognition: ${error.errorMsg}. Check permissions!', snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red, colorText: Colors.white);
          _isSpeechEnabled.value = false;
        },
      );

      if (_isSpeechEnabled.value) {
        var locales = await _speech.locales();
        var englishLocale = locales.firstWhereOrNull((loc) => loc.localeId == 'en_US') ??
            locales.firstWhereOrNull((loc) => loc.localeId.startsWith('en_')) ??
            locales.firstWhereOrNull((loc) => loc.localeId == 'en');
        _currentLocaleId = englishLocale?.localeId ?? '';
        debugPrint("Speech locale set to: $_currentLocaleId");
      } else {
        debugPrint("Speech recognition not enabled after initialization.");
      }
    } catch (e) {
      debugPrint('Error during speech initialization on video screen: $e');
      Get.snackbar('Speech Error', 'An unexpected error occurred during speech setup: $e', snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red, colorText: Colors.white);
      _isSpeechEnabled.value = false;
    }
  }

  void _startListening() async {
    if (!_isSpeechEnabled.value) {
      Get.snackbar('Speech Not Ready', 'Speech recognition is not initialized or available.', snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.orange, colorText: Colors.white);
      return;
    }
    if (_isListening.value) return;

    _recognizedText.value = '';
    _confidenceLevel.value = 0.0;

    await _speech.listen(
      onResult: _onSpeechResult,
      localeId: _currentLocaleId,
      listenFor: const Duration(seconds: 30),
      pauseFor: const Duration(seconds: 3),
      partialResults: true,
    );
    _isListening.value = true;
    debugPrint('Listening started on video screen...');
  }

  void _stopListening() async {
    if (_isListening.value) {
      await _speech.stop();
      _isListening.value = false;
      debugPrint('Listening stopped on video screen.');
    }
  }

  void _onSpeechResult(SpeechRecognitionResult result) {
    _videoTextController.text = result.recognizedWords;
    _recognizedText.value = result.recognizedWords;
    _confidenceLevel.value = result.confidence;

    if (result.finalResult) {
      _stopListening();
      if (_recognizedText.value.isNotEmpty) {
        _flutterTts.speak(_recognizedText.value);
      }
    }
  }

  @override
  void dispose() {
    // Safely dispose camera controller
    cameraController?.dispose();
    cameraController = null; // Set to null after disposing

    _speech.cancel();
    _flutterTts.stop();
    _videoTextController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Color themeColor = const Color(0xFF950434);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          "Video Input for ${widget.fieldName ?? formController.defaultQuestions[_selectedFormField.value]}", // Dynamic title
          style: GoogleFonts.poppins(color: Colors.white, fontWeight: FontWeight.w600),
        ),
        backgroundColor: themeColor,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        child: Obx(() {
          // --- Error and Loading States ---
          // Prioritize displaying camera/permission errors
          if (_cameraErrorMessage.value.isNotEmpty) {
            return _buildErrorState(_cameraErrorMessage.value, () {
              // Retry action depends on current error context
              if (!_hasCameraPermission.value) {
                _checkPermissionsAndInitializeCamera(); // Re-request permissions
              } else {
                _initializeCamera(); // Retry camera init if permissions are okay
              }
            });
          }

          // Display general loading indicator while camera is initializing
          if (!_isCameraInitialized.value || cameraController == null || !cameraController!.value.isInitialized) {
            return SizedBox(
              height: Get.height * 0.7, // Take up most of the screen while loading
              child: const Center(
                child: CircularProgressIndicator(),
              ),
            );
          }

          // --- Main Content (Camera is ready) ---
          return Column(
            children: [
              // Camera Preview
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Container(
                  width: double.infinity,
                  height: Get.height * 0.4,
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(color: themeColor, width: 2),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(13),
                    child: FittedBox(
                      fit: BoxFit.cover,
                      child: SizedBox(
                        width: cameraController!.value.previewSize?.width ?? 0,
                        height: cameraController!.value.previewSize?.height ?? 0,
                        child: CameraPreview(cameraController!),
                      ),
                    ),
                  ),
                ),
              ),

              // --- Field Selection Dropdown (Only if fieldName is null) ---
              if (widget.fieldName == null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                  child: Obx(() => DropdownButtonFormField<String>(
                    value: _selectedFormField.value,
                    decoration: InputDecoration(
                      labelText: 'Apply to Field',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      filled: true,
                      fillColor: Colors.grey[100],
                    ),
                    items: formController.defaultQuestions.keys.map((String key) {
                      return DropdownMenuItem<String>(
                        value: key,
                        child: Text(
                          formController.defaultQuestions[key]!,
                          style: GoogleFonts.poppins(),
                        ),
                      );
                    }).toList(),
                    onChanged: (String? newValue) {
                      if (newValue != null) {
                        _selectedFormField.value = newValue;
                      }
                    },
                    isExpanded: true,
                  )),
                ),

              // Controls and Recognized Text Area
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                child: Column(
                  children: [
                    Card(
                      elevation: 4,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 8.0),
                        child: TextField(
                          controller: _videoTextController,
                          readOnly: true,
                          maxLines: 3,
                          minLines: 1,
                          style: GoogleFonts.poppins(fontSize: 16),
                          decoration: const InputDecoration(
                            hintText: "Speak into the camera...",
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          "Confidence: ${(_confidenceLevel.value * 100).toStringAsFixed(0)}%",
                          style: GoogleFonts.poppins(fontSize: 14, fontStyle: FontStyle.italic, color: Colors.grey[700]),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              if (_isListening.value) {
                                _stopListening();
                              } else {
                                _startListening();
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _isListening.value ? Colors.red : themeColor,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            icon: Icon(
                              _isListening.value ? Icons.stop : Icons.mic,
                              color: Colors.white,
                              size: 20,
                            ),
                            label: Text(
                              _isListening.value ? "Stop" : "Start Listening",
                              style: GoogleFonts.poppins(color: Colors.white, fontSize: 14),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: () {
                              final targetFieldName = widget.fieldName ?? _selectedFormField.value;
                              if (_recognizedText.value.isNotEmpty) {
                                formController.updateFieldWithVideoText(targetFieldName, _recognizedText.value);
                                Get.back(); // Go back to the form
                              } else {
                                Get.snackbar('No Text', 'Please speak something first!', snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.orange, colorText: Colors.white);
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.green,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                            ),
                            icon: const Icon(Icons.check_circle, color: Colors.white, size: 20),
                            label: Text(
                              "Apply to Form",
                              style: GoogleFonts.poppins(color: Colors.white, fontSize: 14),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ],
          );
        }),
      ),
    );
  }

  // Helper method to build an error state widget with a retry button
  Widget _buildErrorState(String message, VoidCallback onRetry) {
    return SizedBox(
      height: Get.height * 0.7,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, color: Colors.red, size: 60),
            const SizedBox(height: 20),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0),
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(fontSize: 18, color: Colors.red.shade700),
              ),
            ),
            const SizedBox(height: 30),
            ElevatedButton.icon(
              onPressed: onRetry,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF950434),
                padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
              icon: const Icon(Icons.refresh, color: Colors.white),
              label: Text(
                "Retry",
                style: GoogleFonts.poppins(color: Colors.white, fontSize: 16),
              ),
            ),
          ],
        ),
      ),
    );
  }
}