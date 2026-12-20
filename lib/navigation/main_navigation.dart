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

        // ── Body: directional fade+slide ────────────────────────────────
        body: AnimatedSwitcher(
          duration: const Duration(milliseconds: 380),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          transitionBuilder: (child, anim) {
            final incoming = child.key == ValueKey(_cur);
            final dx = goRight ? 0.05 : -0.05;
            return FadeTransition(
              opacity: anim,
              child: SlideTransition(
                position:
                    Tween<Offset>(
                      begin: Offset(incoming ? dx : -dx, 0),
                      end: Offset.zero,
                    ).animate(
                      CurvedAnimation(parent: anim, curve: Curves.easeOutCubic),
                    ),
                child: child,
              ),
            );
          },
          child: KeyedSubtree(key: ValueKey(_cur), child: _pages[_cur]),
        ),

        // ── Create button: grows into a labelled pill on the Tasks tab ───
        floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,

        floatingActionButton: AnimatedContainer(
          duration: const Duration(milliseconds: 400),
          curve: Curves.easeOut,
          width: _cur == 1 ? 140 : 56,
          height: 56,
          decoration: BoxDecoration(
            color: tabColor(context, _cur),
            borderRadius: BorderRadius.circular(_cur == 1 ? 28 : 16),
          ),
          child: _cur == 1
              ? const Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.add),
                    SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        "Create",
                        softWrap: false,
                        overflow: TextOverflow.clip,
                      ),
                    ),
                  ],
                )
              : const Icon(Icons.add),
        ),

        bottomNavigationBar: AnimatedSlide(
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOutCubic,
          offset: _navVisible ? Offset.zero : const Offset(0, 1.5),
          child: SafeArea(
            minimum: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: SpringFloatingNavBar(currentIndex: _cur, onTap: _nav),
          ),
        ),
      ),
    );
  }
}
