import 'package:flutter/material.dart';

class CustomButton extends StatelessWidget {
  final String text;
  final IconData? icon;
  final double? iconSize;
  final Gradient bgGradient;
  final Color textColor;
  final VoidCallback? onTap;
  final Border? border;
  final BorderRadius? borderRadius;
  final bool isLoading;
  final double? padding;
  final double? fontSize;

  const CustomButton({
    super.key,
    required this.text,
    this.icon,
    this.iconSize,
    required this.bgGradient,
    required this.textColor,
    this.onTap,
    this.border,
    this.borderRadius = const BorderRadius.all(Radius.circular(10)),
    this.isLoading = false,
    this.padding,  
    this.fontSize,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: isLoading ? null : onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: padding ?? 22.0),
        child: Container(
          height: 54,
          decoration: BoxDecoration(
            gradient: bgGradient,
            border: border,
            borderRadius: borderRadius,
          ),
          child: Center(
            child: isLoading
                ? SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(textColor),
                    ),
                  )
                : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    if (icon != null) Icon(icon, color: textColor, size: iconSize ?? 24,),
                    if (icon != null) const SizedBox(width: 4),
                    Text(
                        text,
                        style: TextStyle(
                          color: textColor,
                          fontFamily: "Poppins",
                          fontWeight: FontWeight.w400,
                          fontSize: fontSize ?? 16,
                        ),
                      ),
                  ],
                ),
          ),
        ),
      ),
    );
  }
}
