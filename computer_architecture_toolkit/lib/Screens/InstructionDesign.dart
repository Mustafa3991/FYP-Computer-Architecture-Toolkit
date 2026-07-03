import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../Shared/Styles.dart';
import '../models/ArchitectureDetailsDTO.dart';
import '../models/Instruction.dart';
import '../Services/ApiService.dart';
import '../Shared/Constants.dart';

class instructionDesignScreen extends StatefulWidget {
  final int selectedIndex;
  final ArchitectureDetailsDTO data;

  const instructionDesignScreen({
    super.key,
    required this.selectedIndex,
    required this.data
  });

  @override
  State<instructionDesignScreen> createState() => _instructionDesignScreenState();
}
class _instructionDesignScreenState extends State<instructionDesignScreen> {

  late Constants consts = new Constants(context);
  int selectedIndex = 0; // default selected index (first item)
  List<Instruction> addedInstructions = [];
  bool isInterruptInstruction = false;
  String interruptSymbol = '1';
  List<OperandRow> operandRows = [
    OperandRow(type: 'Register', isDestination: true),
  ];

  String? selectedAddressingModeCode = "00"; // Default or pull from your logic

  //Input, Output register selection list
  List<String> registers = [];
  String? selectedInputReg;
  String? selectedOutputReg;


  final _formKey = GlobalKey<FormState>();
  final TextEditingController opCodeController = TextEditingController();
  final TextEditingController mnemonicController = TextEditingController();
  final TextEditingController microOperationInsController = TextEditingController();

  final TextEditingController ClockCyclesController = TextEditingController();

  @override
  void dispose() {
    opCodeController.dispose();
    mnemonicController.dispose();
    microOperationInsController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    selectedIndex = widget.selectedIndex;

    // Update the list from the user's data
    registers = widget.data.registers.map((r) => r.Name).toList();

    // SAFETY: Ensure any previous selections are still valid in the new list
    if (!registers.contains(selectedInputReg)) {
      selectedInputReg = null;
    }
    if (!registers.contains(selectedOutputReg)) {
      selectedOutputReg = null;
    }
  }

  void _resetInstructionForm() {
    opCodeController.clear();
    mnemonicController.clear();
    microOperationInsController.clear();

    setState(() {
      selectedInputReg = null;
      selectedOutputReg = null;
      isInterruptInstruction = false; // Add this to reset the checkbox too!

      // Always initialize with one row that IS the destination
      operandRows = [OperandRow(type: 'Register', isDestination: true)];
    });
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

        body: Padding(padding: EdgeInsets.all(16),
        child: SafeArea(
            child: SingleChildScrollView(
              child: Card(
                  color: Colors.white,
                  elevation: 5,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(padding: EdgeInsets.all(consts.largeTextSize),
                  child: Column(
                    children: [
                      Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [

                            myTextStyleBoldColor('Instruction Design', consts.largeTextSize+consts.smallTextSize, Color(0xFF1E3A8A), consts),

                            mySmallSpacing(consts),
                            CheckboxListTile(
                              title: const Text('Interrupt Instruction'),
                              value: isInterruptInstruction,
                              controlAffinity: ListTileControlAffinity.leading, // checkbox on the left
                              activeColor: Colors.blue[900],
                              onChanged: (value) {
                                setState(() {
                                  isInterruptInstruction = value ?? false;

                                  if (isInterruptInstruction) {
                                    operandRows.clear();
                                    interruptSymbol = '1';
                                  } else {
                                    operandRows = [OperandRow(type: 'Register')];
                                  }
                                });
                              },
                            ),

                            myTextStyleBold('Operation Code', consts.mediumTextSize, consts),
                            mySmallSpacing(consts),
                            TextFormField(
                              keyboardType: TextInputType.number,
                              controller: opCodeController,
                              decoration: appTextFieldDecoration(hint: 'Enter Operation Code'),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Operation Code is required';
                                }
                                return null;
                              },
                            ),

                            mySmallSpacing(consts),
                            myTextStyleBold('Mnemonic', consts.mediumTextSize, consts),
                            mySmallSpacing(consts),
                            TextFormField(
                              controller: mnemonicController,
                              textCapitalization: TextCapitalization.characters,
                              decoration: appTextFieldDecoration(hint: 'Enter Mnemonic'),
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Mnemonic is required';
                                }
                                return null;
                              },
                            ),

                            mySpacing(consts),
                            isInterruptInstruction
                                ? Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                myTextStyleBold('Interrupt Symbol', consts.mediumTextSize, consts),
                                const SizedBox(height: 8),

                                InputDecorator(
                                  decoration: InputDecoration(
                                    hintText: 'Select Interrupt Symbol',
                                    hintStyle: TextStyle(color: AppColors.hintText),

                                    filled: true,
                                    fillColor: AppColors.textFieldFill, // same as TextFormField

                                    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: consts.smallerTextSize),

                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      borderSide: BorderSide(color: AppColors.textFieldBorder, width: 1.2),
                                    ),

                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      borderSide: BorderSide(color: Color(0xFF7FB0FF), width: 3), // subtle blue focus
                                    ),

                                    errorBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      borderSide: BorderSide(color: Colors.red),
                                    ),

                                    focusedErrorBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      borderSide: BorderSide(color: Colors.red),
                                    ),
                                  ),
                                  child: DropdownButtonHideUnderline(
                                    child: DropdownButton<String>(
                                      value: interruptSymbol,
                                      hint: const Text(
                                        'Select Interrupt Symbol',
                                        style: TextStyle(color: AppColors.hintText),
                                      ),
                                      isExpanded: true,
                                      dropdownColor: AppColors.textFieldFill, // matches field fill
                                      elevation: 4,
                                      onChanged: (value) {
                                        setState(() {
                                          interruptSymbol = value!;
                                        });
                                      },
                                      items: const [
                                        DropdownMenuItem(value: '1', child: Text('1 (Input)')),
                                        DropdownMenuItem(value: '2', child: Text('2 (Output)')),
                                      ],
                                    ),
                                  ),
                                ),

                              ],
                            )
                                : Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [

                                /// HEADERS
                                Row(
                                  children: [
                                    Expanded(
                                      child: myTextStyleBold('Operands', consts.mediumTextSize, consts),
                                    ),
                                    const SizedBox(width: 100),
                                    Expanded(
                                      child: myTextStyleBold('Destination', consts.mediumTextSize, consts),
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 8),

                                /// DYNAMIC ROWS (Cleaned up for Assembler Workflow)
                                Column(
                                  children: List.generate(operandRows.length, (index) {
                                    final row = operandRows[index];

                                    return Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 6),
                                      child: Row( // Back to a single Row since we only need the Type selector
                                        children: [
                                          Expanded(
                                            flex: 2,
                                            child: myTextStyleLeft(
                                                'Operand ${index + 1}',
                                                consts.mediumTextSize,
                                                consts
                                            ),
                                          ),

                                          Expanded(
                                            flex: 3,
                                            child: InputDecorator(
                                              decoration: InputDecoration(
                                                hintText: 'Select Type',
                                                hintStyle: TextStyle(color: AppColors.hintText),
                                                filled: true,
                                                fillColor: AppColors.textFieldFill,
                                                contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: consts.smallerTextSize),
                                                enabledBorder: OutlineInputBorder(
                                                  borderRadius: BorderRadius.circular(8),
                                                  borderSide: BorderSide(color: AppColors.textFieldBorder, width: 1.2),
                                                ),
                                                focusedBorder: OutlineInputBorder(
                                                  borderRadius: BorderRadius.circular(8),
                                                  borderSide: BorderSide(color: Color(0xFF7FB0FF), width: 3),
                                                ),
                                              ),
                                              child: DropdownButtonHideUnderline(
                                                child: DropdownButton<String>(
                                                  value: row.type,
                                                  isExpanded: true,
                                                  dropdownColor: AppColors.textFieldFill,
                                                  onChanged: (value) {
                                                    setState(() {
                                                      row.type = value!;
                                                      // No need to worry about selectedRegisterName anymore
                                                    });
                                                  },
                                                  items: const [
                                                    DropdownMenuItem(value: 'Register', child: Text('Register')),
                                                    DropdownMenuItem(value: 'Memory', child: Text('Memory')),
                                                    DropdownMenuItem(value: 'Immediate', child: Text('Immediate')),
                                                    DropdownMenuItem(value: 'Indirect', child: Text('Indirect')),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          ),

                                          mySmallSpacing(consts),

                                          Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              // Radio Button
                                              SizedBox(
                                                width: 40, // Fixed width to keep it tight
                                                child: Radio<bool>(
                                                  value: true,
                                                  groupValue: row.isDestination,
                                                  visualDensity: VisualDensity.compact, // Removes extra padding
                                                  onChanged: (_) {
                                                    setState(() {
                                                      for (var r in operandRows) {
                                                        r.isDestination = false;
                                                      }
                                                      row.isDestination = true;
                                                    });
                                                  },
                                                ),
                                              ),

                                              // Delete Button
                                              if (operandRows.length > 1)
                                                SizedBox(
                                                  width: 35,
                                                  child: IconButton(
                                                    padding: EdgeInsets.zero,
                                                    constraints: const BoxConstraints(),
                                                    icon: const Icon(Icons.delete, color: Colors.red, size: 22),
                                                    onPressed: () {
                                                      setState(() => operandRows.removeAt(index));
                                                    },
                                                  ),
                                                ),

                                              // Add Button
                                              if (index == operandRows.length - 1)
                                                SizedBox(
                                                  width: 35,
                                                  child: IconButton(
                                                    padding: EdgeInsets.zero,
                                                    constraints: const BoxConstraints(),
                                                    icon: Icon(
                                                      Icons.add_circle,
                                                      color: operandRows.length < 3 ? Colors.blue : Colors.grey,
                                                      size: 22,
                                                    ),
                                                      onPressed: () {
                                                        if (operandRows.length < 3) {
                                                          setState(() {
                                                            // New rows added via the button should NOT be the destination by default
                                                            operandRows.add(
                                                              OperandRow(
                                                                type: 'Register',
                                                                isDestination: false,
                                                              ),
                                                            );
                                                          });
                                                        }
                                                      }
                                                  ),
                                                )
                                              else
                                                const SizedBox(width: 35), // Keeps alignment consistent when Add is hidden
                                            ],
                                          ),
                                        ],
                                      ),
                                    );
                                  }),
                                ),
                              ],
                            ),

                            mySmallSpacing(consts),
                            myTextStyleBold('Micro-Operation', consts.mediumTextSize, consts),
                            mySmallSpacing(consts),
                            TextFormField(
                              controller: microOperationInsController,
                              decoration: appTextFieldDecoration(hint: 'Enter Micro-Operation',
                                contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: consts.largeTextSize),
                              ),
                              minLines: 6,
                              maxLines: 6,
                              keyboardType: TextInputType.multiline,
                              validator: (value) {
                                if (value == null || value.trim().isEmpty) {
                                  return 'Micro-Operation is required';
                                }
                                return null;
                              },
                            ),

                            SizedBox(height: 12,),

                            if(isInterruptInstruction)
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [

                                  const Text(
                                    "Input Register",
                                    style: TextStyle(fontWeight: FontWeight.bold,fontSize: 16),
                                  ),

                                  SizedBox(height: 8,),
                                  registerDropdown(
                                    hint: "Select Input Register",
                                    selectedValue: selectedInputReg,
                                    onChanged: (value) {
                                      setState(() {
                                        selectedInputReg = value;

                                        // If same register selected in output → reset it
                                        if (selectedOutputReg == value) {
                                          selectedOutputReg = null;
                                        }
                                      });
                                    },
                                    items: getFilteredRegisters(selectedOutputReg),
                                  ),

                                  const SizedBox(height: 16),

                                  const Text(
                                    "Output Register",
                                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                  ),

                                  SizedBox(height: 8,),
                                  registerDropdown(
                                    hint: "Select Output Register",
                                    selectedValue: selectedOutputReg,
                                    onChanged: (value) {
                                      setState(() {
                                        selectedOutputReg = value;

                                        if (selectedInputReg == value) {
                                          selectedInputReg = null;
                                        }
                                      });
                                    },
                                    items: getFilteredRegisters(selectedInputReg),
                                  ),
                                ],
                              ),

                            // mySmallSpacing(consts),
                            // myTextStyleBold('ClockCycles', consts.mediumTextSize, consts),
                            // mySmallSpacing(consts),
                            // TextFormField(
                            //   controller: ClockCyclesController,
                            //   textCapitalization: TextCapitalization.characters,
                            //   keyboardType: TextInputType.number,
                            //   decoration: appTextFieldDecoration(hint: 'Enter ClockCycles'),
                            //   validator: (value) {
                            //     if (value == null || value.trim().isEmpty) {
                            //       return 'ClockCycles is required';
                            //     }
                            //     return null;
                            //   },
                            // ),

                            mySmallSpacing(consts),
                            mySpacing(consts),
                            GestureDetector(
                              onTap: () {
                                if (!_formKey.currentState!.validate()) return;

                                int destIndex = -1;
                                String? op1, op2, op3;

                                if (true) {
                                  destIndex = operandRows.indexWhere((row) => row.isDestination);
                                  if (destIndex == -1) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Please select a destination operand')),
                                    );
                                    return;
                                  }

                                  if (operandRows.length >= 1) op1 = operandRows[0].type;
                                  if (operandRows.length >= 2) op2 = operandRows[1].type;
                                  if (operandRows.length >= 3) op3 = operandRows[2].type;
                                }

                                setState(() {
                                  addedInstructions.add(Instruction(
                                    InstructionID: 0,
                                    ArchitectureID: 0,
                                    Mnemonics: mnemonicController.text.trim().toUpperCase(),
                                    Opcode: opCodeController.text.trim(),
                                    NumberOfOperands: isInterruptInstruction ? 0 : operandRows.length,
                                    DestinationOperand: destIndex,
                                    Action: microOperationInsController.text.trim(),
                                    InterruptSymbol: isInterruptInstruction ? interruptSymbol : null,
                                    InputRegister: selectedInputReg ?? "",
                                    OutputRegister: selectedOutputReg ?? "",

                                    // Corrected Assignment
                                    ClockCycles: 1,

                                    Operand1: op1,
                                    Operand2: op2,
                                    Operand3: op3,
                                  ));
                                });

                                _resetInstructionForm();

                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('${mnemonicController.text.toUpperCase()} instruction template added')),
                                );
                              },
                              child: Container(
                                height: consts.largeTextSize+consts.smallTextSize*2,
                                decoration: BoxDecoration(
                                  color: Color(0xFF1E3A8A),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                  child: Center(child: myTextStyleBoldColor('Add', consts.mediumTextSize, Colors.white, consts)),
                                ),
                              ),
                            ),

                            mySpacing(consts),

                            GestureDetector(
                              onTap: () async {
                                // 1. Validation
                                if (addedInstructions.isEmpty) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(content: Text('Please add at least one instruction first')),
                                  );
                                  return;
                                }

                                // 2. Prepare the data (Safely)
                                // We assign our local list of instructions to the DTO we've been carrying
                                widget.data.instructions = addedInstructions;

                                // 3. Show Loading Dialog
                                showDialog(
                                  context: context,
                                  barrierDismissible: false,
                                  builder: (context) => const Center(child: CircularProgressIndicator()),
                                );

                                try {
                                  // 4. Initialize API Service
                                  // Replace the IP with your current home/hotspot IP!
                                  final api = ApiService();

                                  // 5. Make the Call
                                  bool success = await api.saveFullArchitecture(widget.data);

                                  // 6. Close Loading Dialog (Safety check for 'mounted')
                                  if (!mounted) return;
                                  Navigator.pop(context);

                                  // 7. Handle Result
                                  if (success) {
                                    showDialog(
                                      context: context,
                                      builder: (context) => AlertDialog(
                                        title: const Text("Success!"),
                                        content: const Text("Your custom architecture has been saved successfully."),
                                        actions: [
                                          TextButton(
                                            onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
                                            child: const Text("Finish"),
                                          ),
                                        ],
                                      ),
                                    );
                                  } else {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text("Failed to save. Check server logs (IIS).")),
                                    );
                                  }
                                } catch (e) {
                                  // 8. Catch unexpected network errors (like wrong IP)
                                  if (mounted) Navigator.pop(context);
                                  print("Error during save: $e");
                                }
                              },
                              child: Container(
                                height: consts.largeTextSize + consts.smallTextSize * 2,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF1E3A8A),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Center(
                                    child: myTextStyleBoldColor(
                                        'Create Architecture',
                                        consts.mediumTextSize,
                                        Colors.white,
                                        consts
                                    )
                                ),
                              ),
                            ),
                          ],
                        ),
                      )
                    ],
                  ),
                )
              )
            )
        ),
      ),

      bottomNavigationBar: // FOOTER
      appBottomNavBar(
        context: context,
        activeScreen: "cpu",
      )
    );
  }

  //method to filter selected Input, output register
  List<String> getFilteredRegisters(String? excludeValue) {
    return registers
        .where((reg) => reg != excludeValue)
        .toList();
  }

  Widget registerDropdown({
    required String hint,
    required String? selectedValue,
    required Function(String?) onChanged,
    required List<String> items,
  }) {
    return DropdownButtonFormField<String>(
      value: items.contains(selectedValue) ? selectedValue : null,

      isExpanded: true,

      decoration: InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: const Color(0xFFF8FAFC),

        contentPadding:
        const EdgeInsets.symmetric(horizontal: 12, vertical: 10),

        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide: const BorderSide(color: Colors.grey, width: 1.1),
        ),

        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(8),
          borderSide:
          const BorderSide(color: Color(0xFF7FB0FF), width: 2),
        ),
      ),

      dropdownColor: const Color(0xFFF8FAFC),

      onChanged: onChanged,

      items: items.map((reg) {
        return DropdownMenuItem(
          value: reg,
          child: Text(reg),
        );
      }).toList(),
    );
  }
}


class OperandRow {
  String type; // 'Register', 'Memory', 'Immediate'
  bool isDestination;

  OperandRow({
    required this.type,
    this.isDestination = false, // Default to false
  });
}