import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';
import '../Screens/CPU_Design.dart';
import '../Screens/Dashboard.dart';
import '../Screens/Editor.dart';
import '../Screens/Memory.dart';
import '../Screens/RegisterVisualization.dart';
import 'Constants.dart';

Color c = const Color(0xFFF4BD84);

/// ---------------- HEADER ----------------
Widget appHeader({VoidCallback? onBack}) {
  return Container(
    color: const Color(0xFF1E3A8A),
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: SafeArea(
      bottom: false,
      child: SizedBox(
        height: 56, // standard app bar height
        width: double.infinity,
        child: Stack(
          alignment: Alignment.center,
          children: [
            /// Back button (only if provided)
            if (onBack != null)
              Positioned(
                left: -15,
                child: IconButton(
                  onPressed: onBack,
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                ),
              ),

            /// Center icon + title
            Row(
              mainAxisSize: MainAxisSize.min,
              children: const [
                Icon(Icons.memory, color: Colors.white, size: 28),
                SizedBox(width: 8),
                Text(
                  'Computer Architecture Toolkit',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}


Widget appBottomNavBar({
  required BuildContext context,
  required String activeScreen,
}) {
  return FutureBuilder<SharedPreferences>(
    future: SharedPreferences.getInstance(),
    builder: (context, snapshot) {
      // While the app is reading from storage, show a placeholder to prevent jumpy UI
      if (!snapshot.hasData) {
        return Container(height: 60, color: Colors.white);
      }

      // 1. Fetch the role that you saved in the Dashboard
      final String role = snapshot.data!.getString('user_role') ?? 'user';
      final bool isAdmin = role.toLowerCase() == "admin";

      final navItems = [
        {
          "id": "dashboard",
          "label": "Dashboard",
          "icon": Icons.ondemand_video,
          "screen": () => DashboardScreen(role: role),
        },
        {
          "id": "cpu",
          "label": "CPU Design",
          "icon": Icons.memory,
          "screen": () => const CPUDesignScreen(),
          "adminOnly": true,
        },
        {
          "id": "program-editor",
          "label": "Editor",
          "icon": Icons.code,
          "screen": () => const editorScreen(selectedArchId: 0),
        },
        {
          "id": "register-viz",
          "label": "Register Viz",
          "icon": Icons.remove_red_eye,
          "screen": () => const registerVisualizationScreen(selectedArchId: 0, simulationResult: null),
        },
        {
          "id": "memory",
          "label": "Memory",
          "icon": Icons.storage,
          "screen": () => const memoryScreen(),
        },
      ];

      return Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Color(0xFF1E3A8A), width: 2)),
        ),
        padding: const EdgeInsets.fromLTRB(0, 4, 0, 18),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: navItems.map((item) {
            final bool isActive = activeScreen == item["id"];
            final bool isRestricted = item.containsKey("adminOnly") && item["adminOnly"] == true && !isAdmin;

            return GestureDetector(
              onTap: () {
                if (isRestricted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text("Access Denied: Admin Role Required"),
                      duration: Duration(milliseconds: 500),
                      backgroundColor: Colors.redAccent,
                    ),
                  );
                  return;
                }
                if (!isActive) {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (_) => (item["screen"] as Widget Function())(),
                    ),
                  );
                }
              },
              child: Opacity(
                opacity: isRestricted ? 0.3 : 1.0,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      item["icon"] as IconData,
                      size: 24,
                      color: isActive ? const Color(0xFF1E3A8A) : Colors.grey,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item["label"] as String,
                      style: TextStyle(
                        fontSize: 12, // Adjusted for 5-item fit
                        fontWeight: FontWeight.w500,
                        color: isActive ? const Color(0xFF1E3A8A) : Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      );
    },
  );
}

class MemoryScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(body: Center(child: Text("Memory Screen")));
  }
}


class AppColors {
  static const Color textFieldBorder = Color(0xFF9E9E9E); // light neutral grey;
  static const Color textFieldFill   = Color(0xFFF9F9F9); // light neutral grey;
  static const Color hintText        = Color(0xFF9E9E9E);
}

InputDecoration appTextFieldDecoration({
  required String hint,
  EdgeInsetsGeometry? contentPadding, // optional: override padding for taller fields
}) {
  return InputDecoration(
    hintText: hint,
    hintStyle: TextStyle(color: AppColors.hintText),

    filled: true,
    fillColor: AppColors.textFieldFill,

    // Use provided contentPadding or default for normal fields
    contentPadding: contentPadding ?? const EdgeInsets.symmetric(horizontal: 16, vertical: 12),

    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(
        color: AppColors.textFieldBorder,
        width: 1.2,
      ),
    ),

    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(
        color: Color(0xFF7FB0FF), // subtle soft blue for focus
        width: 3,
      ),
    ),

    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(color: Colors.red),
    ),

    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(color: Colors.red),
    ),
  );
}


/// Text Style Methods
Row myTextStyleCenterNavBar(String val, double size, Constants consts, {Color? color}) {
  return Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Container(
        child: Text(
          val,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
              color: color ?? Colors.blue[900], fontSize: size, fontWeight: FontWeight.bold),
          textAlign: TextAlign.center,
        ),
      ),
    ],
  );
}

Container myTextStyleCenter(String val, double size, Constants consts) {
  return Container(
    child: Wrap(
      children: [
        Container(
          child: Row(
            children: [
              Expanded(
                flex: 5,
                child: Text(
                  val,
                  textAlign: TextAlign.center,
                  maxLines: 15,
                  overflow: TextOverflow.ellipsis,
                  softWrap: false,
                  style: TextStyle(color: Colors.black, fontSize: size),
                ),
              ),
            ],
          ),
        )
      ],
    ),
  );
}

Container myTextStyleLeft(String val, double size, Constants consts) {
  return Container(
    child: Wrap(
      children: [
        Container(
          child: Row(
            children: [
              Expanded(
                flex: 5,
                child: Text(
                  val,
                  textAlign: TextAlign.left,
                  maxLines: 15,
                  overflow: TextOverflow.ellipsis,
                  softWrap: false,
                  style: TextStyle(color: Colors.black, fontSize: size),
                ),
              ),
            ],
          ),
        )
      ],
    ),
  );
}

Container myTextStyleRight(String val, double size, Constants consts) {
  return Container(
    child: Wrap(
      children: [
        Container(
          child: Row(
            children: [
              Expanded(
                flex: 4,
                child: Text(
                  val,
                  textAlign: TextAlign.end,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  softWrap: false,
                  style: TextStyle(color: Colors.black, fontSize: size),
                ),
              ),
            ],
          ),
        )
      ],
    ),
  );
}

Container myTextStyleBold(String val, double size, Constants consts) {
  return Container(
    child: Wrap(
      children: [
        Container(
          child: Row(
            children: [
              Expanded(
                flex: 4,
                child: Text(
                  val,
                  textAlign: TextAlign.left,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  softWrap: false,
                  style:
                  TextStyle(color: Colors.black, fontSize: size, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        )
      ],
    ),
  );
}

Container myTextStyleBoldCenter(String val, double size, Constants consts) {
  return Container(
    child: Wrap(
      children: [
        Container(
          child: Row(
            children: [
              Expanded(
                flex: 4,
                child: Text(
                  val,
                  textAlign: TextAlign.center,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  softWrap: false,
                  style: TextStyle(
                      color: Colors.blue[900], fontSize: size, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        )
      ],
    ),
  );
}

Container myTextStyleBoldRight(String val, double size, Constants consts) {
  return Container(
    child: Wrap(
      children: [
        Container(
          child: Row(
            children: [
              Expanded(
                flex: 4,
                child: Text(
                  val,
                  textAlign: TextAlign.end,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  softWrap: false,
                  style:
                  TextStyle(color: Colors.black, fontSize: size, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        )
      ],
    ),
  );
}

Container myTextStyleBoldColor(String val, double size, Color color, Constants consts) {
  return Container(
    child: Wrap(
      children: [
        Container(
          child: Row(
            children: [
              Expanded(
                flex: 5,
                child: Text(
                  val,
                  textAlign: TextAlign.center,
                  // maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  softWrap: false,
                  style: TextStyle(color: color, fontSize: size, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        )
      ],
    ),
  );
}

Container myTextStyleColor(String val, double size, Color color, Constants consts) {
  return Container(
    child: Wrap(
      children: [
        Container(
          child: Row(
            children: [
              Expanded(
                flex: 5,
                child: Text(
                  val,
                  textAlign: TextAlign.center,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  softWrap: false,
                  style: TextStyle(color: color, fontSize: size, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        )
      ],
    ),
  );
}

Container myTextStyleFitted(String val, double size, Constants consts) {
  return Container(
    child: FittedBox(
      fit: BoxFit.contain,
      child: Text(
        val,
        textAlign: TextAlign.right,
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
        softWrap: false,
        style: TextStyle(color: Colors.black, fontSize: size),
      ),
    ),
  );
}

/// Spacing
SizedBox mySmallSpacing(Constants consts) => SizedBox(height: consts.smallSpacing);

SizedBox mySpacing(Constants consts) => SizedBox(height: consts.spacing);

SizedBox mySpacingHorizontal(Constants consts) => SizedBox(width: consts.iconSize);

SizedBox myVariableSpacing(double val, Constants consts) => SizedBox(height: val);

