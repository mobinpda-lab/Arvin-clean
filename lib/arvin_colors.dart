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
  static const statusRed = Color(0xFFE85B5B);
  static const statusAmber = Color(0xFFD99024);
  static const statusGreen = Color(0xFF31CE9A);
  static const statusViolet = Color(0xFF7976F1);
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
  static const taskStatusGreen = statusGreen;
  static const taskStatusAmber = statusAmber;

  static const time = statusGreen;
  static const timeDark = Color(0xFF188D69);
  static const timeSoft = detailTealSoft;

  static const reminder = statusAmber;
  static const reminderDark = Color(0xFF9B620F);
  static const reminderSoft = detailAmberSoft;

  static const project = priorityP3;
  static const projectDark = Color(0xFF154596);
  static const projectSoft = Color(0xFFE5EDF8);
  static const projectPalette = <Color>[
    primary,
    project,
    statusGreen,
    notebookOrange,
    statusRed,
    statusViolet,
  ];

  static const category = notebookOrange;
  static const categoryDark = Color(0xFF9A4F12);
  static const categorySoft = Color(0xFFFFE5D8);

  static const tag = statusViolet;
  static const tagDark = Color(0xFF5149B5);
  static const tagSoft = detailVioletSoft;

  static const error = priorityP1;
  static const errorDark = Color(0xFF922020);
  static const errorSoft = detailRedSoft;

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
