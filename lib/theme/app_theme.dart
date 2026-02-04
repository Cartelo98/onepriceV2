import 'package:flutter/material.dart';

final ThemeData appTheme = ThemeData(
  useMaterial3: true,
  colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF4CAF50)),
  scaffoldBackgroundColor: const Color(0xFFF9FAFB),
  textTheme: const TextTheme(
    bodyMedium: TextStyle(color: Color(0xFF212121)),
  ),
  fontFamily: 'Nunito',
);
