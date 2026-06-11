import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/connectivity_service.dart';

/// A widget that wraps a [child] and overlays a persistent amber banner
/// at the top of the screen when the device has no internet connection.
///
/// The banner disappears automatically as soon as connectivity is restored.
///
/// Usage:
///   OfflineBannerWrapper(child: YourScreen())
class OfflineBannerWrapper extends StatefulWidget {
  final Widget child;

  const OfflineBannerWrapper({super.key, required this.child});

  @override
  State<OfflineBannerWrapper> createState() => _OfflineBannerWrapperState();
}

class _OfflineBannerWrapperState extends State<OfflineBannerWrapper>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, -1),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ConnectivityService>(
      builder: (context, connectivity, _) {
        // Animate banner in/out based on connectivity
        if (connectivity.isOffline) {
          _controller.forward();
        } else {
          _controller.reverse();
        }

        return Stack(
          children: [
            // ── Main Content ──────────────────────────────
            widget.child,

            // ── Offline Banner ────────────────────────────
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SlideTransition(
                position: _slideAnimation,
                child: _OfflineBannerContent(isOffline: connectivity.isOffline),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// The actual banner content — separated for clean rebuild control.
class _OfflineBannerContent extends StatelessWidget {
  final bool isOffline;

  const _OfflineBannerContent({required this.isOffline});

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;

    return Material(
      color: Colors.transparent,
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.only(
          top: topPadding + 8,
          bottom: 10,
          left: 16,
          right: 16,
        ),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              const Color(0xFFE65100).withOpacity(0.97),
              const Color(0xFFF57C00).withOpacity(0.97),
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            const Icon(
              Icons.wifi_off_rounded,
              color: Colors.white,
              size: 18,
            ),
            const SizedBox(width: 10),
            const Expanded(
              child: Text(
                'You are offline — viewing cached data. Changes will sync when reconnected.',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
