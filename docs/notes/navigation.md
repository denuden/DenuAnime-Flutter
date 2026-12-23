# Drawer navigation (how it works)

- **`MainShell` owns the one drawer** and an `IndexedStack` of pages (Home, Favorites, Recents). Pages get `onOpenMenu` and have their own `Scaffold` and app bar, without a drawer.
- **Pages are built on first open, then kept** (`_openedPages`), so nothing loads early and scroll position and grid/list choice survive. `TickerMode` stops animations on hidden pages.
- **One `PrimaryScrollController` per page.** With the route's shared one, an iOS status bar tap would scroll the hidden pages too.
- **Back:** one `PopScope`: close the drawer, then go Home, then leave. It has to handle the open drawer itself, because `canPop: false` wins over the drawer's own back handling.
- **Sign-out dialog and errors live in the shell**, so they show from every page. The shell ignores a loading state with no user: that is a guest signing in from `LoginView` above it, not a sign-out.
- **Guests:** `LandingView` pushes the shell. After signing in, `AuthGate` pops back to the first route, which is then a new shell.
- **Drawer swipe:** `drawerEdgeDragWidth` adds the system gesture inset, because Android's back gesture takes the very edge.
- **Large text:** the drawer header has a fixed height, so its text shrinks to fit. For heights that depend on text, scale the real font size (`scale(12) / 12`): Android 14+ scales large sizes less, so `scale(36)` was too small on Home.
