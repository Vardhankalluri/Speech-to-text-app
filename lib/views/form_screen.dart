import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import '../ controllers/form_controller.dart';
import 'video_input_screen.dart'; // Import the new video input screen

class FormScreen extends StatelessWidget {
  final controller = Get.put(FormController());
  final Color themeColor = const Color(0xFF950434); // Custom theme color

  // Helper widget to build each question-field block within its own Card
  Widget _buildQuestionFieldBlock({
    required String question, // The question to display above the card
    required TextEditingController textController,
    required FocusNode focusNode,
    required VoidCallback onClear,
    required Color questionColor, // Color for the question text
    required RxString fieldLastWords, // New: RxString for this field's last words
    required RxDouble fieldConfidenceLevel, // New: RxDouble for this field's confidence
    // fieldName is no longer needed here as the video icon is moved
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10.0), // Padding between each question-field block
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start, // Align question to the left
        children: [
          // The question text
          Padding(
            padding: const EdgeInsets.only(bottom: 8.0, left: 4.0), // Padding for the question text itself
            child: Text(
              question,
              style: GoogleFonts.poppins(
                fontSize: 18, // Font size for the question
                fontWeight: FontWeight.w600,
                color: questionColor,
              ),
            ),
          ),
          // The Card containing the input field
          Card(
            elevation: 4, // Smaller elevation for individual cards
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            color: Theme.of(Get.context!).cardColor, // Use theme's card color
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 15.0, vertical: 8.0), // Padding inside the card around the TextField
              child: TextField(
                controller: textController,
                focusNode: focusNode,
                style: GoogleFonts.poppins(
                  color: Theme.of(Get.context!).textTheme.bodyLarge!.color,
                ),
                decoration: InputDecoration(
                  border: InputBorder.none, // No border on TextField itself, as Card provides visual separation
                  suffixIcon: Row(
                    mainAxisSize: MainAxisSize.min, // Use minimum space
                    children: [
                      // Removed Video Input Icon from here
                      // Clear Button
                      ValueListenableBuilder<TextEditingValue>(
                        valueListenable: textController,
                        builder: (context, value, child) {
                          return value.text.isNotEmpty
                              ? IconButton(
                            icon: const Icon(Icons.clear, color: Colors.grey),
                            onPressed: onClear,
                          )
                              : const SizedBox.shrink(); // Hide clear button if no text
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          // Display recognized words and confidence level below the specific field
          Obx(() {
            if (fieldLastWords.value.isNotEmpty) {
              return Padding(
                padding: const EdgeInsets.only(top: 8.0, left: 4.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Recognized: ${fieldLastWords.value}",
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontStyle: FontStyle.italic,
                        color: Colors.grey[700],
                      ),
                    ),
                    Text(
                      "Confidence: ${(fieldConfidenceLevel.value * 100).toStringAsFixed(0)}%",
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        fontStyle: FontStyle.italic,
                        color: Colors.grey[700],
                      ),
                    ),
                  ],
                ),
              );
            } else {
              return const SizedBox.shrink();
            }
          }),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          "Visitor Registration",
          style: GoogleFonts.poppins(
              color: Colors.white, fontWeight: FontWeight.w600),
        ),
        backgroundColor: themeColor,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Card(
          elevation: 6,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          color: Theme.of(context).cardColor,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildQuestionFieldBlock(
                  question: controller.defaultQuestions['name']!,
                  textController: controller.nameController,
                  focusNode: controller.nameFocus,
                  onClear: controller.clearName,
                  questionColor: themeColor,
                  fieldLastWords: controller.nameLastWords,
                  fieldConfidenceLevel: controller.nameConfidenceLevel,
                ),
                _buildQuestionFieldBlock(
                  question: controller.defaultQuestions['phone']!,
                  textController: controller.phoneController,
                  focusNode: controller.phoneFocus,
                  onClear: controller.clearPhone,
                  questionColor: themeColor,
                  fieldLastWords: controller.phoneLastWords,
                  fieldConfidenceLevel: controller.phoneConfidenceLevel,
                ),
                _buildQuestionFieldBlock(
                  question: controller.defaultQuestions['email']!,
                  textController: controller.emailController,
                  focusNode: controller.emailFocus,
                  onClear: controller.clearEmail,
                  questionColor: themeColor,
                  fieldLastWords: controller.emailLastWords,
                  fieldConfidenceLevel: controller.emailConfidenceLevel,
                ),
                _buildQuestionFieldBlock(
                  question: controller.defaultQuestions['address']!,
                  textController: controller.addressController,
                  focusNode: controller.addressFocus,
                  onClear: controller.clearAddress,
                  questionColor: themeColor,
                  fieldLastWords: controller.addressLastWords,
                  fieldConfidenceLevel: controller.addressConfidenceLevel,
                ),
                _buildQuestionFieldBlock(
                  question: controller.defaultQuestions['purpose']!,
                  textController: controller.purposeController,
                  focusNode: controller.purposeFocus,
                  onClear: controller.clearPurpose,
                  questionColor: themeColor,
                  fieldLastWords: controller.purposeLastWords,
                  fieldConfidenceLevel: controller.purposeConfidenceLevel,
                ),

                const SizedBox(height: 20),

                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Get.snackbar("Success", "Visitor Registered Successfully",
                          backgroundColor: Colors.green,
                          colorText: Colors.white,
                          snackPosition: SnackPosition.BOTTOM);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: themeColor,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                    child: Text(
                      "Submit",
                      style: GoogleFonts.poppins(
                          color: Colors.white, fontSize: 16),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      // Use a Row for multiple FloatingActionButtons
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(left: 30.0), // Add padding to push buttons away from edge
        child: Row(
          mainAxisAlignment: MainAxisAlignment.end, // Align to the end (right)
          children: [
            // Video Input FAB
            FloatingActionButton(
              heroTag: 'videoFab', // Unique tag for multiple FABs
              onPressed: () {
                // Navigate to VideoInputScreen without a pre-selected field.
                // The VideoInputScreen will need to be updated to allow the user
                // to select which field to apply the transcription to.
                Get.to(() => VideoInputScreen(fieldName: null)); // Pass null for fieldName
              },
              backgroundColor: themeColor,
              child: const Icon(Icons.videocam, color: Colors.white),
            ),
            const SizedBox(width: 10), // Space between buttons
            // Speech Input FAB (existing)
            Obx(() => FloatingActionButton(
              heroTag: 'micFab', // Unique tag for multiple FABs
              onPressed: () {
                if (controller.isListening.value) {
                  controller.stopListening();
                } else {
                  controller.startListening();
                }
              },
              backgroundColor: controller.isListening.value ? Colors.red : themeColor,
              child: Icon(
                controller.isListening.value ? Icons.mic : Icons.mic_off,
                color: Colors.white,
              ),
            )),
          ],
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat, // This aligns the Row to the end-float position
    );
  }
}