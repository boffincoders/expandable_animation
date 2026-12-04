// ExpandableAnimation in an app routed with go_router: bottom navigation
// tabs built with StatefulShellRoute, one tab expanding over the whole app
// and one expanding inside its own tab.
//
// Run it with:
//   flutter run -t lib/go_router_example.dart

import 'package:expandable_animation/expandable_animation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

void main() => runApp(GoRouterExampleApp());

/// Number of cards on each tab.
const int _cardCount = 6;

/// The app: a [GoRouter] with two tabs and a regular detail page.
class GoRouterExampleApp extends StatelessWidget {
  /// Creates the app. Each instance owns its router.
  GoRouterExampleApp({super.key, String initialLocation = '/discover'})
      : _router = _createRouter(initialLocation);

  final GoRouter _router;

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'expandable_animation with go_router',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      routerConfig: _router,
    );
  }
}

GoRouter _createRouter(String initialLocation) {
  return GoRouter(
    initialLocation: initialLocation,
    routes: <RouteBase>[
      StatefulShellRoute.indexedStack(
        builder: (BuildContext context, GoRouterState state,
                StatefulNavigationShell shell) =>
            _TabScaffold(shell: shell),
        branches: <StatefulShellBranch>[
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/discover',
                builder: (BuildContext context, GoRouterState state) =>
                    const _DiscoverTab(),
                routes: <RouteBase>[
                  // A regular page, reachable by URL, for content that
                  // needs a link of its own.
                  GoRoute(
                    path: 'item/:id',
                    builder: (BuildContext context, GoRouterState state) =>
                        _ItemPage(id: int.parse(state.pathParameters['id']!)),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: <RouteBase>[
              GoRoute(
                path: '/library',
                builder: (BuildContext context, GoRouterState state) =>
                    const _LibraryTab(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}

/// The shell: the current tab above a bottom navigation bar.
class _TabScaffold extends StatelessWidget {
  const _TabScaffold({required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: shell,
      bottomNavigationBar: NavigationBar(
        selectedIndex: shell.currentIndex,
        onDestinationSelected: (int index) =>
            shell.goBranch(index, initialLocation: index == shell.currentIndex),
        destinations: const <NavigationDestination>[
          NavigationDestination(icon: Icon(Icons.explore), label: 'Discover'),
          NavigationDestination(
              icon: Icon(Icons.library_books), label: 'Library'),
        ],
      ),
    );
  }
}

/// Discover: cards expand over the whole app, bottom bar included (the
/// default, `useRootNavigator: true`).
class _DiscoverTab extends StatelessWidget {
  const _DiscoverTab();

  @override
  Widget build(BuildContext context) {
    return _CardList(
      title: 'Discover',
      useRootNavigator: true,
      detailBuilder: (BuildContext context, int i) => _Detail(
        index: i,
        footer: Builder(
          builder: (BuildContext context) => FilledButton(
            // The expanded view is a route without a page: navigating by URL
            // removes it only if the page under it goes too, and the shell
            // page stays. Collapse first, then navigate.
            onPressed: () async {
              final GoRouter router = GoRouter.of(context);
              await ExpandableAnimation.of(context).collapse();
              router.go('/discover/item/$i');
            },
            child: const Text('Open as a page'),
          ),
        ),
      ),
    );
  }
}

/// Library: cards expand inside the tab (`useRootNavigator: false`), so the
/// bottom bar stays visible and switching tabs keeps the view open.
class _LibraryTab extends StatelessWidget {
  const _LibraryTab();

  @override
  Widget build(BuildContext context) {
    return _CardList(
      title: 'Library',
      useRootNavigator: false,
      detailBuilder: (BuildContext context, int i) => _Detail(index: i),
    );
  }
}

class _CardList extends StatelessWidget {
  const _CardList({
    required this.title,
    required this.useRootNavigator,
    required this.detailBuilder,
  });

  final String title;
  final bool useRootNavigator;
  final Widget Function(BuildContext context, int index) detailBuilder;

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: _cardCount,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (BuildContext context, int i) => ExpandableAnimation(
          useRootNavigator: useRootNavigator,
          borderRadius: BorderRadius.circular(20),
          collapsedColor: colors.primaryContainer,
          expandedColor: colors.surface,
          semanticLabel: 'Open $title item ${i + 1}',
          expandedBuilder: (BuildContext context) => detailBuilder(context, i),
          child: SizedBox(
            height: 96,
            child: Center(
              child: Text('$title item ${i + 1}',
                  style: Theme.of(context).textTheme.titleMedium),
            ),
          ),
        ),
      ),
    );
  }
}

/// The expanded view of a card.
class _Detail extends StatelessWidget {
  const _Detail({required this.index, this.footer});

  final int index;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return Material(
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                tooltip: 'Close',
                icon: const Icon(Icons.close),
                onPressed: () => ExpandableAnimation.of(context).collapse(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text('Details of item ${index + 1}',
                  style: Theme.of(context).textTheme.headlineSmall),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 24),
              child: Text('Pull down, press back or tap close to collapse.'),
            ),
            if (footer case final Widget footer)
              Padding(padding: const EdgeInsets.all(24), child: footer),
          ],
        ),
      ),
    );
  }
}

/// A regular go_router page for an item.
class _ItemPage extends StatelessWidget {
  const _ItemPage({required this.id});

  final int id;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Item ${id + 1}')),
      body: Center(child: Text('Item ${id + 1} as a page')),
    );
  }
}
