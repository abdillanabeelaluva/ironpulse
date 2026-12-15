# IronPulse Gym — Complete Project Documentation

**Project:** `ironpulse` (100% Offline Gym Management Flutter App)  
**Version:** `1.0.0+1` · **Dart SDK:** `^3.13.7`  
**Last Updated:** 10 Dec 2026  

---

## 1. Architecture & Folder Structure

The project follows a **feature-first architecture** with strict separation between **UI (`views/`)**, **business logic (`controllers/`)**, and **data schemas (`models/`)**:

- **UI (`views/`)**: Strictly `StatelessWidget`s built from reusable components in `lib/core/widgets/widgets.dart`, with zero direct Hive calls or business logic inside screens.
- **Logic (`controllers/`)**: Manage `ValueNotifier` / `ChangeNotifier` states, form validation, Hive read/write logic, lifecycle observers, and navigation helpers.
- **Database (`lib/core/database/hive_service.dart`)**: Centralized offline Hive initialization and box accessors.
- **Routing (`lib/core/routes/app_routes.dart`)**: Centralized 18 named routes and controller-to-screen route wrappers (`_AddMemberRoute`, `_AddTrainerRoute`).
- **Comments Convention**: Manglish `//` comments added above functions, getters, and key logic blocks.

---

## 2. Theme, Assets & Core Reusable Widgets

### Theme & Assets
- **[lib/core/theme/app_theme.dart](lib/core/theme/app_theme.dart)**: `AppColors` & `AppTheme.darkTheme` using:
  - Matte Black Background: `#0D0D0D` (`AppColors.background`)
  - Card Surface: `#1A1A1A` (`AppColors.cardSurface`)
  - Border: `#2A2A2A` (`AppColors.border`)
  - Primary Orange: `#FF6B00` (`AppColors.primaryOrange`) & default `iconTheme` color
  - Success Green: `#25D366` (`AppColors.successGreen`)
  - Error Red: `#E53935` (`AppColors.errorRed`)
- **[pubspec.yaml](pubspec.yaml)** & **`assets/images/logo.png`**: Registered `assets/images/` under `flutter: assets:`.

### Reusable Custom Widgets (`lib/core/widgets/`)
All exported via barrel file **[widgets.dart](lib/core/widgets/widgets.dart)**:
1. **[app_text.dart](lib/core/widgets/app_text.dart)** (`AppText`): Positional `text` with `fontSize` (`14`), `fontWeight`, `color` (white), `textAlign`, `maxLines`, `letterSpacing`.
2. **[app_button.dart](lib/core/widgets/app_button.dart)** (`AppButton`): `text` & `onPressed` required; supports `width`, `height`, `borderRadius`, `icon`, `trailingIcon`, `iconSize`, `color`, `iconColor`, `textColor`, `isOutlined`, `isLoading`. Defaults icons to `#FF6B00` on dark/outlined buttons and white on filled orange buttons.
3. **[app_card.dart](lib/core/widgets/app_card.dart)** (`AppCard`): Dark card container (`#1A1A1A` fill, `#2A2A2A` border, `12` radius) with optional `onTap` Material ink ripple.
4. **[app_text_field.dart](lib/core/widgets/app_text_field.dart)** (`AppTextField`): Labeled `TextFormField` with orange `#FF6B00` `prefixIcon`, `suffixIcon`, `suffixText`, `obscureText`, `readOnly`, `onTap`, `onChanged`, `validator`.
5. **[confirm_dialog.dart](lib/core/widgets/confirm_dialog.dart)** (`ConfirmDialog.show(...)`): Dark confirmation modal built with `AppText` and `AppButton`.

### Constants & Enums (`lib/core/constants/`)
- **[app_enums.dart](lib/core/constants/app_enums.dart)** & **[enums.dart](lib/core/constants/enums.dart)**:
  - `BloodGroup` (`A+`, `B+`, `O+`, `AB+`, `A-`, `B-`, `O-`, `AB-`)
  - `FitnessGoal` (`Fat Loss`, `Muscle Building`, `General Fitness`)
  - `PaymentMode` (`UPI / GPay`, `Cash`)

---

## 3. Hive Database (`lib/core/database/hive_service.dart`)

`HiveService.init()` runs `Hive.initFlutter()` on app startup in [lib/main.dart](lib/main.dart) and opens 6 offline Hive boxes:

| Box Constant | Box Name | Getter | Purpose |
| :--- | :--- | :--- | :--- |
| `settingsBoxName` | `settings_box` | `HiveService.settingsBox` | Gym name, monthly rate, re-admission rule, `is_registered`, `is_lock_enabled` |
| `membersBoxName` | `members_box` | `HiveService.membersBox` | Gym member profiles, plans, balances, due dates, status |
| `paymentsBoxName` | `payments_box` | `HiveService.paymentsBox` | Admission & renewal payment transactions |
| `trainersBoxName` | `trainers_box` | `HiveService.trainersBox` | Trainer profiles & active roster |
| `attendanceBoxName` | `attendance_box` | `HiveService.attendanceBox` | Daily attendance logs |
| `expensesBoxName` | `expenses_box` | `HiveService.expensesBox` | Gym expense entries |

Typed helpers on `HiveService`:
- `isRegistered`, `isLockEnabled` (defaults to `true`), `setLockEnabled(bool)`, `gymName`, `defaultMonthlyRate`, `reAdmissionRule`, `saveGymSetup(...)`.

---

## 4. Platform & Build Configuration

- **Android ([android/app/src/main/kotlin/com/example/ironpulse/MainActivity.kt](android/app/src/main/kotlin/com/example/ironpulse/MainActivity.kt))**:
  - Updated `MainActivity` to extend `FlutterFragmentActivity` (required by `local_auth`).
  - Added `MethodChannel("ironpulse/device_settings")` handling `"openLockSettings"` to launch `Settings.ACTION_SECURITY_SETTINGS` (with fallback to `Settings.ACTION_SETTINGS`).
- **Windows ([windows/CMakeLists.txt](windows/CMakeLists.txt))**:
  - Added `add_compile_definitions(_SILENCE_EXPERIMENTAL_COROUTINE_DEPRECATION_WARNINGS)` so `local_auth_windows` compiles cleanly on Visual Studio 2026 (MSVC 14.51).

---

## 5. Implemented Features & Screens

### A. Completed Screens & Flows (5 Full Screens + 1 Modal Sheet)
1. **Splash & Device Lock ([splash_screen.dart](lib/features/auth/views/splash_screen.dart), [auth_controller.dart](lib/features/auth/controllers/auth_controller.dart))**:
   - Cold launch starts on `AppRoutes.splash` (`main.dart`).
   - Displays logo, gym name, and `"100% Offline Gym Management"` for **1 second**.
   - Routes to `AppRoutes.gymSetup` (first use), `AppRoutes.dashboard` (lock disabled/unsupported), or pops the OS Fingerprint/PIN/Pattern/Password prompt (`LocalAuthentication().authenticate(..., biometricOnly: false)`) directly over Splash.
   - Wrapped in `PopScope(canPop: false)` with an inline retry card if cancelled. Triggers only on cold launch (not on app minimize/resume).
2. **Gym Setup ([gym_setup_screen.dart](lib/features/auth/views/gym_setup_screen.dart), [auth_controller.dart](lib/features/auth/controllers/auth_controller.dart))**:
   - Configures Gym Name, Default Monthly Rate, 3-Month Non-Payment Re-Admission Rule switch, and Phone Screen Lock toggle (or `"Set Phone Screen Lock"` Android settings shortcut with lifecycle resume auto-detection).
   - Saves settings via `HiveService.saveGymSetup(...)` and navigates to Dashboard (or Splash unlock).
3. **Owner Home Dashboard ([dashboard_screen.dart](lib/features/dashboard/views/dashboard_screen.dart), [dashboard_controller.dart](lib/features/dashboard/controllers/dashboard_controller.dart), [dashboard_model.dart](lib/features/dashboard/models/dashboard_model.dart))**:
   - Uses `ListenableBuilder` listening to `settingsBox`, `membersBox`, `paymentsBox`, `searchController`, and `isSearchOpen`.
   - Computes live Active Members count, Pending Dues total & count, This Month & Last Month Revenue + % comparison, 3-Day Expiring count & filtered member cards, and 3-Mo Re-Admission count.
   - Includes toggleable search bar, FAB opening `AddNewPersonSheet`, and bottom navigation bar (`Members`, `Attendance`, `Trainers`).
4. **Add New Person Sheet ([add_new_person_sheet.dart](lib/features/dashboard/views/add_new_person_sheet.dart))**:
   - Modal bottom sheet letting the owner pick **Gym Member** (`AppRoutes.addMember`) or **Personal Trainer (PT)** (`AppRoutes.addTrainer`).
5. **Add / Edit Gym Member ([add_member_screen.dart](lib/features/members/views/add_member_screen.dart), [member_controller.dart](lib/features/members/controllers/member_controller.dart), [member_model.dart](lib/features/members/models/member_model.dart))**:
   - Full UI form: photo picker slot, name, phone, weight/height, `BloodGroup` chips, allergies, injury history, `FitnessGoal` chips, dynamic membership plan dropdown (from `HiveService.defaultMonthlyRate`), `UPI / GPay` or `Cash` mode, Partial Payment & auto-validity calculator, PT/Normal toggle, and active Trainer dropdown.
   - Connected in [app_routes.dart](lib/core/routes/app_routes.dart) via `_AddMemberRoute`; validates and writes to `members_box` and `payments_box`.
6. **Add / Edit Trainer UI ([add_trainer_screen.dart](lib/features/trainers/views/add_trainer_screen.dart))**:
   - Full UI form: AppBar with `TRAINER` badge, circular trainer photo upload slot, Trainer Name, Phone Number, `Personal Trainer` / `Normal Trainer` segmented selector, Shift Timing (`Icons.access_time`), and pinned `Save Trainer` button.
   - Connected in [app_routes.dart](lib/core/routes/app_routes.dart) via `_AddTrainerRoute` (UI state only; controller/Hive save pending).

### B. Remaining Placeholder Screens & Empty Controllers (13 Route Placeholders)
- **Auth**: `SelectRoleScreen`, `LockScreen`
- **Members**: `MembersListScreen`, `MemberDetailScreen`, `RemovedMembersScreen`
- **Trainers**: `TrainersListScreen`, `TrainerDetailScreen` (`trainer_controller.dart` & `trainer_model.dart` empty)
- **Fees & Revenue**: `FeeRenewalScreen`, `PendingDuesScreen`, `ExpiringSoonScreen`, `RevenueScreen` (`fee_controller.dart` empty)
- **Attendance**: `AttendanceScreen` (`attendance_controller.dart` empty)
- **Settings**: `SettingsScreen` (`settings_controller.dart` empty)
- **Pending Dashboard Link**: Bottom bar `Trainers` tab currently calls `_controller.openSettings(context)` instead of `AppRoutes.trainersList`.

---

## 6. Packages & Plugins Used (`pubspec.yaml`)

### Actively Used in Code
| Package / Plugin | Version | Used In | Purpose |
| :--- | :--- | :--- | :--- |
| `hive` | `^2.2.3` | `hive_service.dart` | Offline NoSQL box storage |
| `hive_flutter` | `^1.1.0` | `hive_service.dart`, `dashboard_controller.dart` | `Hive.initFlutter()` & reactive `box.listenable()` |
| `local_auth` | `^3.0.2` | `auth_controller.dart`, `MainActivity.kt` | Device lock detection & Fingerprint/PIN/Pattern/Password auth |
| `intl` | `^0.20.3` | `dashboard_screen.dart` | Indian Rupee currency formatting (`#,##0`, `en_IN`) |
| `cupertino_icons` | `^1.0.8` | `pubspec.yaml` | Icon assets |
| `flutter_lints` *(dev)* | `^6.0.0` | `analysis_options.yaml` | Static lint rules |
| `flutter_test` *(dev)* | SDK | `test/widget_test.dart` | Widget smoke tests |

### Declared in `pubspec.yaml` for Upcoming Features
| Package / Plugin | Version | Planned Purpose |
| :--- | :--- | :--- |
| `url_launcher` | `^6.3.3` | Phone call dialer & WhatsApp fee/diet reminders |
| `flutter_secure_storage` | `^11.2.0` | Secure key/token storage if custom vault encryption is added |
| `http` | `^1.6.0` | Optional HTTP client for future cloud/API features |
| `flutter_dotenv` | `^6.0.2` | Environment config loading from `.env` |
| `hive_generator` / `build_runner` *(dev)* | `^2.0.1` / `^2.4.13` | Code generation for Hive `TypeAdapter`s if needed |

---

## 7. Verification Status

- `flutter analyze`: **Passed** (`No issues found!`)
- `flutter test`: **Passed** (`1` test in [test/widget_test.dart](test/widget_test.dart) testing `DashboardScreen` with temporary Hive boxes)
