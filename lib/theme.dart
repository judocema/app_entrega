import 'package:flutter/material.dart';

const kPrimary = Color(0xFF1A6B5A);
const kPrimaryLight = Color(0xFFE8F5F1);
const kBg = Color(0xFFF2F4F3);
const kTextDark = Color(0xFF1A1A1A);

InputDecoration kInputDecoration({required String hint, String? prefix}) {
  return InputDecoration(
    hintText: hint,
    prefixText: prefix,
    hintStyle: TextStyle(color: Colors.grey.shade400),
    filled: true,
    fillColor: Colors.grey.shade50,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: Colors.grey.shade200),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: Colors.grey.shade200),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: const BorderSide(color: kPrimary, width: 1.5),
    ),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
  );
}

Widget kLabel(String text) {
  return Text(
    text,
    style: const TextStyle(
      fontSize: 11,
      fontWeight: FontWeight.w700,
      color: Colors.grey,
      letterSpacing: 1,
    ),
  );
}