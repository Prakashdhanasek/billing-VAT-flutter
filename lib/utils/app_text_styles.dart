import 'dart:io' show Platform;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';



TextStyle appTextStyle(
    double fontSize,
    FontWeight weight,
    Color color, [
      double? tHeight,
      TextDecoration? underline,
      TextOverflow? overflow,
    ]) {
  return TextStyle(
    fontFamily:Platform.isIOS?null:  GoogleFonts.inter().fontFamily,
    fontSize: fontSize,
    fontWeight: weight,
    color: color,
    wordSpacing: 0.8,
    letterSpacing: 0.35,

    height: tHeight ?? 1.5,
    overflow: overflow ?? TextOverflow.ellipsis,
    decoration: underline ?? TextDecoration.none,
  );
}