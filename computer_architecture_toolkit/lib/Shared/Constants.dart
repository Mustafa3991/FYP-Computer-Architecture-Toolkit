import 'package:flutter/material.dart';
import '../Services/ApiService.dart';

class Constants {

  // This is our global "mailbox"
  static ExecutionResponse? latestExecutionResult;

  final double width;
  final double height;

  late final double iconSize;
  late final double bigIconSize;
  late final double spacing;
  late final double smallSpacing;
  late final double differenceBetweenIcon;
  late final double mediumTextSize;
  late final double largeTextSize;
  late final double smallTextSize;
  late final double smallerTextSize;
  late final double mainScreenButtonsW;
  late final double mainScreenButtonsH;

  Constants(BuildContext context)
      : width = MediaQuery.of(context).size.width,
        height = MediaQuery.of(context).size.height {

    // Icons
    iconSize = width / 14;        // slightly smaller
    bigIconSize = width / 11;     // slightly smaller

    // Spacing
    spacing = width / 28;
    smallSpacing = width / 55;
    differenceBetweenIcon = width / 35;

    // Text
    mediumTextSize = width / 26;
    largeTextSize = width / 20;
    smallTextSize = width / 37;
    smallerTextSize = width / 120;

    // Buttons
    mainScreenButtonsW = width / 4;
    mainScreenButtonsH = width / 14;
  }
}
