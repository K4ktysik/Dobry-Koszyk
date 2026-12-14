import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'data/providers.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/pantry/pantry_screen.dart';
import 'features/plan/generate_screen.dart';
import 'features/plan/plan_screen.dart';
import 'features/profile/profile_screen.dart';
import 'features/promotions/promotions_screen.dart';
import 'features/recipe/recipe_screen.dart';
import 'features/shell/home_shell.dart';
import 'features/profile/excluded_screen.dart';
import 'features/profile/premium_screen.dart';
import 'features/profile/spending_screen.dart';
import 'features/shopping/receipt_screen.dart';
import 'features/shopping/shopping_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(sessionProvider, (_, _) => refresh.value++);
  ref.onDispose(refresh.dispose);
  return GoRouter(
    initialLocation: '/plan',
    refreshListenable: refresh,
    redirect: (context, state) {
      final session = ref.read(sessionProvider);
      final profile = session.value;
      if (profile == null) return null; // splash/loading handled by screens
      final done = profile['preferences']['onboarding_completed'] == true;
      final loc = state.matchedLocation;
      if (!done && loc != '/onboarding' && loc != '/generate') return '/onboarding';
      return null;
    },
    routes: [
      GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingScreen()),
      GoRoute(path: '/settings/planning', builder: (_, _) => const OnboardingScreen(editMode: true)),
      GoRoute(
        path: '/generate',
        builder: (_, s) => GenerateScreen(mode: s.uri.queryParameters['mode']),
      ),
      GoRoute(
        path: '/recipes',
        builder: (_, s) => RecipesScreen(favoritesOnly: s.uri.queryParameters['favorites'] == '1'),
      ),
      GoRoute(
        path: '/recipes/:id',
        builder: (_, s) => RecipeScreen(
          id: int.parse(s.pathParameters['id']!),
          servings: int.tryParse(s.uri.queryParameters['servings'] ?? ''),
        ),
      ),
      GoRoute(
        path: '/receipt',
        builder: (_, s) => ReceiptScreen(serverReceiptId: int.tryParse(s.uri.queryParameters['tg'] ?? '')),
      ),
      GoRoute(path: '/premium', builder: (_, _) => const PremiumScreen()),
      GoRoute(path: '/spending', builder: (_, _) => const SpendingScreen()),
      GoRoute(path: '/excluded', builder: (_, _) => const ExcludedScreen()),
      GoRoute(
        path: '/plans/:id',
        builder: (_, s) => PlanByIdScreen(id: int.parse(s.pathParameters['id']!)),
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => HomeShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [GoRoute(path: '/plan', builder: (_, _) => const PlanScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: '/shopping', builder: (_, _) => const ShoppingScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: '/pantry', builder: (_, _) => const PantryScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: '/promotions', builder: (_, _) => const PromotionsScreen())],
          ),
          StatefulShellBranch(
            routes: [GoRoute(path: '/profile', builder: (_, _) => const ProfileScreen())],
          ),
        ],
      ),
    ],
  );
});
