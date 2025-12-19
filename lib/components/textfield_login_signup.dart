import 'package:flutter/material.dart';

class CustomTextField extends StatelessWidget {
  final String hintText;
  final bool obscureText;
  final double padding;
  final TextEditingController controller;
  final double? fontSize;
  final Color? textColor;
  final Color? hintColor;
  final Color? fillColor;
  final Color? borderColor;
  final Color? focusedBorderColor;

  const CustomTextField({
    super.key,
    required this.hintText,
    required this.obscureText,
    required this.controller,
    required this.padding,
    this.fontSize = 14,
    this.textColor = const Color(0xff0f7024),
    this.hintColor = const Color(0xff649178),
    this.fillColor = const Color(0xfff7fff3),
    this.borderColor = const Color(0xffd3d3d3),
    this.focusedBorderColor = const Color(0xff649178),
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: padding),
      child: TextField(
        obscureText: obscureText,
        controller: controller,
        style: TextStyle(
          color: textColor,
          fontSize: fontSize,
          fontFamily: "Montserrat",
          fontVariations: [FontVariation("wght", 500)],
          // letterSpacing: 1,
        ),
        cursorColor: Color(0xff649178),
        decoration: InputDecoration(
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: BorderSide(color: borderColor ?? const Color(0xffd3d3d3)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: BorderSide(color: focusedBorderColor ?? const Color(0xff649178)),
          ),
          fillColor: fillColor,
          filled: true, 
          hintText: hintText,
          hintStyle: TextStyle(
            color: hintColor,
            fontFamily: "Poppins",
            fontWeight: FontWeight.w400,
            fontSize: fontSize,
          ),
        ),
      ),
    );
  }
}
