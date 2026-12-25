import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/shop_art.dart';

/// Shown while the saved login is being checked; the router then moves on by itself
/// (dashboard if signed in, login if not).
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> with TickerProviderStateMixin {
  late final AnimationController _intro =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..forward();
  late final AnimationController _pulse =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat(reverse: true);

  @override
  void dispose() {
    _intro.dispose();
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pop = CurvedAnimation(parent: _intro, curve: Curves.easeOutBack);
    final fade = CurvedAnimation(parent: _intro, curve: const Interval(0.3, 1, curve: Curves.easeOut));
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.white, Color(0xFFE5F5FC), Color(0xFFBDE7F8)],
            ),
          ),
          child: Stack(
            children: [
              Positioned(top: -90, right: -70, child: _circle(240, 0.14)),
              Positioned(bottom: -110, left: -80, child: _circle(300, 0.18)),
              SafeArea(
                child: Center(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ScaleTransition(
                          scale: pop,
                          child: AnimatedBuilder(
                            animation: _pulse,
                            builder: (_, child) => Container(
                              padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 24),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(32),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.primary.withValues(alpha: 0.18 + 0.18 * _pulse.value),
                                    blurRadius: 26 + 22 * _pulse.value,
                                    offset: const Offset(0, 10),
                                  ),
                                ],
                              ),
                              child: child,
                            ),
                            child: Image.asset('assets/images/logo.png', width: 180),
                          ),
                        ),
                        const SizedBox(height: 28),
                        FadeTransition(
                          opacity: fade,
                          child: const Column(
                            children: [
                              ShopArt(width: 170),
                              SizedBox(height: 18),
                              Text('Vendor Panel',
                                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.slate900)),
                              SizedBox(height: 4),
                              Text('Grow your business with Taksh',
                                  style: TextStyle(fontSize: 13, color: AppColors.slate700)),
                              SizedBox(height: 28),
                              SizedBox(
                                width: 140,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.all(Radius.circular(3)),
                                  child: LinearProgressIndicator(
                                    minHeight: 5,
                                    color: AppColors.primary,
                                    backgroundColor: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _circle(double size, double alpha) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: AppColors.primary.withValues(alpha: alpha)),
      );
}
