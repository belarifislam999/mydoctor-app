import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class AppLogo extends StatelessWidget {
  const AppLogo({
    super.key,
    this.size = 82,
    this.showWordmark = true,
    this.textColor = Colors.white,
  });

  final double size;
  final bool showWordmark;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SvgPicture.asset(
          'assets/branding/mydoctor_logo.svg',
          width: size,
          height: size,
        ),
        if (showWordmark) ...[
          const SizedBox(height: 10),
          Text(
            'My Doctor',
            style: TextStyle(
              color: textColor,
              fontSize: size * 0.28,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ],
    );
  }
}
