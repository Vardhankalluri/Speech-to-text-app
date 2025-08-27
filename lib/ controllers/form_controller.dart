import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:flutter_tts/flutter_tts.dart'; // Flutter TTS for speaking aloud

class FormController extends GetxController {
  final nameController = TextEditingController();
  final phoneController = TextEditingController();
  final emailController = TextEditingController();
  final addressController = TextEditingController();
  final purposeController = TextEditingController();

  final FocusNode nameFocus = FocusNode();
  final FocusNode phoneFocus = FocusNode();
  final FocusNode emailFocus = FocusNode();
  final FocusNode addressFocus = FocusNode();
  final FocusNode purposeFocus = FocusNode();

  late stt.SpeechToText _speech;
  late FlutterTts flutterTts; // Text-to-Speech instance

  final RxBool isListening = false.obs;
  // Removed global lastWords and confidenceLevel

  final RxString currentLocaleId = ''.obs;
  final RxBool speechEnabled = false.obs;

  // New: Rx variables for each field to store its recognized text and confidence
  final RxString nameLastWords = ''.obs;
  final RxDouble nameConfidenceLevel = 0.0.obs;
  
  final RxString phoneLastWords = ''.obs;
  final RxDouble phoneConfidenceLevel = 0.0.obs;

  final RxString emailLastWords = ''.obs;
  final RxDouble emailConfidenceLevel = 0.0.obs;

  final RxString addressLastWords = ''.obs;
  final RxDouble addressConfidenceLevel = 0.0.obs;

  final RxString purposeLastWords = ''.obs;
  final RxDouble purposeConfidenceLevel = 0.0.obs;


  final Rx<TextEditingController?> focusedController = Rx<TextEditingController?>(null);
  final RxString currentFieldName = ''.obs;

  final Map<String, String> defaultQuestions = {
    'name': 'What is your full name?',
    'phone': 'What is your phone number?',
    'email': 'What is your email address?',
    'address': 'What is your address?',
    'purpose': 'What is the purpose of your visit?',
  };

  @override
  void onInit() {
    super.onInit();
    _speech = stt.SpeechToText();
    flutterTts = FlutterTts();

    // Configure Text-to-Speech properties for clear, loud output
    flutterTts.setLanguage("en-US"); // Set desired language for TTS
    flutterTts.setSpeechRate(0.5);   // Speed of speech (0.0 to 1.0, 0.5 is often normal)
    flutterTts.setVolume(1.0);      // Max volume for TTS (0.0 to 1.0)
    flutterTts.setPitch(1.0);       // Pitch of the voice (0.5 to 2.0, 1.0 is default)

    initSpeechState(); // Initialize Speech-to-Text

    // Attach listeners to focus nodes to trigger speaking questions
    nameFocus.addListener(() => _updateFocusedField('name', nameController, nameFocus));
    phoneFocus.addListener(() => _updateFocusedField('phone', phoneController, phoneFocus));
    emailFocus.addListener(() => _updateFocusedField('email', emailController, emailFocus));
    addressFocus.addListener(() => _updateFocusedField('address', addressController, addressFocus));
    purposeFocus.addListener(() => _updateFocusedField('purpose', purposeController, purposeFocus));
  }

  // This method handles when a text field gains or loses focus
  void _updateFocusedField(String fieldName, TextEditingController controller, FocusNode focusNode) {
    if (focusNode.hasFocus) {
      if (focusedController.value != controller) {
        focusedController.value = controller;
        currentFieldName.value = fieldName;
        debugPrint('Focused on: $fieldName');

        // Speak the question aloud when the field gains focus
        String questionToSpeak = defaultQuestions[fieldName] ?? '';
        if (questionToSpeak.isNotEmpty) {
          flutterTts.speak(questionToSpeak);
        }
        // DO NOT clear speech recognition results when focus changes.
        // Each field will retain its own last spoken text.
      }
    } else {
      // Small delay to prevent issues when focus quickly shifts between fields
      Future.delayed(const Duration(milliseconds: 50), () {
        // If the previously focused controller is this one, and no other field has focus,
        // then no field is currently active.
        if (focusedController.value == controller &&
            !nameFocus.hasFocus && !phoneFocus.hasFocus && !emailFocus.hasFocus &&
            !addressFocus.hasFocus && !purposeFocus.hasFocus) {
          focusedController.value = null;
          currentFieldName.value = '';
          debugPrint('No field focused.');
        }
      });
    }
  }

  // Helper to get the correct RxString for the current focused field
  RxString _getCurrentLastWordsRx() {
    if (focusedController.value == nameController) return nameLastWords;
    if (focusedController.value == phoneController) return phoneLastWords;
    if (focusedController.value == emailController) return emailLastWords;
    if (focusedController.value == addressController) return addressLastWords;
    if (focusedController.value == purposeController) return purposeLastWords;
    return ''.obs; // Fallback, though shouldn't happen if focusedController is not null
  }

  // Helper to get the correct RxDouble for the current focused field
  RxDouble _getCurrentConfidenceLevelRx() {
    if (focusedController.value == nameController) return nameConfidenceLevel;
    if (focusedController.value == phoneController) return phoneConfidenceLevel;
    if (focusedController.value == emailController) return emailConfidenceLevel;
    if (focusedController.value == addressController) return addressConfidenceLevel;
    if (focusedController.value == purposeController) return purposeConfidenceLevel;
    return 0.0.obs; // Fallback
  }


  // Initializes Speech-to-Text
  Future<void> initSpeechState() async {
    try {
      speechEnabled.value = await _speech.initialize(
        onStatus: (status) => debugPrint('Speech recognition status: $status'),
        onError: (error) {
          debugPrint('Speech recognition error during initialization: ${error.errorMsg}');
          Get.snackbar('Speech Error', 'Failed to initialize speech recognition: ${error.errorMsg}. Check permissions!', snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red, colorText: Colors.white);
          speechEnabled.value = false;
        },
      );

      if (speechEnabled.value) {
        // Try to find an English locale, fallback if not found
        var locales = await _speech.locales();
        var englishLocale;
        englishLocale = locales.firstWhereOrNull((loc) => loc.localeId == 'en_US');
        englishLocale ??= locales.firstWhereOrNull((loc) => loc.localeId == 'en_GB');
        englishLocale ??= locales.firstWhereOrNull((loc) => loc.localeId.startsWith('en_'));
        englishLocale ??= locales.firstWhereOrNull((loc) => loc.localeId == 'en');

        if (englishLocale != null) {
          currentLocaleId.value = englishLocale.localeId;
          debugPrint('Set speech recognition locale to: ${englishLocale.name} (${englishLocale.localeId})');
        } else if (locales.isNotEmpty) {
          currentLocaleId.value = locales.first.localeId;
          debugPrint('No English locale found, falling back to: ${locales.first.name} (${locales.first.localeId})');
          Get.snackbar('Warning', 'English speech recognition not found, using device default locale.', snackPosition: SnackPosition.BOTTOM);
        } else {
          debugPrint('No speech recognition locales found on this device.');
          Get.snackbar('Error', 'No speech recognition locales available on this device.', snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red, colorText: Colors.white);
          speechEnabled.value = false;
        }
      } else {
        Get.snackbar('Speech Not Available', 'Speech recognition is not available. Check permissions and device settings.', snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red, colorText: Colors.white);
      }
    } catch (e) {
      debugPrint('Error during speech initialization: $e');
      Get.snackbar('Speech Error', 'An unexpected error occurred during speech setup: $e', snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.red, colorText: Colors.white);
      speechEnabled.value = false;
    }
  }

  // Starts listening for speech input
  void startListening() async {
    if (!speechEnabled.value) {
      Get.snackbar('Speech Not Ready', 'Speech recognition is not initialized or available.', snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.orange, colorText: Colors.white);
      return;
    }
    if (focusedController.value == null) {
      Get.snackbar('No Field Selected', 'Please tap on a text field before starting voice input.', snackPosition: SnackPosition.BOTTOM, backgroundColor: Colors.orange, colorText: Colors.white);
      return;
    }

    if (!isListening.value) {
      // Clear current field's recognition before starting new listening
      _getCurrentLastWordsRx().value = '';
      _getCurrentConfidenceLevelRx().value = 0.0;

      await _speech.listen(
        onResult: onSpeechResult,
        localeId: currentLocaleId.value,
        listenFor: const Duration(seconds: 30), // Max listening duration
        pauseFor: const Duration(seconds: 3), // Pause before stopping if no speech
        partialResults: true, // Get real-time updates
      );
      isListening.value = true;
      debugPrint('Listening started...');
    }
  }

  // Stops listening for speech input
  void stopListening() async {
    if (isListening.value) {
      await _speech.stop();
      isListening.value = false;
      debugPrint('Listening stopped.');
    }
  }

  // Callback for speech recognition results
  void onSpeechResult(SpeechRecognitionResult result) {
    if (focusedController.value != null) {
      focusedController.value!.text = result.recognizedWords; // Update text field
      _getCurrentLastWordsRx().value = result.recognizedWords; // Update current field's recognized words
      _getCurrentConfidenceLevelRx().value = result.confidence; // Update current field's confidence level
    }

    // When the final result is received, stop listening and speak the result
    if (result.finalResult) {
      stopListening();
      if (_getCurrentLastWordsRx().value.isNotEmpty) {
        flutterTts.speak(_getCurrentLastWordsRx().value); // Speak the recognized text aloud
      }
    }
  }

  // Clear methods for each text field, now clearing their specific Rx variables
  void clearName() {
    nameController.clear();
    nameLastWords.value = '';
    nameConfidenceLevel.value = 0.0;
  }

  void clearPhone() {
    phoneController.clear();
    phoneLastWords.value = '';
    phoneConfidenceLevel.value = 0.0;
  }

  void clearEmail() {
    emailController.clear();
    emailLastWords.value = '';
    emailConfidenceLevel.value = 0.0;
  }

  void clearAddress() {
    addressController.clear();
    addressLastWords.value = '';
    addressConfidenceLevel.value = 0.0;
  }

  void clearPurpose() {
    purposeController.clear();
    purposeLastWords.value = '';
    purposeConfidenceLevel.value = 0.0;
  }

  // Returns the current question based on the focused field
  String getCurrentQuestion() {
    return currentFieldName.value.isNotEmpty
        ? defaultQuestions[currentFieldName.value] ?? 'How can I help you?'
        : 'Select a field to begin voice input.';
  }

  // Method to update a specific text field from external input (e.g., from VideoInputScreen)
  void updateFieldWithVideoText(String fieldName, String text) {
    switch (fieldName) {
      case 'name':
        nameController.text = text;
        nameLastWords.value = text;
        nameConfidenceLevel.value = 1.0; // Assume high confidence for explicit video input
        break;
      case 'phone':
        phoneController.text = text;
        phoneLastWords.value = text;
        phoneConfidenceLevel.value = 1.0;
        break;
      case 'email':
        emailController.text = text;
        emailLastWords.value = text;
        emailConfidenceLevel.value = 1.0;
        break;
      case 'address':
        addressController.text = text;
        addressLastWords.value = text;
        addressConfidenceLevel.value = 1.0;
        break;
      case 'purpose':
        purposeController.text = text;
        purposeLastWords.value = text;
        purposeConfidenceLevel.value = 1.0;
        break;
    }
  }


  @override
  void onClose() {
    // Dispose all controllers and focus nodes to prevent memory leaks
    nameController.dispose();
    phoneController.dispose();
    emailController.dispose();
    addressController.dispose();
    purposeController.dispose();

    nameFocus.dispose();
    phoneFocus.dispose();
    emailFocus.dispose();
    addressFocus.dispose();
    purposeFocus.dispose();

    _speech.cancel(); // Cancel any ongoing speech recognition
    flutterTts.stop(); // Stop any ongoing Text-to-Speech
    super.onClose();
  }
}