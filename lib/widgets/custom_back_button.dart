import 'package:flutter/material.dart';

class CustomBackButton extends StatelessWidget {
  final Color? color;
  const CustomBackButton({super.key, this.color});

  @override
  Widget build(BuildContext context) {
    // If explicit color provided, use it
    // Otherwise: detect AppBar color to pick white (dark bg) or dark green (light bg)
    Color arrowColor;
    if (color != null) {
      arrowColor = color!;
    } else {
      final appBarColor = AppBarTheme.of(context).backgroundColor 
          ?? Theme.of(context).appBarTheme.backgroundColor;
      
      // Use foregroundColor if set explicitly on this AppBar
      final foreground = AppBarTheme.of(context).foregroundColor;
      if (foreground != null) {
        arrowColor = foreground;
      } else if (appBarColor != null) {
        // Compute luminance: dark bg -> white arrow, light bg -> dark green arrow
        final luminance = appBarColor.computeLuminance();
        arrowColor = luminance < 0.4 ? Colors.white : const Color(0xFF1E6F5C);
      } else {
        // Fallback: use theme brightness
        arrowColor = Theme.of(context).brightness == Brightness.dark
            ? Colors.white
            : const Color(0xFF1E6F5C);
      }
    }

    return IconButton(
      icon: Icon(Icons.arrow_back_ios_new_rounded, size: 20, color: arrowColor),
      onPressed: () {
        if (Navigator.canPop(context)) {
          Navigator.pop(context);
        } else {
          Navigator.pushReplacementNamed(context, '/home');
        }
      },
    );
  }
}
