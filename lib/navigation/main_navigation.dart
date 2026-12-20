import './navbar.dart';
import '../utility.dart';
import '../pages/cards.dart';
import '../pages/docs.dart';
import '../pages/home.dart';
import '../pages/team.dart';
import '../pages/tasks.dart';
import 'package:flutter/material.dart';

class MainNavigationScreen extends StatefulWidget {
  const MainNavigationScreen({super.key});
  @override
  State<MainNavigationScreen> createState() => _MainNavState();
}

class _MainNavState extends State<MainNavigationScreen> {
  /// Distance the user has to scroll down, without scrolling back up,
  /// before the navbar hides.
  static const double _hideThreshold = 40;

  /// Distance the user has to scroll up before the navbar comes back.
  static const double _showThreshold = 10;

  static const Duration _fabDuration = Duration(milliseconds: 350);
  static const Curve _fabCurve = Curves.easeOutCubic;

  int _cur = 0, _prev = 0;

  // One controller per page. A single shared controller ends up attached to
  // two scroll views while the AnimatedSwitcher cross-fades between pages,
  // and reading `offset` then throws.
  late final List<ScrollController> _scrollControllers;
  late final List<Widget> _pages;

  double _lastOffset = 0;
  double _scrollDelta = 0;
  bool _navVisible = true;

  void _onScroll(int page) {
    final controller = _scrollControllers[page];
    if (page != _cur || !controller.hasClients) return;

    // The outgoing copy of a page can still be attached for a moment during
    // the page transition, so always read the newest position.
    final currentOffset = controller.positions.last.pixels;
    final delta = currentOffset - _lastOffset;
    _lastOffset = currentOffset;

    // Accumulate movement in one direction; reset when it changes.
    if (delta.sign != _scrollDelta.sign) _scrollDelta = 0;
    _scrollDelta += delta;

    if (_scrollDelta > _hideThreshold && _navVisible) {
      setState(() => _navVisible = false);
    } else if ((_scrollDelta < -_showThreshold || currentOffset <= 0) &&
        !_navVisible) {
      setState(() => _navVisible = true);
    }
  }

  static const _titles = ['Home', 'Tasks', 'Team', 'Cards', 'Docs'];

  @override
  void initState() {
    super.initState();

    _scrollControllers = List.generate(_titles.length, (i) {
      return ScrollController()..addListener(() => _onScroll(i));
    });

    _pages = [
      HomePage(onNavigate: _nav, controller: _scrollControllers[0]),
      TasksPage(onNavigate: _nav, controller: _scrollControllers[1]),
      TeamPage(onNavigate: _nav, controller: _scrollControllers[2]),
      CardsPage(onNavigate: _nav, controller: _scrollControllers[3]),
      DocsPage(onNavigate: _nav, controller: _scrollControllers[4]),
    ];
  }

  @override
  void dispose() {
    for (final controller in _scrollControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  void _nav(int i) {
    if (_cur == i) return;
    setState(() {
      _prev = _cur;
      _cur = i;
      // A new page starts at the top, so the navbar has to be visible again,
      // otherwise a back press while it is hidden leaves it stuck off screen.
      _navVisible = true;
      _lastOffset = 0;
      _scrollDelta = 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final goRight = _cur > _prev;

    return PopScope(
      canPop: _cur == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _nav(0);
      },
      child: Scaffold(
        extendBody: true,
        backgroundColor: Theme.of(context).colorScheme.surface,

        // ── AppBar with animated title ──────────────────────────────────
        appBar: AppBar(
          surfaceTintColor: cs.primaryContainer,
          title: AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            transitionBuilder: (child, anim) => FadeTransition(
              opacity: anim,
              child: SlideTransition(
                position:
                    Tween<Offset>(
                      begin: const Offset(0, .4),
                      end: Offset.zero,
                    ).animate(
                      CurvedAnimation(parent: anim, curve: Curves.easeOutBack),
                    ),
                child: child,
              ),
            ),
            child: Column(
              key: ValueKey(_cur),
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _titles[_cur],
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ],
            ),
          ),
          centerTitle: true,
          scrolledUnderElevation: 1,
        ),

        // ── Body: directional fade-through ──────────────────────────────
        // The old page fades out over the first third and the new one fades
        // in after it, so the two opaque pages never show through each other.
        body: AnimatedSwitcher(
          duration: const Duration(milliseconds: 320),
          transitionBuilder: (child, anim) {
            final incoming = child.key == ValueKey(_cur);
            final dx = goRight ? 0.04 : -0.04;
            final opacity = CurvedAnimation(
              parent: anim,
              curve: incoming
                  ? const Interval(0.3, 1, curve: Curves.easeOut)
                  : const Interval(0.7, 1, curve: Curves.easeIn),
            );
            final slide = CurvedAnimation(
              parent: anim,
              curve: incoming ? Curves.easeOutCubic : Curves.easeInCubic,
            );
            return FadeTransition(
              opacity: opacity,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: Offset(incoming ? dx : -dx, 0),
                  end: Offset.zero,
                ).animate(slide),
                child: child,
              ),
            );
          },
          child: KeyedSubtree(key: ValueKey(_cur), child: _pages[_cur]),
        ),

        // ── Create button: grows into a labelled pill on the Tasks tab ───
        floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,

        floatingActionButton: AnimatedContainer(
          duration: _fabDuration,
          curve: _fabCurve,
          width: _cur == 1 ? 140 : 56,
          height: 56,
          decoration: BoxDecoration(
            color: tabColor(context, _cur),
            borderRadius: BorderRadius.circular(_cur == 1 ? 28 : 16),
          ),
          // The label grows and fades on the same curve as the button, so it
          // is never cut off or squeezed while the width animates.
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: _cur == 1 ? 1 : 0),
            duration: _fabDuration,
            curve: _fabCurve,
            builder: (context, t, label) => Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.add),
                ClipRect(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    widthFactor: t,
                    child: Opacity(opacity: t, child: label),
                  ),
                ),
              ],
            ),
            child: const Padding(
              padding: EdgeInsets.only(left: 6),
              child: Text("Create", softWrap: false),
            ),
          ),
        ),

        bottomNavigationBar: AnimatedSlide(
          duration: const Duration(milliseconds: 420),
          curve: _navVisible ? Curves.easeOutCubic : Curves.easeInCubic,
          offset: _navVisible ? Offset.zero : const Offset(0, 1.5),
          child: SafeArea(
            minimum: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: RepaintBoundary(
              child: SpringFloatingNavBar(currentIndex: _cur, onTap: _nav),
            ),
          ),
        ),
      ),
    );
  }
}
