import 'package:flutter/material.dart';
import 'package:ironpulse/features/attendance/views/attendance_screen.dart';
import 'package:ironpulse/features/auth/views/gym_setup_screen.dart';
import 'package:ironpulse/features/auth/views/lock_screen.dart';
import 'package:ironpulse/features/auth/views/select_role_screen.dart';
import 'package:ironpulse/features/auth/views/splash_screen.dart';
import 'package:ironpulse/features/dashboard/views/dashboard_screen.dart';
import 'package:ironpulse/features/fees/views/expiring_soon_screen.dart';
import 'package:ironpulse/features/fees/views/fee_renewal_screen.dart';
import 'package:ironpulse/features/fees/views/pending_dues_screen.dart';
import 'package:ironpulse/features/fees/views/revenue_screen.dart';
import 'package:ironpulse/features/members/views/add_member_screen.dart';
import 'package:ironpulse/features/members/views/member_detail_screen.dart';
import 'package:ironpulse/features/members/views/members_list_screen.dart';
import 'package:ironpulse/features/members/views/removed_members_screen.dart';
import 'package:ironpulse/features/settings/views/settings_screen.dart';
import 'package:ironpulse/features/trainers/views/add_trainer_screen.dart';
import 'package:ironpulse/features/trainers/views/trainer_detail_screen.dart';
import 'package:ironpulse/features/trainers/views/trainers_list_screen.dart';

class AppRoutes {
  AppRoutes._();

  static const String splash = '/splash';
  static const String gymSetup = '/gym-setup';
  static const String selectRole = '/select-role';
  static const String lock = '/lock';
  static const String dashboard = '/dashboard';
  static const String membersList = '/members-list';
  static const String addMember = '/add-member';
  static const String memberDetail = '/member-detail';
  static const String removedMembers = '/removed-members';
  static const String trainersList = '/trainers-list';
  static const String addTrainer = '/add-trainer';
  static const String trainerDetail = '/trainer-detail';
  static const String feeRenewal = '/fee-renewal';
  static const String pendingDues = '/pending-dues';
  static const String expiringSoon = '/expiring-soon';
  static const String revenue = '/revenue';
  static const String attendance = '/attendance';
  static const String settings = '/settings';

  // Appile ella named routes-um athinte screens-um map cheyyanulla getter.
  static Map<String, WidgetBuilder> get routes => {
        splash: (_) => SplashScreen(),
        gymSetup: (_) => GymSetupScreen(),
        selectRole: (_) => const SelectRoleScreen(),
        lock: (_) => const LockScreen(),
        dashboard: (_) => DashboardScreen(),
        membersList: (_) => const MembersListScreen(),
        addMember: (_) => const AddEditMemberScreen(),
        memberDetail: (_) => const MemberDetailScreen(),
        removedMembers: (_) => const RemovedMembersScreen(),
        trainersList: (_) => const TrainersListScreen(),
        addTrainer: (_) => const AddEditTrainerScreen(),
        trainerDetail: (_) => const TrainerDetailScreen(),
        feeRenewal: (_) => const FeeRenewalScreen(),
        pendingDues: (_) => const PendingDuesScreen(),
        expiringSoon: (_) => const ExpiringSoonScreen(),
        revenue: (_) => const RevenueScreen(),
        attendance: (_) => const AttendanceScreen(),
        settings: (_) => const SettingsScreen(),
      };
}
