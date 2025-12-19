import 'package:flutter/material.dart';

class WelcomeButton extends StatelessWidget {
  final String? text;
  final IconData? icon;
  final double? iconSize;
  final double? fontSize;
  final Color bgColor;
  final Color textColor;
  final Widget? onTap;
  final Border? border;
  final double? height;
  final EdgeInsetsGeometry? padding;

  const WelcomeButton({
    super.key,
    this.text,
    this.icon,
    this.iconSize,
    this.fontSize,
    required this.bgColor,
    required this.textColor,
    this.onTap,
    this.border,
    this.height,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        if (onTap != null) {
          Navigator.push(context, MaterialPageRoute(builder: (e) => onTap!));
        }
      },
      child: Container(
        padding: padding,
        height: height,
        decoration: BoxDecoration(
          color: bgColor,
          border: border,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (icon != null) Icon(icon, color: textColor, size: iconSize,),
            if (icon != null) const SizedBox(width: 3),
            Center(
              child: Text(
                text!,
                style: TextStyle(
                  color: textColor,
                  fontSize: fontSize,
                  fontFamily: "Poppins",
                  fontWeight: FontWeight.w500,
                  height: 1,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
