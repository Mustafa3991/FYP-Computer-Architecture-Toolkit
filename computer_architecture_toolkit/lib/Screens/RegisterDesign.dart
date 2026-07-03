import 'dart:math';
import 'package:computer_architecture_toolkit/models/Architecture.dart';
import 'package:computer_architecture_toolkit/Screens/InstructionDesign.dart';
import 'package:computer_architecture_toolkit/Shared/Styles.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/AddressingModes.dart';
import '../models/ArchitectureDetailsDTO.dart';
import '../models/Register.dart';
import '../Shared/Constants.dart';


class registerDesignScreen extends StatefulWidget {
  final int selectedIndex;
  final Architecture initialData; // <--- 1. ADD THIS LINE HERE

  const registerDesignScreen({
    super.key,
    required this.selectedIndex,
    required this.initialData // <--- 2. ADD 'this.' HERE
  });

  @override
  State<registerDesignScreen> createState() => _registerDesignScreenState();
}

class _registerDesignScreenState extends State<registerDesignScreen> {

  late Constants consts = new Constants(context);
  int selectedIndex = 0; // default selected index (first item)
  final _formKey = GlobalKey<FormState>();
  final TextEditingController flagRegNameController = TextEditingController();
  final TextEditingController flagRegActionController = TextEditingController();
  final TextEditingController gpRegNameController = TextEditingController();
  final TextEditingController AddressingModeSymbolController = TextEditingController();

  // Inside _registerDesignScreenState
  List<Register> addedRegisters = [];
  List<AddressingModes> addedModes = [];

  String? selectedMode;
  final List<String> modes = ['Direct Addressing Mode', 'Indirect Addressing Mode', 'Indexed Addressing Mode'];

  String? selectedModeCode;
  final List<String> codes = ['00', '01', '10', '11'];

  @override
  void initState() {
    super.initState();
    selectedIndex = widget.selectedIndex; // keep parent screen index
  }

  int _calculateRequiredBits(int totalRegisters) {

    if (totalRegisters <= 1) return 1;
    return (log(totalRegisters) / log(2)).ceil();
  }

  void _showLimitReached() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("Limit reached! You specified ${widget.initialData.NumberOfRegisters} registers."),
        backgroundColor: Colors.redAccent,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        backgroundColor: Colors.grey[100],
        appBar: PreferredSize(
          preferredSize: const Size.fromHeight(70),
          child: appHeader(
            onBack: () => Navigator.pop(context), // optional
          ),
        ),

        body: SingleChildScrollView(
          child: Column(
            children: [
              Padding(padding: EdgeInsets.all(12),
                child: Form(
                  key: _formKey,
                  child: Column(
                    // crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Card(
                          color: Colors.white,
                          elevation: 5,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child:
                          Padding(padding: EdgeInsets.all(consts.largeTextSize),
                            child: Column(
                              children: [
                                myTextStyleBoldColor('Register Design', consts.largeTextSize+consts.smallTextSize, Color(0xFF1E3A8A), consts),
                                mySpacing(consts),
                                myTextStyleLeft('Add Registers', consts.largeTextSize, consts),

                                // mySmallSpacing(consts),
                                // myTextStyleBold('Flag Register Name', consts.mediumTextSize, consts),
                                // mySmallSpacing(consts),
                                // TextFormField(
                                //   controller: flagRegNameController,
                                //   decoration: appTextFieldDecoration(hint: 'Enter Flag Register Name'),
                                // ),
                                //
                                // mySmallSpacing(consts),
                                // myTextStyleBold('Flag Register Action', consts.mediumTextSize, consts),
                                // mySmallSpacing(consts),
                                // TextFormField(
                                //   controller: flagRegActionController,
                                //   decoration: appTextFieldDecoration(hint: 'Flag Register Action(Java)',
                                //     contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: consts.smallerTextSize),
                                //   ),
                                //   minLines: 6,
                                //   maxLines: 6,
                                //   keyboardType: TextInputType.multiline,
                                // ),
                                // mySmallSpacing(consts),
                                //
                                // GestureDetector(
                                //   onTap: () {
                                //     if (addedRegisters.length >= widget.initialData.NumberOfRegisters) {
                                //       _showLimitReached();
                                //       return;
                                //     }
                                //
                                //     if (flagRegNameController.text.isNotEmpty && flagRegActionController.text.isNotEmpty) {
                                //       int requiredBits = _calculateRequiredBits(widget.initialData.NumberOfRegisters);
                                //
                                //       setState(() {
                                //         addedRegisters.add(Register(
                                //           Name: flagRegNameController.text.trim(),
                                //           RegisterSize: 1,
                                //           Action: flagRegActionController.text.trim(),
                                //           FlagStatus: true,
                                //           // Generates binary string like "000", "001" based on current count
                                //           RegisterCode: addedRegisters.length.toRadixString(2).padLeft(requiredBits, '0'),
                                //         ));
                                //       });
                                //       flagRegNameController.clear();
                                //       flagRegActionController.clear();
                                //       ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Flag Register Added!")));
                                //     }
                                //   },
                                //   child: Container(
                                //     height: consts.largeTextSize+consts.smallTextSize*2,
                                //     decoration: BoxDecoration(
                                //       color: Color(0xFF1E3A8A),
                                //       borderRadius: BorderRadius.circular(8),
                                //     ),
                                //     child: Center(child: myTextStyleBoldColor('Add', consts.mediumTextSize, Colors.white, consts)),
                                //   ),
                                // ),


                                // mySpacing(consts),
                                mySpacing(consts),
                                myTextStyleBold('General Purpose Register Name', consts.mediumTextSize, consts),
                                mySmallSpacing(consts),

                                TextFormField(
                                  controller: gpRegNameController,
                                  decoration: appTextFieldDecoration(hint: 'Enter General Purpose Register Name'),
                                ),

                                mySmallSpacing(consts),
                                GestureDetector(
                                  onTap: () {
                                    if (addedRegisters.length >= widget.initialData.NumberOfRegisters) {
                                      _showLimitReached();
                                      return;
                                    }

                                    if (gpRegNameController.text.isNotEmpty) {
                                      int requiredBits = _calculateRequiredBits(widget.initialData.NumberOfRegisters);

                                      setState(() {
                                        addedRegisters.add(Register(
                                          Name: gpRegNameController.text.trim(),
                                          RegisterSize: widget.initialData.BusSize,
                                          Action: null,
                                          FlagStatus: false,
                                          // Automatic binary code assignment
                                          RegisterCode: addedRegisters.length.toRadixString(2).padLeft(requiredBits, '0'),
                                        ));
                                      });
                                      gpRegNameController.clear();
                                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("GP Register Added!")));
                                    }
                                  },
                                  child: Container(
                                    height: consts.largeTextSize+consts.smallTextSize*2,
                                    decoration: BoxDecoration(
                                      color: Color(0xFF1E3A8A),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Center(child: myTextStyleBoldColor('Add', consts.mediumTextSize, Colors.white, consts)),
                                  ),
                                ),
                              ],
                            ),
                          )
                      ),


                      mySpacing(consts),
                      mySpacing(consts),

                      Card(
                          color: Colors.white,
                          elevation: 5,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child:
                          Padding(padding: EdgeInsets.all(consts.largeTextSize),
                            child: Column(
                              children: [
                                myTextStyleLeft('Add Addressing Modes', consts.largeTextSize, consts),

                                mySpacing(consts),
                                myTextStyleBold('Addressing Modes', consts.mediumTextSize, consts),
                                mySmallSpacing(consts),

                                InputDecorator(
                                  decoration: InputDecoration(
                                    hintText: 'Select Addressing Mode',
                                    hintStyle: TextStyle(color: AppColors.hintText),

                                    filled: true,
                                    fillColor: AppColors.textFieldFill,

                                    contentPadding: EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: consts.smallerTextSize,
                                    ),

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
                                        color: Color(0xFF7FB0FF),
                                        width: 3,
                                      ),
                                    ),

                                    errorBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      borderSide: BorderSide(
                                        color: Colors.red,
                                      ),
                                    ),

                                    focusedErrorBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      borderSide: BorderSide(
                                        color: Colors.red,
                                      ),
                                    ),
                                  ),
                                  child: DropdownButtonHideUnderline(
                                    child: DropdownButton<String>(
                                      value: selectedMode,
                                      hint: const Text('Select Addressing Mode', style: TextStyle(color: AppColors.hintText)),
                                      isExpanded: true,
                                      dropdownColor: AppColors.textFieldFill, // matches TextFormField fill
                                      elevation: 4,
                                      onChanged: (value) {
                                        setState(() {
                                          selectedMode = value;
                                        });
                                      },
                                      items: modes.where((mode) {
                                        // Logic: Only show the mode if it hasn't been added to the list yet
                                        return !addedModes.any((added) => added.AddressingModeName == mode);
                                      }).map((mode) {
                                        return DropdownMenuItem<String>(
                                          value: mode,
                                          child: Text(mode),
                                        );
                                      }).toList(),
                                    ),
                                  ),
                                ),


                                mySmallSpacing(consts),
                                myTextStyleBold('Addressing Mode Code', consts.mediumTextSize, consts),
                                mySmallSpacing(consts),


                                InputDecorator(
                                  decoration: InputDecoration(
                                    hintText: 'Select Addressing Mode Code',
                                    hintStyle: TextStyle(color: AppColors.hintText),

                                    filled: true,
                                    fillColor: AppColors.textFieldFill,

                                    contentPadding: EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: consts.smallerTextSize,
                                    ),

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
                                        color: Color(0xFF7FB0FF),
                                        width: 3,
                                      ),
                                    ),

                                    errorBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      borderSide: BorderSide(
                                        color: Colors.red,
                                      ),
                                    ),

                                    focusedErrorBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      borderSide: BorderSide(
                                        color: Colors.red,
                                      ),
                                    ),
                                  ),
                                  child: DropdownButtonHideUnderline(
                                    child: DropdownButton<String>(
                                      value: selectedModeCode,
                                      hint: const Text('Select Addressing Mode Code', style: TextStyle(color: AppColors.hintText)),
                                      isExpanded: true,
                                      dropdownColor: AppColors.textFieldFill, // matches TextFormField fill
                                      elevation: 4,
                                      onChanged: (value) {
                                        setState(() {
                                          selectedModeCode = value;
                                        });
                                      },
                                      items: codes.where((code) {
                                        // Logic: Only show the code if it hasn't been assigned to a mode yet
                                        return !addedModes.any((added) => added.AddressingModeCode == code);
                                      }).map((code) {
                                        return DropdownMenuItem<String>(
                                          value: code,
                                          child: Text(code),
                                        );
                                      }).toList(),
                                    ),
                                  ),
                                ),

                                // mySmallSpacing(consts),
                                // myTextStyleBold('Addressing Mode Symbol', consts.mediumTextSize, consts),
                                // mySmallSpacing(consts),
                                // TextFormField(
                                //   controller: AddressingModeSymbolController,
                                //   decoration: appTextFieldDecoration(hint: 'Enter Addressing Mode Symbol'),
                                // ),

                                mySmallSpacing(consts),
                                myTextStyleBold('Addressing Mode Symbol', consts.mediumTextSize, consts),
                                mySmallSpacing(consts),
                                TextFormField(
                                  controller: AddressingModeSymbolController,
                                  // 1. Physically restricts the input length to 1 character
                                  maxLength: 1,
                                  decoration: appTextFieldDecoration(hint: 'Enter Addressing Mode Symbol').copyWith(
                                    // 2. Hides the ugly "0/1" character counter text at the bottom right of the field
                                    counterText: "",
                                  ),
                                  // 3. Optional: Prevents users from typing spaces or newlines as their single character
                                  inputFormatters: [
                                    FilteringTextInputFormatter.deny(RegExp(r'\s')),
                                  ],
                                ),

                                mySpacing(consts),
                                GestureDetector(
                                  onTap: () {
                                    if (selectedMode != null &&
                                        selectedModeCode != null &&
                                        AddressingModeSymbolController.text.trim().isNotEmpty) { // Added .trim().isNotEmpty
                                      setState(() {
                                        addedModes.add(AddressingModes(
                                          AddressingModeName: selectedMode!,
                                          AddressingModeCode: selectedModeCode!,
                                          AddressingModeSymbol: AddressingModeSymbolController.text.trim(),
                                        ));
                                        // Reset
                                        selectedMode = null;
                                        selectedModeCode = null;
                                        AddressingModeSymbolController.clear();
                                      });
                                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Addressing Mode Added!")));
                                    } else {
                                      // Optional: Tell them why it didn't add
                                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Please fill all addressing mode fields")));
                                    }
                                  },
                                  child: Container(
                                    height: consts.largeTextSize+consts.smallTextSize*2,
                                    decoration: BoxDecoration(
                                      color: Color(0xFF1E3A8A),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Center(child: myTextStyleBoldColor('Add', consts.mediumTextSize, Colors.white, consts)),
                                  ),
                                ),
                              ],
                            ),
                          )
                      ),

                      mySpacing(consts),
                      GestureDetector(
                        onTap: () {
                          // A. Check if the user added the exact number of registers they specified earlier
                          if (addedRegisters.length < widget.initialData.NumberOfRegisters) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text("You need to add ${widget.initialData.NumberOfRegisters} registers. Currently: ${addedRegisters.length}"),
                                backgroundColor: Colors.orange[800],
                              ),
                            );
                            return;
                          }

                          // B. Check if at least one addressing mode was added
                          if (addedModes.isEmpty) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text("Please add at least one addressing mode before continuing.")),
                            );
                            return;
                          }

                          // C. Proceed if all checks pass
                          final currentProgress = ArchitectureDetailsDTO(
                            architecture: widget.initialData,
                            registers: addedRegisters,
                            addressingModes: addedModes,
                            instructions: [],
                          );

                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => instructionDesignScreen(
                                selectedIndex: selectedIndex,
                                data: currentProgress,
                              ),
                            ),
                          );
                        },
                        child: Container(
                          height: consts.largeTextSize+consts.smallTextSize*2,
                          decoration: BoxDecoration(
                            color: Color(0xFF1E3A8A),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Center(child: myTextStyleBoldColor('Next', consts.mediumTextSize, Colors.white, consts)),
                        ),
                      )

                    ],
                  ),
                ),
              )
            ],
          )
      ),
      bottomNavigationBar: // FOOTER
      appBottomNavBar(
        context: context,
        activeScreen: "cpu",
      )
    );
  }
}
