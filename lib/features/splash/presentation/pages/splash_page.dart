import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Shown while the saved login is being checked; the router then moves on by itself
/// (dashboard if signed in, login if not).
///
/// Same layout as the Taksh shopping app's loading page (soft gradient page, corner glows, logo on a
/// white card, three pills, loading bar), in the vendor orange theme.
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  /// Fade and slide in, starting after [from] (0..1 of the whole animation).
  Widget _in(double from, Widget child, {double dy = 18}) {
    final a = CurvedAnimation(parent: _c, curve: Interval(from, 1, curve: Curves.easeOutCubic));
    return AnimatedBuilder(
      animation: a,
      builder: (_, __) => Opacity(
        opacity: a.value,
        child: Transform.translate(offset: Offset(0, (1 - a.value) * dy), child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFF4E6), Colors.white, Color(0xFFFFF4E6)],
            stops: [0, 0.55, 1],
          ),
        ),
        child: Stack(
          children: [
            const Positioned(top: -90, right: -70, child: _Glow(size: 260, color: Color(0x33F49A00))),
            const Positioned(bottom: -110, left: -80, child: _Glow(size: 300, color: Color(0x33F49A00))),
            SafeArea(
              child: Column(
                children: [
                  const Spacer(flex: 4),
                  _in(
                    0,
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 40),
                      padding: const EdgeInsets.fromLTRB(26, 28, 26, 22),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(color: AppColors.line),
                        boxShadow: const [BoxShadow(color: Color(0x26F49A00), blurRadius: 40, offset: Offset(0, 16))],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Image.asset('assets/images/logo.png', filterQuality: FilterQuality.high, fit: BoxFit.contain),
                          const SizedBox(height: 12),
                          const Text(
                            'Vendor Panel',
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.slate500),
                          ),
                        ],
                      ),
                    ),
                    dy: -16,
                  ),
                  const SizedBox(height: 28),
                  _in(
                    0.3,
                    const Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _Offer(icon: Icons.view_in_ar_outlined, label: 'Products', color: Color(0xFF7C3AED)),
                        _Offer(icon: Icons.assignment_outlined, label: 'Orders', color: AppColors.primary),
                        _Offer(icon: Icons.account_balance_wallet_outlined, label: 'Payouts', color: Color(0xFF16A34A)),
                      ],
                    ),
                  ),
                  const Spacer(flex: 5),
                  _in(0.5, const _LoadingBar()),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({required this.size, required this.color});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(colors: [color, color.withAlpha(0)]),
      ),
    );
  }
}

class _Offer extends StatelessWidget {
  const _Offer({required this.icon, required this.label, required this.color});
  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 6, 14, 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: AppColors.line),
        boxShadow: const [BoxShadow(color: Color(0x0F0F172A), blurRadius: 8, offset: Offset(0, 3))],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(color: color.withAlpha(28), shape: BoxShape.circle),
            child: Icon(icon, size: 15, color: color),
          ),
          const SizedBox(width: 7),
          Text(label, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: AppColors.slate900)),
        ],
      ),
    );
  }
}

class _LoadingBar extends StatelessWidget {
  const _LoadingBar();

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: 150,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: const LinearProgressIndicator(
              minHeight: 6,
              color: AppColors.primary,
              backgroundColor: AppColors.primarySoft,
            ),
          ),
        ),
        const SizedBox(height: 10),
        const Text('Getting things ready…', style: TextStyle(fontSize: 12, color: AppColors.slate500)),
      ],
    );
  }
}
