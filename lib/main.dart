import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:speech_to_text_app/views/form_screen.dart';


void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  final Color themeColor = const Color(0xFF950434);

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Visitor Registration',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.light,
        primaryColor: themeColor,
        scaffoldBackgroundColor: Colors.grey[100],
        textTheme: Theme.of(context).textTheme.apply(
          fontFamily: 'Poppins',
        ),
      ),
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        primaryColor: themeColor,
        cardColor: const Color(0xFF1E1E1E),
        scaffoldBackgroundColor: const Color(0xFF121212),
        textTheme: Theme.of(context).textTheme.apply(
          fontFamily: 'Poppins',
        ),
      ),
      themeMode: ThemeMode.system, // Will auto switch based on system theme
      home: FormScreen(),
    );
  }
}
