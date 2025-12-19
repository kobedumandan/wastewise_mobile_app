import 'package:flutter/material.dart';
import 'package:wastewise/components/my_scaffold.dart';
import 'package:wastewise/components/welcome_button.dart';
import 'package:wastewise/pages/login_page.dart';
import 'package:wastewise/pages/welcome.dart';

class WelcomeScreenCollector extends StatelessWidget {
  const WelcomeScreenCollector({super.key});

  @override
  Widget build(BuildContext context) {
    return MyScaffold(
      showAppBar: false,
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
                      false,
                      true,
                    ], 
                    onPressed: (int index) {
                      if (index == 0) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const WelcomeScreen(),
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
                            color: Colors.white,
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
                            color: Color(0xFF123C18),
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
                            text: "Collector",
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
