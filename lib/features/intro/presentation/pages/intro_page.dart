import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/di/injector.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/intro_store.dart';

/// Three intro slides shown once, on the first launch after install: logo on top, an illustration with a
/// short message, Skip and Next (Get Started on the last one).
class IntroPage extends StatefulWidget {
  const IntroPage({super.key});

  @override
  State<IntroPage> createState() => _IntroPageState();
}

class _Slide {
  const _Slide({
    required this.title,
    required this.text,
    required this.icon,
    required this.badgeA,
    required this.badgeB,
    required this.accent,
  });

  final String title;
  final String text;
  final IconData icon;
  final IconData badgeA;
  final IconData badgeB;
  final Color accent;
}

class _IntroPageState extends State<IntroPage> {
  static const List<_Slide> _slides = <_Slide>[
    _Slide(
      title: 'Manage orders in real time',
      text: 'Accept, pack and ship every order the moment it arrives, and open or pause your store with one tap.',
      icon: Icons.receipt_long_outlined,
      badgeA: Icons.notifications_active_outlined,
      badgeB: Icons.local_shipping_outlined,
      accent: AppColors.primary,
    ),
    _Slide(
      title: 'Keep your catalogue and stock in order',
      text: 'Add products, update prices and track inventory, so customers always see what you actually have.',
      icon: Icons.inventory_2_outlined,
      badgeA: Icons.sell_outlined,
      badgeB: Icons.warehouse_outlined,
      accent: AppColors.products,
    ),
    _Slide(
      title: 'Track earnings and get paid',
      text: 'See your wallet, request withdrawals to your bank account and follow every payout in one place.',
      icon: Icons.account_balance_wallet_outlined,
      badgeA: Icons.trending_up,
      badgeB: Icons.account_balance_outlined,
      accent: AppColors.inventory,
    ),
  ];

  final PageController _controller = PageController();
  int _page = 0;

  bool get _last => _page == _slides.length - 1;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Skip or Get Started: remember it, then on to login (the router sends a signed-in vendor to the dashboard).
  Future<void> _finish() async {
    await sl<IntroStore>().markSeen();
    if (mounted) context.go(AppRoutes.login);
  }

  void _next() {
    if (_last) {
      _finish();
    } else {
      _controller.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Logo on top, Skip on the right.
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 8, 0),
              child: Row(
                children: [
                  const SizedBox(width: 64),
                  Expanded(
                    child: Center(child: Image.asset('assets/images/logo.png', height: 40, filterQuality: FilterQuality.high)),
                  ),
                  SizedBox(
                    width: 64,
                    child: _last
                        ? const SizedBox.shrink()
                        : TextButton(
                            onPressed: _finish,
                            child: const Text('Skip', style: TextStyle(fontWeight: FontWeight.w600, color: AppColors.slate500)),
                          ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _controller,
                itemCount: _slides.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (_, i) => _SlideView(slide: _slides[i]),
              ),
            ),
            // Dots
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < _slides.length; i++)
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: i == _page ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: i == _page ? AppColors.primary : AppColors.line,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 22, 24, 24),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _next,
                  child: Text(_last ? 'Get Started' : 'Next'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SlideView extends StatelessWidget {
  const _SlideView({required this.slide});
  final _Slide slide;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28),
      child: Column(
        children: [
          Expanded(child: Center(child: _Illustration(slide: slide))),
          Text(
            slide.title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: AppColors.slate900, height: 1.25),
          ),
          const SizedBox(height: 12),
          Text(
            slide.text,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 15, color: AppColors.slate500, height: 1.5),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}

/// A drawn illustration (no image file): soft circles, a white card with the main icon and two floating badges.
class _Illustration extends StatelessWidget {
  const _Illustration({required this.slide});
  final _Slide slide;

  Widget _badge(IconData icon, Color color) => Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.borderHeader),
          boxShadow: const [BoxShadow(color: Color(0x1A0F172A), blurRadius: 16, offset: Offset(0, 6))],
        ),
        child: Icon(icon, size: 26, color: color),
      );

  @override
  Widget build(BuildContext context) {
    final accent = slide.accent;
    return LayoutBuilder(
      builder: (context, c) {
        final size = (c.maxHeight < c.maxWidth ? c.maxHeight : c.maxWidth).clamp(180.0, 300.0).toDouble();
        return SizedBox(
          width: size,
          height: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: size,
                height: size,
                decoration: BoxDecoration(shape: BoxShape.circle, color: accent.withValues(alpha: 0.08)),
              ),
              Container(
                width: size * 0.74,
                height: size * 0.74,
                decoration: BoxDecoration(shape: BoxShape.circle, color: accent.withValues(alpha: 0.12)),
              ),
              Container(
                width: size * 0.46,
                height: size * 0.46,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(size * 0.1),
                  border: Border.all(color: AppColors.borderHeader),
                  boxShadow: const [BoxShadow(color: Color(0x240F172A), blurRadius: 28, offset: Offset(0, 12))],
                ),
                child: Icon(slide.icon, size: size * 0.24, color: accent),
              ),
              Positioned(top: size * 0.08, right: size * 0.04, child: _badge(slide.badgeA, accent)),
              Positioned(bottom: size * 0.1, left: size * 0.02, child: _badge(slide.badgeB, AppColors.slate700)),
            ],
          ),
        );
      },
    );
  }
}
