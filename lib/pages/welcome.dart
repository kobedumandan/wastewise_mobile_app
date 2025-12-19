import 'package:flutter/material.dart';
import 'package:wastewise/components/my_scaffold.dart';
import 'package:wastewise/components/welcome_button.dart';
import 'package:wastewise/pages/collector_login_page.dart';
import 'package:wastewise/pages/login_page.dart';
import 'package:wastewise/pages/signup_page.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return MyScaffold(
      showAppBar: false,
      isRecycler: true,
      child: Stack(
        children: [
          Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Center(
                  child: ToggleButtons(
                    borderRadius: BorderRadius.circular(26),
                    constraints: BoxConstraints(minHeight: 36),
                    fillColor: Colors.white,
                    selectedColor: Colors.white,
                    color: Colors.white54,
                    borderColor: Colors.white,
                    selectedBorderColor: Colors.white,
                    isSelected: const [
                      true,
                      false,
                    ], 
                    onPressed: (int index) {
                      if (index == 1) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const CollectorLoginPage(),
                          ),
                        );
                      }
                    },
                    children: const [
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 25,
                          vertical: 4,
                        ),
                        child: Text(
                          "Recycler",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            color: Color(0xFF123C18),
                          ), 
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 25,
                          vertical: 4,
                        ),
                        child: Text(
                          "Collector",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: 25,),
              Flexible(
                flex: 4,
                child: Container(
                  decoration: const BoxDecoration(
                    image: DecorationImage(
                      image: AssetImage("assets/WasteWise_welcome2.png"),
                      scale: 2.2,
                    ),
                  ),
                ),
              ),
              Flexible(
                flex: 3,
                child: Center(
                  child: Container(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        RichText(
                          text: TextSpan(
                            text: "Hello, ",
                            style: TextStyle(
                              fontFamily: "Montserrat",
                              fontVariations: [FontVariation("wght", 400)],
                              fontSize: 30,
                            ),
                          ),
                        ),
                        RichText(
                          text: TextSpan(
                            text: "Recycler",
                            style: TextStyle(
                              fontFamily: "Montserrat",
                              fontVariations: [FontVariation("wght", 700)],
                              fontSize: 33,
                            ),
                          ),
                        ),
                        RichText(
                          text: TextSpan(
                            text: "!",
                            style: TextStyle(
                              fontFamily: "Montserrat",
                              fontVariations: [FontVariation("wght", 400)],
                              fontSize: 35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              SizedBox(height: 50),
              Flexible(
                flex: 5,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 15),
                  child: Align(
                    alignment: Alignment.bottomRight,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 70),
                      child: Column(
                        children: [
                          WelcomeButton(
                            text: "Sign in",
                            height: 54,
                            bgColor: Colors.transparent,
                            textColor: Colors.white,
                            onTap: const LoginPage(),
                            border: Border.all(color: Colors.white, width: 1),
                          ),
                          SizedBox(height: 20),
                          WelcomeButton(
                            text: "Sign up",
                            height: 54,
                            bgColor: Colors.white,
                            textColor: Color(0xFF123C18),
                            onTap: const SignupPage(),
                          ),
                          SizedBox(height: 28),
                          RichText(
                            text: TextSpan(
                              text: "socials",
                              style: TextStyle(
                                fontSize: 12,
                                fontFamily: "Montserrat",
                                fontVariations: [FontVariation('wght', 500)],
                              ),
                            ),
                          ),
                          SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              FaIcon(
                                FontAwesomeIcons.facebook,
                                size: 30,
                                color: Colors.white,
                              ),
                              SizedBox(width: 17),
                              FaIcon(
                                FontAwesomeIcons.instagram,
                                size: 30,
                                color: Colors.white,
                              ),
                              SizedBox(width: 17),
                              FaIcon(
                                FontAwesomeIcons.twitter,
                                size: 30,
                                color: Colors.white,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
