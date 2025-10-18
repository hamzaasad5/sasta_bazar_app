import 'package:flutter/material.dart';

class SastaBazarLogo extends StatelessWidget {
  final double? height;
  final double? width;
  final Color? color;
  final BoxFit fit;

  const SastaBazarLogo({
    super.key,
    this.height,
    this.width,
    this.color,
    this.fit = BoxFit.contain,
  });

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/images/sasta_bazar_logo.png',
      height: height,
      width: width,
      fit: fit,
      color: color,
      // Add cacheWidth and cacheHeight for better web performance
      cacheWidth: width?.toInt(),
      cacheHeight: height?.toInt(),
      // Add filterQuality for sharper images
      filterQuality: FilterQuality.high,
      errorBuilder: (context, error, stackTrace) {
        // Enhanced fallback for web
        print('Logo loading error: $error');
        return Container(
          height: height ?? 50,
          width: width ?? 50,
          decoration: BoxDecoration(
            color: Colors.amber,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.amber.shade300, width: 2),
          ),
          child: const Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  'SB',
                  style: TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                Text(
                  'Logo',
                  style: TextStyle(
                    color: Colors.black,
                    fontSize: 8,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
