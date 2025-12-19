import 'package:flutter/material.dart';
import 'package:wastewise/main.dart';

class MyScaffold extends StatelessWidget {
  final Widget? child;
  final Widget? bottomNavigationBar;
  final PreferredSizeWidget? appBar;
  final bool showAppBar;
  final bool? isRecycler;
  final bool showTitle;
  final Color? appbarColor;
  final String? title;
  final bool automaticallyImplyLeading;
  final bool useColorBackground;

  const MyScaffold({
    super.key,
    this.child,
    this.bottomNavigationBar,
    this.appBar,
    this.showAppBar = true,
    this.title,
    this.isRecycler,
    this.showTitle = true,
    this.appbarColor,
    this.automaticallyImplyLeading = false,
    this.useColorBackground = false,
  });

  @override
  Widget build(BuildContext context) {
    final themeNotifier = ThemeProvider.of(context);
    final isDark = themeNotifier.themeMode == ThemeMode.dark;

    final defaultAppBar = AppBar(
      automaticallyImplyLeading: automaticallyImplyLeading,
      title: Text(
        showTitle ? title ?? "" : "",
        style: TextStyle(
          color: isDark ? Colors.white : const Color(0xff123c18),
          fontFamily: "Poppins",
          fontWeight: FontWeight.w600,
        ),
      ),
      backgroundColor:
          appbarColor ?? (isDark ? const Color(0xff111111) : Colors.white),
      foregroundColor: isDark ? Colors.white : const Color(0xff123c18),
      centerTitle: true,
      elevation: 0,
      iconTheme: IconThemeData(color: isDark ? Colors.white : Colors.white),
    );

    return Scaffold(
      appBar: showAppBar ? (appBar ?? defaultAppBar) : null,
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          Container(
            width: double.infinity,
            height: double.infinity,
            decoration: BoxDecoration(
              color: useColorBackground
                  ? isDark ? const Color(0xff111111) : Colors.white
                  : null, // no color when image is used
              image: useColorBackground
                  ? null // no image when color is used
                  : DecorationImage(
                      image: AssetImage(
                        isRecycler == true
                            ? "assets/bg_gradient1.png"
                            : "assets/welcome_collector5.png",
                      ),
                      fit: BoxFit.cover,
                    ),
            ),
          ),
          SafeArea(bottom: false, child: child!),
        ],
      ),
      bottomNavigationBar: bottomNavigationBar,
    );
  }
}
