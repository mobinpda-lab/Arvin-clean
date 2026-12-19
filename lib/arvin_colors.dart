import 'package:flutter/material.dart';

/// Canonical semantic palette used across Arvin. Owner-approved brand, surface,
/// and text tokens stay aligned with the Home visual style lock.
abstract final class ArvinColors {
  /// Owner-locked REV10 brand token. Do not change without a new owner decision.
  static const String primaryName = 'Primary Blue';
  static const primary = Color(0xFF4169A1);
  static const primaryDark = Color(0xFF365780);
  static const primarySoft = Color(0xFFE5EDF8);

  // REV7.1 shared palette. Sampled #298AEF and #4B52B4 are reference
  // accents only; neither replaces the owner-locked Primary Blue.
  static const homeHeader = primary;
  static const homeSummary = Color(0xFFE5EDF8);
  static const background = Color(0xFFF0F5FC);
  static const lightNeutral = Color(0xFFF4F6F9);
  static const surface = Color(0xFFFFFFFF);
  static const textPrimary = Color(0xFF27364B);
  static const textSecondary = Color(0xFF66758A);
  static const border = Color(0xFFDCE5F0);
  static const homeHeaderShadow = Color(0x403A86EF);
  static const shadowSoft = Color(0x183A86EF);
  static const shadowDark = Color(0x40000000);

  // Semantic accents sampled from the supplied Home and Details references.
  static const notebookOrange = Color(0xFFC76B16);
  static const priorityP1 = Color(0xFFDC2626);
  static const priorityP2 = Color(0xFFD97706);
  static const priorityP3 = Color(0xFF2563EB);
  static const priorityP4 = Color(0xFF80829C);
  static const detailVioletSoft = Color(0xFFE1E4FC);
  static const detailTealSoft = Color(0xFFDDF1EE);
  static const detailAmberSoft = Color(0xFFFDF0D5);
  static const detailRedSoft = Color(0xFFF9D7D8);
  static const timelineLine = Color(0xFFBCBED0);

  // Dark theme semantic tokens.
  static const darkPrimary = Color(0xFFB7BCFF);
  static const darkOnPrimary = Color(0xFF20236E);
  static const darkSecondary = Color(0xFF9FC4FF);
  static const darkError = Color(0xFFFFB4AB);
  static const darkSurface = Color(0xFF25283A);
  static const darkBorder = Color(0xFF41465B);
  static const darkDivider = Color(0xFF555B70);
  static const darkOutline = Color(0xFF656B80);

  // Home grouping/status semantic tokens.
  static const groupingTomorrow = Color(0xFF18A77B);
  static const groupingFuture = Color(0xFF5A55D6);
  static const groupingTodaySoft = Color(0xFFEDF5FF);
  static const groupingTomorrowSoft = Color(0xFFEAF9F4);
  static const groupingFutureSoft = Color(0xFFF0EEFF);
  static const groupingNoDateSoft = Color(0xFFF3F4F7);
  static const taskStatusGreen = Color(0xFF31CE9A);
  static const taskStatusAmber = Color(0xFFD99024);

  static const time = Color(0xFF008C74);
  static const timeDark = Color(0xFF006653);
  static const timeSoft = Color(0xFFD8F5EC);

  static const reminder = Color(0xFFB96A00);
  static const reminderDark = Color(0xFF794400);
  static const reminderSoft = Color(0xFFFFE9C2);

  static const project = priorityP3;
  static const projectDark = Color(0xFF154596);
  static const projectSoft = Color(0xFFDDEAFF);

  static const category = Color(0xFFD84D0C);
  static const categoryDark = Color(0xFF9E3505);
  static const categorySoft = Color(0xFFFFE5D8);

  static const tag = Color(0xFF7133C6);
  static const tagDark = Color(0xFF542296);
  static const tagSoft = Color(0xFFEBDDFF);

  static const error = priorityP1;
  static const errorDark = Color(0xFF922020);
  static const errorSoft = Color(0xFFFFE0E2);

  static const neutral = Color(0xFF454D63);
  static const neutralDark = Color(0xFF30374B);
  static const neutralSoft = Color(0xFFE7EAF1);

  static const disabledText = Color(0xFF62697C);
  static const disabledBorder = Color(0xFFB9BECD);

  // Calendar status tokens follow the approved pastel reference.
  static const calendarCompleted = Color(0xFF059669);
  static const calendarCompletedSoft = Color(0xFFECFDF5);
  static const calendarWaiting = Color(0xFFCA8A04);
  static const calendarWaitingSoft = Color(0xFFFEFCE8);
  static const calendarPlanned = Color(0xFF2563EB);
  static const calendarPlannedSoft = Color(0xFFEFF6FF);
  static const calendarOverdue = Color(0xFFDC2626);
  static const calendarOverdueSoft = Color(0xFFFEF2F2);
  static const calendarSelectedDay = Color(0xFFEDE9FE);
}
