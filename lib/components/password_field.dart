import 'package:flutter/material.dart';

class PasswordField extends StatefulWidget {
  final String hintText;
  final TextEditingController controller;
  final double? fontSize;

  const PasswordField({super.key, required this.hintText, required this.controller, this.fontSize = 14});

  @override
  State<PasswordField> createState() => _PasswordFieldState();  
}

class _PasswordFieldState extends State<PasswordField> {
  var _isObscured;

  @override
  void initState() {
    super.initState();
    _isObscured = true;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 22.0),
      child: TextField(
        obscureText: _isObscured,
        obscuringCharacter: "●",
        controller: widget.controller,
        style: TextStyle(
          color: Color(0xff0f7024),
          // letterSpacing: 1,
        ),
        cursorColor: Color(0xff649178),
        decoration: InputDecoration(
          suffixIcon: IconButton(
            color: Color(0xff649178),
            padding: EdgeInsetsDirectional.only(end: 10),
            icon: _isObscured ? const Icon(Icons.visibility) : const Icon(Icons.visibility_off),
            onPressed: () {
              setState(() {
                _isObscured = !_isObscured;
              });
            }, 
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: BorderSide(
              color: Color(0xffd3d3d3),
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(13),
            borderSide: BorderSide(
              color: Color(0xff649178),
            ),
          ),
          fillColor: Color(0xfff7fff3),
          filled: true,
          hintText: widget.hintText,
          hintStyle: TextStyle(
            color: Color(0xff649178),
            fontFamily: "Poppins",
            fontWeight: FontWeight.w400,
            fontSize: widget.fontSize,
          ),
        ),
      ),
    );
  }
}