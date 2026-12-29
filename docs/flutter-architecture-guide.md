# Flutter Architecture Guide for Solo Contractors

**A pragmatic approach to clean-ish architecture without over-engineering**

---

## Table of Contents

1. [Core Philosophy](#core-philosophy)
2. [Folder Structure](#folder-structure)
3. [Where Does This File Go?](#where-does-this-file-go)
4. [Boundary Rules](#boundary-rules)
5. [Folder Rules](#folder-rules)
6. [Decision Framework](#decision-framework)
7. [When to Add Layers](#when-to-add-layers)
8. [Warning Signs You're Over-Engineering](#warning-signs-youre-over-engineering)
9. [Warning Signs You Need More Structure](#warning-signs-you-need-more-structure)
10. [Scaling Strategies](#scaling-strategies)
11. [State Management Patterns](#state-management-patterns)
12. [Tooling and Enforcement](#tooling-and-enforcement)
13. [Migrating an Existing App](#migrating-an-existing-app)
14. [Planning for Other Developers](#planning-for-other-developers)
15. [Quick Reference Checklist](#quick-reference-checklist)

---

## Core Philosophy

### The Golden Rule
**Clean Architecture is about dependency direction, not folder structure.**

What matters:
- ✅ UI depends on state management (providers/BLoCs)
- ✅ State management depends on repositories
- ✅ Repositories depend on data sources (APIs, databases)
- ✅ Dependencies flow in one direction
- ✅ Features don't depend on each other

What doesn't matter:
- ❌ Having `domain/`, `data/`, `presentation/` folders inside every feature
- ❌ Separating `entities/` from `models/`
- ❌ Creating UseCase classes for every operation
- ❌ Matching tutorial folder structures exactly

### Key Insights
**You can always refactor toward complexity. You can rarely simplify from complexity.**

**A file lives with its narrowest consumer.** Used by one feature → it lives in that feature. Used by two or more → it moves up to `data/`, `services/`, or `shared/`.

**Rules that aren't enforced by tooling slowly stop being followed.** The important boundaries in this guide are checked automatically (see [Tooling and Enforcement](#tooling-and-enforcement)).

Start simple. Add layers when they solve real problems you're actually experiencing.

---

## Folder Structure

```
lib/
  main.dart
  routes/                         # Typed Routes stay Typed Routes
    app_router.dart
    route_names.dart              # Features import this, never each other's screens

  data/                           # Shared data: models, repositories, shared state
    core/
      api_client.dart
      local_db.dart
    auth/
      auth_repository.dart
      auth_providers.dart         # authRepositoryProvider, authStateProvider
    user/
      user.dart                   # Model + its enums (UserRole lives here)
      user_repository.dart
      user_providers.dart         # userRepositoryProvider, currentUserProvider
    orders/
      order.dart
      order_item.dart
      order_repository.dart
      order_providers.dart

  services/                       # Created on demand: cross-domain workflows
    checkout_service.dart

  features/                       # One folder per screen-area of the app
    auth/
      views/                      # Always present
        login_screen.dart
        signup_screen.dart
      providers/                  # Always present
        login_form_provider.dart
      widgets/                    # On demand
        login_form.dart
    profile/
      views/
        profile_screen.dart
        edit_profile_screen.dart
      providers/
        edit_profile_provider.dart
      widgets/
        profile_avatar.dart
      models/                     # On demand: UI-only models
        profile_form_data.dart

  shared/                         # Reusable UI and helpers
    widgets/
      loading_indicator.dart      # Loose until 2+ related files exist
      empty_state.dart
      buttons/                    # Category group (2+ files, one level only)
        primary_button.dart
        order_card_reorder_button.dart   # Owner goes in the file name
      order/                      # Component group used by 2+ features
        order_card.dart
        order_status_chip.dart
    theme/
      app_theme.dart
      app_colors.dart
    constants/
      api_constants.dart
    utils/
      validators.dart
      formatters.dart
      extensions.dart
    config/
      env_config.dart

test/                             # Mirrors lib/ exactly
```

### What Each Area Is For

| Folder | Holds | Never holds |
|--------|-------|-------------|
| `routes/` | Router config, route names, route guards | Screen logic |
| `data/core/` | API client, database, interceptors, storage setup | Anything domain-specific |
| `data/<domain>/` | Models, DTOs, repositories, providers that 2+ features read | Widgets, screen state, multi-domain workflows |
| `services/` | Logic that coordinates 2+ repositories | UI, raw API calls |
| `features/<name>/` | Screens, screen-level state, feature-only widgets and models | Anything another feature needs |
| `shared/` | Theme, generic widgets, domain widgets used by 2+ features, utils, config | Providers, repositories, feature logic |

### Why This Works

- **Changing a concept touches one folder.** `User`, its repository, and its shared providers all live in `data/user/`.
- **Features stay disposable.** Deleting a feature folder doesn't break anything else.
- **Shallow paths.** No file is more than three folders below `lib/`.
- **No guessing.** Every file type has exactly one valid home (see the next section).
- **Package-ready.** A `data/<domain>/` folder is already the shape of a package if you ever need to extract it.

---

## Where Does This File Go?

Walk down this list and stop at the first match.

| It's a... | Used by | Goes in |
|-----------|---------|---------|
| Screen | — | `features/<name>/views/` |
| Widget | One feature | `features/<name>/widgets/` |
| Widget | 2+ features | `shared/widgets/`, loose until there are 2+ related files, then one group folder by category (`buttons/`) or component (`order/`) |
| Model from the backend or storage | Anything | `data/<domain>/` |
| Model that only exists for the UI (form data, filter options) | One feature | `features/<name>/models/`, or inline in the provider file if small |
| Enum describing a domain concept (`UserRole`, `OrderStatus`) | Anything | Same file or folder as its model in `data/<domain>/` |
| Enum or constant with no domain meaning (`AppEnvironment`) | Anything | `shared/constants/` or `shared/config/` |
| Repository or repository provider | Anything | `data/<domain>/` |
| Provider for state that 2+ features read (current user, auth state, cart) | 2+ features | `data/<domain>/<domain>_providers.dart` |
| Provider for screen state (form, filters, pagination of one screen) | One feature | `features/<name>/providers/` |
| Logic that coordinates 2+ repositories | Anything | `services/` |
| API client, DB, interceptors | Anything | `data/core/` |
| Theme, formatter, validator, extension, env config | Anything | `shared/` |

### The Deletion Test (Tie-Breaker)

If you're unsure: **"If I deleted this feature, would this file go with it?"**

- **Yes** → it belongs in `features/<name>/`
- **No** → it belongs in `data/`, `services/`, or `shared/`

Example: `authStateProvider` is watched by the router to redirect logged-out users. Deleting the login screens wouldn't remove the need for it, so it lives in `data/auth/`. `loginFormProvider` only exists for the login screen, so it lives in `features/auth/providers/`.

### Promoting a File

When a second feature needs something that lives in another feature:

1. **Move it** to `data/`, `services/`, or `shared/` using your IDE's move refactor so imports update.
2. **Move its test** to the matching location under `test/`.
3. **Never** "just import it" from the other feature. That's the boundary script's job to catch, but don't rely on it.

---

## Boundary Rules

These are the dependency rules. They're what actually keeps the codebase maintainable as it grows.

| Folder | May import | Must not import |
|--------|-----------|-----------------|
| `features/<name>/` | `data/`, `services/`, `shared/`, `routes/route_names.dart` | **Any other feature** |
| `data/` | `data/` (incl. `core/`), `shared/constants/`, `shared/config/`, `shared/utils/` | `features/`, `services/`, `routes/`, Flutter UI (`material.dart`, `widgets.dart`) |
| `services/` | `data/`, `shared/` | `features/`, `routes/` |
| `shared/` | `data/` models (widgets only), other `shared/` | `features/`, `services/` |
| `routes/` | Everything it needs to build routes | — |

### Rules in Plain English

1. **Features never import other features.** If two features need the same thing, promote it.
2. **Features navigate by route name**, not by importing each other's screens. Only `routes/` imports screens.
3. **`data/` knows nothing about the UI.** No widgets, no `BuildContext`, no feature imports. This also makes extracting a domain into a package trivial later.
4. **`data/` providers never watch feature providers.** State flows from data to features, never the reverse.
5. **No barrel files** (`data/data.dart` that re-exports everything). They hide cross-boundary imports and make circular imports easy to create.
6. **Package imports only** (`package:my_app/data/user/user.dart`), never relative imports. This keeps imports greppable and makes the boundary check reliable.

---

## Folder Rules

### Depth

- **Maximum depth is `lib/<area>/<name>/<type>/file.dart`.** No folder sits more than three levels below `lib/`.
- **No type folder inside a type folder.** No `views/pages/`, no `views/screens/`, no `providers/notifiers/`.

### Folders Hold Files

These four rules exist so a folder is never just a click-through. They apply everywhere, and they're what keeps automated restructuring (by a teammate or by an AI assistant) from creating structure for structure's sake.

1. **No pass-through folders.** A folder whose only content is one other folder gets collapsed into its parent.
2. **Grouping inside `widgets/` is one level, and only in `shared/widgets/`.** Group by **category** (`buttons/`, `inputs/`) **or** by **component** (`order/`, `first_card/`), never one inside the other. Feature `widgets/` folders stay flat; use name prefixes instead (the depth limit already forbids `features/x/widgets/<group>/`).
3. **A group folder needs at least 2 files.** Until then the file stays loose in `widgets/`.
4. **Ownership goes in the file name, not a folder.** `first_card_save_button.dart`, not `first_card/buttons/save_button.dart`. Files with the same prefix sort together, so a folder adds nothing.

```
# ❌ Pass-through folder + component and category stacked
shared/widgets/first_card/
  buttons/
    save_button.dart
    share_button.dart

# ❌ Category then component: second level, and usually single-file folders
shared/widgets/buttons/
  first_card/
    save_button.dart
  second_card/
    save_button.dart

# ✅ Group by category, owner in the file name
shared/widgets/buttons/
  first_card_save_button.dart
  first_card_share_button.dart
  second_card_save_button.dart

# ✅ Or group by component, when the parts are only used by that component
shared/widgets/first_card/
  first_card.dart
  first_card_save_button.dart
  first_card_share_button.dart
```

**Choosing between the two ✅ options:** if the parts only make sense inside their component (a card's own buttons), group by component, which also passes the deletion test. If they're interchangeable pieces people browse for ("which buttons do we have?"), group by category.

All four rules, plus the depth limit, are checked by the boundary script.

### Features

- **Every feature always has `views/` and `providers/`.** Nearly every feature needs both, and a predictable layout matters more than avoiding the occasional thin folder.
- **`widgets/` and `models/` are created on demand**, when the first file of that type appears.
- **The `features/` folder stays flat.** When a feature gets too big (roughly 25 hand-written files, or any folder over ~10 files), split it into sibling features with a shared prefix so they sort together:
  ```
  features/
    dashboard/
    dashboard_analytics/
    dashboard_reports/
  ```
  Not `features/dashboard/analytics/views/...`, which breaks the depth rule.

### Data Domains

- **`data/<domain>/` is flat.** No `models/`, `repositories/`, or `providers/` subfolders inside it. File suffixes already tell you what each file is.
- **One providers file per domain**: `<domain>_providers.dart` holds the repository provider and any shared state providers for that domain.
- **Split big domains into sibling domains** when one gets past roughly 8 hand-written files: `data/user/` and `data/user_settings/`, not deeper folders.
- **Generated files don't count** toward these limits. Hide them with IDE file nesting (see [Tooling](#tooling-and-enforcement)).

### Naming

| Type | Suffix | Example |
|------|--------|---------|
| Screen | `_screen.dart` | `login_screen.dart` |
| Repository | `_repository.dart` | `user_repository.dart` |
| Shared providers | `_providers.dart` | `user_providers.dart` |
| Feature provider | `_provider.dart` | `login_form_provider.dart` |
| Service | `_service.dart` | `checkout_service.dart` |
| API model (if split) | `_dto.dart` | `user_dto.dart` |
| Part of a component | `<owner>_` prefix | `first_card_save_button.dart` |

The suffix says **what** a file is; the prefix says **who it belongs to**. Between them, you shouldn't need a folder for either.

---

## Decision Framework

### Should I Create a UseCase?

Ask: **Does this operation have complex business logic beyond CRUD?**

```dart
// ❌ DON'T NEED UseCase - Just fetching data
class GetUsersUseCase {
  Future<List<User>> call() => repository.getUsers();
}

// ✅ MIGHT NEED UseCase - Has actual business logic
class ProcessPaymentUseCase {
  Future<Result> call(PaymentData data) async {
    // Validate payment
    // Calculate fees
    // Handle multiple payment methods
    // Coordinate between multiple repositories
    // Retry logic
    return result;
  }
}
```

**Decision**: If removing the UseCase just means calling the repository directly, skip it. If it coordinates multiple repositories, it's a service and goes in `services/`.

### Should I Split Interface and Implementation?

Ask: **Will I ever have 2+ implementations of this?**

```dart
// ❌ DON'T SPLIT - You'll only ever have one implementation
abstract class AuthRepository {
  Future<User> login(String email, String password);
}

class AuthRepositoryImpl implements AuthRepository {
  Future<User> login(String email, String password) {
    // ... implementation
  }
}

// ✅ JUST DO THIS instead:
class AuthRepository {
  Future<User> login(String email, String password) {
    // ... implementation
  }
}
```

**Exceptions where you SHOULD split:**
- Testing: If mocking is painful without an interface
- Multiple data sources: REST API now, Firebase later
- A/B testing: Two different implementations running simultaneously

When you do split, the files stay flat in the domain folder:
```
data/user/
  user_repository.dart            # Interface
  user_repository_rest.dart
  user_repository_firebase.dart
```

### Should I Create Separate Models?

Ask: **Does the data actually transform between layers?**

```dart
// ❌ DON'T CREATE BOTH - They're identical
class UserDto {
  final String id;
  final String name;
  final String email;
}

class User {
  final String id;
  final String name;
  final String email;
}

// ✅ DO THIS - There's actual transformation
// data/user/user_dto.dart
class UserDto {
  final String user_id;        // Snake case from API
  final String full_name;
  final String email_address;
  final String created_at;     // String timestamp
}

// data/user/user.dart
class User {
  final String id;
  final String name;
  final String email;
  final DateTime createdAt;    // Parsed DateTime

  factory User.fromDto(UserDto dto) {
    return User(
      id: dto.user_id,
      name: dto.full_name,
      email: dto.email_address,
      createdAt: DateTime.parse(dto.created_at),
    );
  }
}
```

**Decision**: Only split models when there's actual transformation logic. Both live in `data/<domain>/`.

### Should I Create a Service Class?

Ask: **Does this coordinate multiple repositories?**

```dart
// ✅ YES - This is cross-domain logic
// services/sync_service.dart
class SyncService {
  final AuthRepository authRepo;
  final UserRepository userRepo;
  final SettingsRepository settingsRepo;

  Future<void> syncUserData() async {
    final user = await authRepo.getCurrentUser();
    final settings = await settingsRepo.getSettings();
    await userRepo.syncWithServer(user, settings);
  }
}
```

**Decision**: If it uses multiple repositories, it's a service. Don't put it in a `data/` providers file. That's how `data/` quietly turns into a business-logic layer.

---

## When to Add Layers

### Start Simple Checklist

For a new medium-sized app, start with:
- ✅ `data/`, `features/`, `shared/`, `routes/` at the root
- ✅ `views/` and `providers/` in every feature
- ✅ Repositories as concrete classes, no interfaces
- ✅ One model per entity
- ✅ Providers calling repositories directly
- ✅ Boundary check script and file nesting set up from day one

### Add These When You Need Them

| Add This | When | Example Trigger |
|----------|------|-----------------|
| **`services/` folder** | Logic coordinates 2+ repositories | Checkout touching cart, payments, and user |
| **UseCase classes** | Complex business logic in one domain | Payment validation, fee calculation, retries |
| **Repository interfaces** | Need to swap implementations | Migrating REST to GraphQL, adding offline support |
| **DTOs** | API shape ≠ app shape | snake_case strings from API, camelCase and `DateTime` in app |
| **Feature `widgets/` / `models/`** | First file of that type | First feature-specific widget |
| **Sibling features** | Feature > ~25 files or folder > ~10 files | `dashboard/` → `dashboard/`, `dashboard_analytics/` |
| **Sibling domains** | Data domain > ~8 hand-written files | `data/user/` → `data/user/`, `data/user_settings/` |
| **Packages** | Reusing a domain across projects | Extracting `data/auth/` for a third app |

---

## Warning Signs You're Over-Engineering

### 🚨 Stop and Simplify If:

1. **You spend more time organizing than coding**
   - Example: Debating where a file should live for 10+ minutes
   - Fix: Use the [Where Does This File Go?](#where-does-this-file-go) table. If it still isn't obvious, pick one and move on.

2. **You have layers that just pass data through**
   ```dart
   // ❌ This is pointless
   class GetUserUseCase {
     Future<User> call(String id) => repository.getUser(id);
   }
   ```
   - Fix: Delete the middle layer

3. **You're creating providers that watch providers that just forward things**
   ```dart
   // ❌ Too many indirections
   final useCaseProvider = Provider((ref) => GetUsersUseCase(...));
   final repoProvider = Provider((ref) => ref.watch(useCaseProvider).repo);
   ```
   - Fix: Flatten the dependency chain

4. **Files with <10 lines that just wrap one call**
   - Fix: Inline it
   - Exception: Configuration files, constants, route names

5. **You say "Future Me will thank me" but can't explain why**
   - Fix: Delete it. You can always add it back.

6. **Identical interfaces and implementations**
   - Only one implementation, no tests requiring mocks
   - Fix: Just use the concrete class

7. **Folders nested past the depth limit**
   - Example: `features/home/views/pages/tabs/...`
   - Fix: Flatten, or split into sibling features

8. **Folders you have to click through**
   - Example: `first_card/` containing nothing but `buttons/`
   - Fix: Collapse it and move ownership into the file name (see [Folders Hold Files](#folders-hold-files))

---

## Warning Signs You Need More Structure

### 🚨 Add Structure If:

1. **Finding files takes >5 minutes**
   - Fix: Split large features or domains into siblings

2. **Changes touch 3+ unrelated files**
   - Signal: Adding a field requires updating API model, domain model, DTO, and mapper
   - Fix: Consolidate models if they're truly identical

3. **Features are importing other features**
   - Signal: The boundary check fails, or you're tempted to disable it
   - Fix: Promote the shared file to `data/`, `services/`, or `shared/`

4. **Same code duplicated in multiple features**
   - Fix: Extract to `shared/` (UI/helpers) or `services/` (logic)

5. **Repository is doing business logic**
   ```dart
   class UserRepository {
     Future<void> registerUser(User user) async {
       // ❌ Business logic in repository
       if (user.age < 18) throw Exception('Too young');
       final hashedPassword = hashPassword(user.password);
     }
   }
   ```
   - Fix: Extract to a UseCase or service

6. **A `data/` providers file is running workflows**
   - Signal: A notifier in `data/` calls three repositories in sequence
   - Fix: Move the workflow to `services/`

7. **Testing is painful without major mocking**
   - Fix: Extract interfaces for things you need to mock

---

## Scaling Strategies

### Scenario 1: Adding Another Developer

**What changes:** They need to learn the boundaries quickly, and there's more risk of code landing in the wrong place.

**What doesn't change:** The folder structure. Don't switch to per-feature `domain/data/presentation` folders. Explicit, enforced rules help a new developer more than extra nesting.

**Action plan:**
1. Make sure the boundary check runs in CI and blocks merges
2. Commit the shared IDE settings (file nesting) to the repo
3. Point them to this guide and the README
4. Pair on their first feature (see [Planning for Other Developers](#planning-for-other-developers))
5. In code review, focus on placement and boundaries, not style

**Timeline**: 1–2 weeks BEFORE they start

### Scenario 2: App Size Doubles

**Action plan:**
1. **Split large features into sibling features** with shared prefixes (`settings`, `settings_billing`, `settings_notifications`)
2. **Split large data domains into sibling domains**
3. **Audit `shared/`**:
   - Widgets used by only one feature → move back into that feature
   - Groups of domain widgets → `shared/widgets/<domain>/`
4. **Add `services/`** if cross-domain logic has crept into `data/` providers or feature providers
5. **Check the features list**: flat with prefixes is fine up to 30–40 features. Beyond that, consider extracting stable domains into packages.

**Timeline**: When a feature passes ~25 files or a domain passes ~8

### Scenario 3: Multiple Data Sources

**Action plan:**
1. **Extract the repository interface**:
   ```dart
   // data/user/user_repository.dart
   abstract class UserRepository {
     Future<User> getUser(String id);
   }

   // data/user/user_repository_rest.dart
   class UserRepositoryRest implements UserRepository {
     final RestClient client;
     UserRepositoryRest(this.client);
     Future<User> getUser(String id) => client.getUser(id);
   }

   // data/user/user_repository_firebase.dart
   class UserRepositoryFirebase implements UserRepository {
     final FirebaseFirestore firestore;
     UserRepositoryFirebase(this.firestore);
     Future<User> getUser(String id) async {
       final doc = await firestore.collection('users').doc(id).get();
       return User.fromJson(doc.data()!);
     }
   }
   ```

2. **Switch implementations in the domain's providers file**:
   ```dart
   // data/user/user_providers.dart
   final userRepositoryProvider = Provider<UserRepository>((ref) {
     final useFirebase = ref.watch(featureFlagProvider('use_firebase'));
     if (useFirebase) {
       return UserRepositoryFirebase(ref.watch(firestoreProvider));
     }
     return UserRepositoryRest(ref.watch(apiClientProvider));
   });
   ```

3. **Data source clients live in `data/core/`** (`rest_api_client.dart`, `firebase_client.dart`)

**Timeline**: When the requirement appears, not before

### Scenario 4: Reusing Code Across Projects

Because `data/<domain>/` folders are flat and have no UI imports, they're already shaped like packages.

**Action plan:**
1. **Extract the domain**:
   ```
   packages/
     auth_data/
       lib/
         auth_repository.dart
         auth_providers.dart     # Or leave providers in the app if the package
         user.dart               # shouldn't depend on Riverpod
       pubspec.yaml

   lib/
     features/
       auth/                     # App-specific UI stays here
   ```
2. **Keep the package free of Flutter UI.** The boundary rules already enforce this.
3. **Wire it up in the app** with dependency injection:
   ```dart
   // Package doesn't know about Riverpod or BLoC
   class AuthService {
     final AuthRepository repository;
     AuthService(this.repository);
   }

   // App wires it up
   final authServiceProvider = Provider((ref) =>
     AuthService(ref.watch(authRepositoryProvider)));
   ```

**Timeline**: When you're starting project #3 that needs the same domain

---

## State Management Patterns

### Riverpod: Shared Providers (in `data/`)

```dart
// data/user/user_providers.dart
final userRepositoryProvider = Provider<UserRepository>((ref) {
  return UserRepository(ref.watch(apiClientProvider));
});

final currentUserProvider = FutureProvider<User?>((ref) {
  return ref.watch(userRepositoryProvider).getCurrentUser();
});
```

Any feature can watch these. They never watch feature providers.

### Riverpod: Simple Data Fetching

```dart
// features/orders/providers/order_list_provider.dart
final orderListProvider = FutureProvider<List<Order>>((ref) {
  return ref.watch(orderRepositoryProvider).getOrders();
});

// In UI:
ref.watch(orderListProvider).when(
  data: (orders) => ListView(...),
  loading: () => const CircularProgressIndicator(),
  error: (err, stack) => Text('Error: $err'),
);
```

### Riverpod: Screen State (in `features/`)

```dart
// features/auth/providers/login_form_provider.dart
class LoginFormState {
  final bool isLoading;
  final String? error;

  const LoginFormState({this.isLoading = false, this.error});
}

class LoginFormNotifier extends Notifier<LoginFormState> {
  @override
  LoginFormState build() => const LoginFormState();

  Future<void> submit(String email, String password) async {
    state = const LoginFormState(isLoading: true);
    try {
      await ref.read(authRepositoryProvider).login(email, password);
      ref.invalidate(currentUserProvider);   // Shared state lives in data/
      state = const LoginFormState();
    } catch (e) {
      state = LoginFormState(error: e.toString());
    }
  }
}

final loginFormProvider =
    NotifierProvider<LoginFormNotifier, LoginFormState>(LoginFormNotifier.new);
```

> Use `Notifier` / `AsyncNotifier` for new code. `StateNotifier` is legacy in current Riverpod versions. If you use `riverpod_generator`, the same placement rules apply; just enable file nesting for the `.g.dart` files.

### Avoid Provider Chains

```dart
// ❌ DON'T DO THIS
final useCaseProvider = Provider((ref) => GetUsersUseCase(ref.watch(repoProvider)));
final controllerProvider = Provider((ref) => Controller(ref.watch(useCaseProvider)));

// ✅ DO THIS
final usersProvider = NotifierProvider<UsersNotifier, UsersState>(UsersNotifier.new);
// UsersNotifier reads userRepositoryProvider directly
```

### BLoC Patterns

If a project uses BLoC instead of Riverpod, name the feature folder `blocs/` instead of `providers/`. All other placement and boundary rules are identical. Shared BLoCs/Cubits (e.g. an app-wide `AuthCubit`) go in `data/<domain>/`.

```dart
// features/auth/blocs/login_bloc.dart
sealed class LoginEvent {}
class LoginRequested extends LoginEvent {
  final String email;
  final String password;
  LoginRequested(this.email, this.password);
}

sealed class LoginState {}
class LoginInitial extends LoginState {}
class LoginLoading extends LoginState {}
class LoginSuccess extends LoginState {
  final User user;
  LoginSuccess(this.user);
}
class LoginFailure extends LoginState {
  final String message;
  LoginFailure(this.message);
}

class LoginBloc extends Bloc<LoginEvent, LoginState> {
  final AuthRepository _repository;

  LoginBloc(this._repository) : super(LoginInitial()) {
    on<LoginRequested>(_onLoginRequested);
  }

  Future<void> _onLoginRequested(
    LoginRequested event,
    Emitter<LoginState> emit,
  ) async {
    emit(LoginLoading());
    try {
      final user = await _repository.login(event.email, event.password);
      emit(LoginSuccess(user));
    } catch (e) {
      emit(LoginFailure(e.toString()));
    }
  }
}
```

### When to Use BLoC vs Riverpod

**Use BLoC when:**
- You have complex state machines with many states
- You need explicit event logging for debugging
- Your team is already familiar with BLoC

**Use Riverpod when:**
- You want simpler, more direct code
- You're solo or a small team
- You want less boilerplate

**Both are fine.** Pick one per project and stick with it.

---

## Tooling and Enforcement

### 1. Boundary Check Script

Save as `tool/check_boundaries.sh` and run it in CI (and optionally as a pre-commit hook). It fails the build when an import boundary or folder rule is broken. Works with the bash that ships on macOS and Linux.

```bash
#!/usr/bin/env bash
# Enforces the import boundaries and folder rules from ARCHITECTURE.md.
# Usage: bash tool/check_boundaries.sh   (run from the project root)

pkg=$(grep -m1 '^name:' pubspec.yaml | awk '{print $2}')
status=0

report() {
  if [ -n "$2" ]; then
    echo "❌ $1"
    echo "$2" | sed 's/^/   /'
    echo
    status=1
  fi
}

# 1. Features must not import other features
for dir in lib/features/*/; do
  [ -d "$dir" ] || continue
  name=$(basename "$dir")
  hits=$(grep -rn "import 'package:$pkg/features/" "$dir" 2>/dev/null \
    | grep -v "package:$pkg/features/$name/")
  report "features/$name imports another feature:" "$hits"
done

# 2. data/ must not import features/, services/, routes/, or Flutter UI
hits=$(grep -rnE "import 'package:($pkg/(features|services|routes)/|flutter/(material|widgets|cupertino)\.dart)" \
  lib/data 2>/dev/null)
report "data/ imports UI, features, services, or routes:" "$hits"

# 3. services/ must not import features/ or routes/
hits=$(grep -rnE "import 'package:$pkg/(features|routes)/" lib/services 2>/dev/null)
report "services/ imports features or routes:" "$hits"

# 4. shared/ must not import features/ or services/
hits=$(grep -rnE "import 'package:$pkg/(features|services)/" lib/shared 2>/dev/null)
report "shared/ imports features or services:" "$hits"

# 5. No relative imports into lib (keeps the checks above reliable)
hits=$(grep -rnE "import '\.\.?/" lib 2>/dev/null)
report "Relative imports found (use package: imports):" "$hits"

# 6. Depth: no folder more than 3 levels below lib/
hits=$(find lib -mindepth 4 -type d ! -path '*/.*' 2>/dev/null | sort)
report "Folders past the depth limit (max lib/<area>/<name>/<type>/):" "$hits"

# 7. No pass-through folders (a folder whose only content is one folder).
#    Area folders (features/, data/, shared/, services/) are exempt: an app
#    with one feature so far is fine.
hits=""
while IFS= read -r d; do
  entries=$(find "$d" -mindepth 1 -maxdepth 1 ! -name '.*')
  count=$(printf '%s\n' "$entries" | grep -c .)
  if [ "$count" -eq 1 ] && [ -d "$entries" ]; then
    hits="${hits}${d}/ only contains $(basename "$entries")/ (collapse it)"$'\n'
  fi
done < <(find lib -mindepth 2 -type d ! -path '*/.*' 2>/dev/null | sort)
report "Pass-through folders:" "${hits%$'\n'}"

# 8. Widget group folders need at least 2 hand-written files
hits=""
for d in lib/shared/widgets/*/; do
  [ -d "$d" ] || continue
  n=$(find "$d" -maxdepth 1 -name '*.dart' ! -name '*.g.dart' ! -name '*.freezed.dart' | grep -c .)
  if [ "$n" -lt 2 ]; then
    hits="${hits}${d%/}/ has $n file(s); move it back into shared/widgets/"$'\n'
  fi
done
report "Widget groups with fewer than 2 files:" "${hits%$'\n'}"

[ $status -eq 0 ] && echo "✅ Boundaries OK"
exit $status
```

### 2. Lint Rules

```yaml
# analysis_options.yaml
include: package:flutter_lints/flutter.yaml

linter:
  rules:
    - always_use_package_imports   # Required for the boundary check
    - always_declare_return_types
    - avoid_print
    - prefer_single_quotes
    - require_trailing_commas
    - sort_constructors_first

analyzer:
  errors:
    invalid_annotation_target: ignore
  exclude:
    - "**/*.g.dart"
    - "**/*.freezed.dart"
```

### 3. Hide Generated Files (File Nesting)

Code generation (freezed, json_serializable, riverpod_generator) can triple the visible file count in flat folders. Nest generated files under their source.

**VS Code** — commit as `.vscode/settings.json`:
```json
{
  "explorer.fileNesting.enabled": true,
  "explorer.fileNesting.expand": false,
  "explorer.fileNesting.patterns": {
    "*.dart": "${capture}.g.dart, ${capture}.freezed.dart"
  }
}
```

**Android Studio / IntelliJ** — Project view → ⚙️ → File Nesting… → add parent `.dart` with children `.g.dart; .freezed.dart`.

### 4. Tests Mirror `lib/`

`test/data/user/user_repository_test.dart` tests `lib/data/user/user_repository.dart`. When you promote or move a file, move its test in the same commit.

---

## Migrating an Existing App

For apps using the older layout (root `models/`, `repo/`, `providers/`, `shared/enums/`):

1. **Create `data/<domain>/` folders** for each entity. Move the model, its repository, and its repository provider in. Use the IDE move refactor so imports update.
2. **Sort the remaining providers** with the deletion test:
   - Read by 2+ features → `data/<domain>/<domain>_providers.dart`
   - Screen-only → `features/<name>/providers/`
3. **Empty `shared/enums/`**: domain enums move next to their model; the rest go to `shared/constants/` or `shared/config/`.
4. **Move `shared/utils/config/` to `shared/config/`.**
5. **Add `views/` and `providers/` to every feature.** Rename any `screens/` folders to `views/`.
6. **Move cross-feature workflows** out of providers into `services/`.
7. **Switch to package imports** (`dart fix --apply` after enabling `always_use_package_imports`).
8. **Flatten widget folders**: collapse pass-through folders, move ownership into file names, and keep only one grouping level in `shared/widgets/`.
9. **Run the boundary check** and fix violations: promote files for import errors, flatten or rename for folder errors.
10. **Delete the empty root `models/`, `repo/`, `providers/` folders.**

Do it one area per commit (data → features → shared) so each step is easy to review and revert.

**If an AI assistant does the restructure,** tell it to follow this guide and to run `bash tool/check_boundaries.sh` after each area, fixing everything the check reports before moving on. The check catches pass-through folders, over-deep paths and thin groups, so it doesn't depend on the assistant reading the rules the way you meant them.

---

## Planning for Other Developers

### Onboarding Checklist

#### 1. Architecture Doc
Commit this guide as `ARCHITECTURE.md` in each project.

#### 2. README with Quick Start
````markdown
# Project Name

## Architecture
Simplified, feature-first architecture. See ARCHITECTURE.md.
- `data/` — shared models, repositories, and shared state, grouped by domain
- `features/` — screens and screen state; features never import each other
- `shared/` — theme, reusable widgets, utils, config
- `services/` — logic that coordinates multiple repositories
- Riverpod for state management

## Adding a New Feature
1. Create `lib/features/my_feature/views/` and `providers/`
2. Use existing repositories from `data/`, or add a new domain in `data/`
3. Add `widgets/` or `models/` only when you need them
4. Register the route in `lib/routes/`

## Where does this file go?
See the table in ARCHITECTURE.md. Tie-breaker: if deleting the feature
would delete the file, it belongs in the feature.

## Before pushing
bash tool/check_boundaries.sh
````

#### 3. Code Examples for Common Patterns
```
docs/
  examples/
    adding_a_feature.md
    promoting_a_file.md
    state_management.md
    error_handling.md
    testing_strategy.md
```

#### 4. Enforcement Is in Place
- Boundary check runs in CI
- Lint rules committed
- IDE file nesting settings committed

#### 5. Pair Programming on First Feature
Walk them through:
1. Creating the feature folder
2. Finding (or adding) the data domain it needs
3. Creating the screen provider
4. Building the UI
5. Running the boundary check

---

## Quick Reference Checklist

### Starting a New Feature

- [ ] Create `features/my_feature/views/`
- [ ] Create `features/my_feature/providers/`
- [ ] Reuse repositories from `data/`, or add `data/<domain>/` (model, repository, providers)
- [ ] Repository is a concrete class (no interface yet)
- [ ] Screen provider reads repository providers from `data/`
- [ ] Add `widgets/` / `models/` only when the first file needs it
- [ ] Register the route in `routes/`

### Where Does It Go (Short Version)

- [ ] Screen → `features/x/views/`
- [ ] Screen state → `features/x/providers/`
- [ ] Model, repository, or shared state → `data/<domain>/`
- [ ] Coordinates 2+ repositories → `services/`
- [ ] Widget used by 2+ features → `shared/widgets/`
- [ ] No business meaning → `shared/`
- [ ] Unsure → deletion test

### When to Add Complexity

- [ ] **Add service**: Coordinating multiple repositories
- [ ] **Add UseCase**: Real business logic (not just CRUD)
- [ ] **Split interface/impl**: 2+ implementations or painful mocking
- [ ] **Add DTO**: API shape ≠ app shape
- [ ] **Split feature**: > ~25 files or a folder > ~10 files → sibling features
- [ ] **Split domain**: > ~8 hand-written files → sibling domains
- [ ] **Extract package**: Third project needs the same domain

### Code Review Focus

- [ ] Boundary check passes
- [ ] No feature imports another feature
- [ ] Navigation uses route names, not screen imports
- [ ] UI depends on providers, not repositories
- [ ] Providers depend on repositories, not API clients
- [ ] Nothing in `data/` imports UI or features
- [ ] No workflows hiding in `data/` providers
- [ ] No barrel files, no relative imports
- [ ] No folders past the depth limit
- [ ] No pass-through folders; widget groups have 2+ files and are one level deep
- [ ] Component parts are named with an owner prefix, not put in an owner folder
- [ ] No unnecessary layers (single-method UseCases, identical DTOs)
- [ ] Moved files had their tests moved too
- [ ] Could this be simpler without losing clarity?

### Refactoring Triggers

**Add structure when:**
- [ ] Can't find files in <5 minutes
- [ ] Changes touch 3+ unrelated files
- [ ] Boundary check keeps failing in the same spot
- [ ] Duplicating code across features
- [ ] Repository contains business logic
- [ ] Testing requires extensive mocking

**Remove structure when:**
- [ ] Files just pass data through
- [ ] Can't explain why a layer exists
- [ ] Interfaces with a single implementation and no mocks
- [ ] Spending more time organizing than coding

---

## Final Thoughts

### Remember:

1. **Architecture serves you, not the other way around**
   - If it feels like fighting the structure, simplify it
   - Don't cargo-cult patterns from tutorials

2. **Start simple, add complexity when it hurts**
   - Pain is your signal to refactor
   - No pain = no need to change

3. **Boundaries matter more than folders**
   - A shallow structure with enforced boundaries scales further than a deep one without them

4. **Good architecture feels invisible**
   - You should spend time building features, not organizing files

5. **There's no perfect answer**
   - Every choice is a trade-off
   - Pick what works for your situation
   - Adjust as you learn

### The Real Test

Ask yourself every few months:
- Can I find things easily?
- Can I change things without touching unrelated files?
- Could I delete a feature without breaking another?
- Would I understand this code in 6 months?
- Am I spending more time building than organizing?

If yes to all = your architecture is working. Keep doing what you're doing.

---

## Changelog

**2.1 (October 2026)**
- New "Folders Hold Files" rules: no pass-through folders, one grouping level in `shared/widgets/` (category or component, never both), 2+ files per group, ownership in file names
- `widgets/buttons/` style category groups now allowed in `shared/widgets/`
- Added owner-prefix naming convention
- Boundary script now checks depth, pass-through folders, and thin widget groups
- Migration steps cover flattening widget folders and AI-assisted restructuring

**2.0 (October 2026)**
- Root `data/` organized by domain replaces root `models/`, `repo/`, and `providers/`
- Providers and models placed by consumer: shared → `data/`, screen-only → `features/`
- Every feature always has `views/` and `providers/`; `widgets/` and `models/` on demand
- Added `services/` for cross-domain workflows
- `shared/` may hold domain widgets used by 2+ features; `shared/enums/` removed
- Added boundary rules with a CI check script, package-imports-only, no barrel files
- Depth limit; large features and domains split into siblings instead of nesting
- IDE file nesting for generated files
- Riverpod examples updated to `Notifier`
- Removed recommendation to switch to `domain/data/presentation` when adding developers
- Unified naming (`views/` everywhere; `screens/` retired)

**1.0 (November 2025)**
- Initial version

---

**Version 2.1**
*Last Updated: October 2026*
*Based on real experience with medium-sized Flutter apps as a solo contractor*
