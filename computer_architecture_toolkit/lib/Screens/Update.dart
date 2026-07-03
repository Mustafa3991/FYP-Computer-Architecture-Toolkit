import 'dart:math';
import 'package:computer_architecture_toolkit/Shared/Styles.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import '../Services/ApiService.dart';
import '../Shared/Constants.dart';
import '../models/AddressingModes.dart';
import '../models/Architecture.dart';
import '../models/ArchitectureDetailsDTO.dart';
import '../models/Instruction.dart';
import '../models/Register.dart';
import 'InstructionDesign.dart';

class UpdateScreen extends StatefulWidget {
  final int selectedArchId;
  const UpdateScreen({super.key, required this.selectedArchId});

  @override
  State<UpdateScreen> createState() => _UpdateScreenState();
}

class _UpdateScreenState extends State<UpdateScreen> {

  //Architectural Specs Configuration
  String architectureName = "";
  final TextEditingController ArchController = TextEditingController();
  final TextEditingController MemoryController = TextEditingController();
  final TextEditingController BusController = TextEditingController();
  final TextEditingController StackSizeController = TextEditingController();
  final TextEditingController NoOfRegController = TextEditingController();
  final TextEditingController NoOfInsController = TextEditingController();

  //Register Specs Configuration
  late Constants consts = new Constants(context);
  int selectedIndex1 = 0; // default selected index (first item)
  final _formKey1 = GlobalKey<FormState>();
  final TextEditingController flagRegNameController = TextEditingController();
  final TextEditingController flagRegActionController = TextEditingController();
  final TextEditingController gpRegNameController = TextEditingController();

  final TextEditingController modeSymbolController = TextEditingController();

  //Instruction Specs Configuration
  int selectedIndex2 = 0; // default selected index (first item)
  bool isInterruptInstruction = false;
  String interruptSymbol = '1';
  List<OperandRow> operandRows = [
    OperandRow(type: 'Register'),
  ];
  final _formKey2 = GlobalKey<FormState>();
  final TextEditingController opCodeController = TextEditingController();
  final TextEditingController mnemonicController = TextEditingController();
  final TextEditingController microOperationInsController = TextEditingController();
  String? selectedMode;
  final List<String> AddressingModeOptions = ['Direct Addressing Mode', 'Indirect Addressing Mode', 'Indexed Addressing Mode'];
  String? selectedModeCode;
  final List<String> codes = ['00', '01', '10', '11'];

  //Input, Output register selection list
  // This dynamically generates the list based on current register names
  List<String> get dynamicRegisterNames {
    return registers.map((reg) => reg.Name).where((name) => name.isNotEmpty).toList();
  }
  String? selectedInputReg;
  String? selectedOutputReg;

  late Architecture architecture;
  List<Register> registers = [];
  List<Instruction> instructions = [];
  List<AddressingModes> modes = [];

  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadArchitectureData();
  }

  Future<void> _loadArchitectureData() async {
    try {
      final details = await apiService.getArchitectureDetails(widget.selectedArchId);

      if (details != null) {
        setState(() {
          // 2. Sync the Lists
          architecture = details.architecture;
          registers = details.registers;
          instructions = details.instructions;
          modes = details.addressingModes;

          // 3. Populate Architecture Controllers
          ArchController.text = architecture.Name;
          MemoryController.text = architecture.MemorySize.toString();
          BusController.text = architecture.BusSize.toString();
          StackSizeController.text = architecture.StackSize.toString();
          NoOfRegController.text = architecture.NumberOfRegisters.toString();
          NoOfInsController.text = architecture.NumberOfInstructions.toString();

          // 4. Populate FIRST Register
          if (registers.isNotEmpty) {
            var firstReg = registers[0];
            if (firstReg.FlagStatus) {
              flagRegNameController.text = firstReg.Name;
              flagRegActionController.text = firstReg.Action ?? "";
              gpRegNameController.text = "";
            } else {
              gpRegNameController.text = firstReg.Name;
              flagRegNameController.text = "";
              flagRegActionController.text = "";
            }
          }

          // 5. Populate FIRST Instruction
          if (instructions.isNotEmpty) {
            var firstIns = instructions[0];
            mnemonicController.text = firstIns.Mnemonics;
            opCodeController.text = firstIns.Opcode;
            microOperationInsController.text = firstIns.Action;

            // Update the interrupt state for the UI
            isInterruptInstruction = firstIns.InterruptSymbol != null;
            interruptSymbol = firstIns.InterruptSymbol ?? '1';

            // Initialize operandRows based on backend count
            // FIX: Rebuild the rows using the ACTUAL types from the DB
            operandRows = [];

            // Operand 1
            if (firstIns.Operand1 != null && firstIns.Operand1!.isNotEmpty) {
              operandRows.add(OperandRow(
                type: firstIns.Operand1!.toLowerCase(),
                isDestination: firstIns.DestinationOperand == 0,
              ));
            }

            // Operand 2
            if (firstIns.Operand2 != null && firstIns.Operand2!.isNotEmpty) {
              operandRows.add(OperandRow(
                type: firstIns.Operand2!.toLowerCase(),
                isDestination: firstIns.DestinationOperand == 1,
              ));
            }

            // Operand 3
            if (firstIns.Operand3 != null && firstIns.Operand3!.isNotEmpty) {
              operandRows.add(OperandRow(
                type: firstIns.Operand3!.toLowerCase(),
                isDestination: firstIns.DestinationOperand == 2,
              ));
            }

            // Final fallback safety check
            if (operandRows.isEmpty && !isInterruptInstruction) {
              operandRows = [OperandRow(type: 'register')];
            }
          }

          isLoading = false;
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Failed to load architecture data.")),
        );
      }
    } catch (e) {
      print("Error loading data: $e");
      setState(() => isLoading = false);
    }
  }

  // Create an instance of your service
  final ApiService apiService = ApiService();

  Future<void> _handleFinalUpdate() async {

    // 1. IMPORTANT: Sync the current screen state to the lists first!
    _syncCurrentData();

    // Construct the DTO using the exact names from your model class
    final updatedDetails = ArchitectureDetailsDTO(
      architecture: Architecture(
        ArchitectureID: widget.selectedArchId, // Fixed case
        Name: ArchController.text,            // Fixed case
        MemorySize: int.tryParse(MemoryController.text) ?? 0,
        BusSize: int.tryParse(BusController.text) ?? 0,
        StackSize: int.tryParse(StackSizeController.text) ?? 0,
        NumberOfRegisters: registers.length, // Providing counts
        NumberOfInstructions: instructions.length,
      ),
      registers: registers,
      instructions: instructions,
      addressingModes: modes,
    );

    bool success = await apiService.updateFullArchitecture(widget.selectedArchId, updatedDetails);

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Architecture Updated!"))
      );
      Navigator.pop(context);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Update failed. Check connection."))
      );
    }
  }

  void _syncCurrentData() {
    // 1. Sync Registers with FlagStatus and Auto-Generated Codes
    if (registers.isNotEmpty) {
      var currentReg = registers[currentRegisterIndex];

      // Identify which controller to use based on FlagStatus
      if (currentReg.FlagStatus) {
        currentReg.Name = flagRegNameController.text;
        currentReg.Action = flagRegActionController.text;
      } else {
        currentReg.Name = gpRegNameController.text;
        currentReg.Action = null; // General Purpose registers have no action code
      }

      // Recalculate RegisterCodes for the entire list to ensure consistency
      // This ensures that if the number of registers changed, the bit-width updates.
      int requiredBits = (registers.length <= 1)
          ? 1
          : (log(registers.length) / log(2)).ceil();

      for (int i = 0; i < registers.length; i++) {
        registers[i].RegisterCode = i.toRadixString(2).padLeft(requiredBits, '0');
      }
    }

    // 2. Sync Addressing Modes
    if (modes.isNotEmpty) {
      modes[currentModeIndex].AddressingModeName = selectedMode ?? "";
      modes[currentModeIndex].AddressingModeCode = selectedModeCode ?? "";
      modes[currentModeIndex].AddressingModeSymbol = modeSymbolController.text;
    }

    // 3. Sync Instructions
    if (instructions.isNotEmpty) {
      var currentIns = instructions[currentInstructionIndex];
      currentIns.Mnemonics = mnemonicController.text;
      currentIns.Opcode = opCodeController.text;
      currentIns.Action = microOperationInsController.text;
      currentIns.InputRegister = selectedInputReg ?? "";
      currentIns.OutputRegister = selectedOutputReg ?? "";

      // SYNC OPERANDS TO MODEL
      currentIns.InterruptSymbol = isInterruptInstruction ? interruptSymbol : null;
      currentIns.NumberOfOperands = isInterruptInstruction ? 0 : operandRows.length;

      // Map the list to the individual database columns
      currentIns.Operand1 = (operandRows.length >= 1) ? operandRows[0].type : null;
      currentIns.Operand2 = (operandRows.length >= 2) ? operandRows[1].type : null;
      currentIns.Operand3 = (operandRows.length >= 3) ? operandRows[2].type : null;

      // Save destination index (returns -1 if none selected)
      currentIns.DestinationOperand = operandRows.indexWhere((r) => r.isDestination);
    }
  }

  int currentInstructionIndex = 0;
  int currentRegisterIndex = 0; // The single counter for both sections
  int currentModeIndex = 0;

  void nextRegister() {
    if (registers.isEmpty) return;

    setState(() {
      // 1. SAVE current values before moving
      var currentReg = registers[currentRegisterIndex];

      // If it was a flag register, save from the flag controller
      if (currentReg.FlagStatus) {
        currentReg.Name = flagRegNameController.text;
        currentReg.Action = flagRegActionController.text;
      } else {
        // If GP, save from GP controller and keep Action null
        currentReg.Name = gpRegNameController.text;
        currentReg.Action = null;
      }

      // 2. ADVANCE
      if (currentRegisterIndex < registers.length - 1) {
        currentRegisterIndex++;
        var nextReg = registers[currentRegisterIndex];

        // 3. POPULATE controllers based on the NEXT register's type
        if (nextReg.FlagStatus) {
          // It's a Flag Register
          flagRegNameController.text = nextReg.Name;
          flagRegActionController.text = nextReg.Action ?? "";
          gpRegNameController.clear(); // Clear the other UI section
        } else {
          // It's a General Purpose Register
          gpRegNameController.text = nextReg.Name;
          flagRegNameController.clear();
          flagRegActionController.clear();
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("All registers reviewed.")),
        );
      }
    });
  }

  void nextInstruction() {
    if (instructions.isEmpty) return;

    setState(() {
      // SAVE current values
      instructions[currentInstructionIndex].Mnemonics = mnemonicController.text;
      instructions[currentInstructionIndex].Opcode = opCodeController.text;
      instructions[currentInstructionIndex].Action = microOperationInsController.text;

      if (currentInstructionIndex < instructions.length - 1) {
        currentInstructionIndex++;

        var nextIns = instructions[currentInstructionIndex];

        // UPDATE controllers for the next instruction
        mnemonicController.text = nextIns.Mnemonics;
        opCodeController.text = nextIns.Opcode;
        microOperationInsController.text = nextIns.Action;

        // Update selection states
        isInterruptInstruction = nextIns.InterruptSymbol != null;
        interruptSymbol = nextIns.InterruptSymbol ?? '1';
        selectedInputReg = nextIns.InputRegister.isEmpty ? null : nextIns.InputRegister;
        selectedOutputReg = nextIns.OutputRegister.isEmpty ? null : nextIns.OutputRegister;

        // Rebuild operand rows based on the next instruction's count
        // FIX: Pull actual data for the next instruction
        // Reset the list before rebuilding
        operandRows = [];

// Operand 1
        if (nextIns.Operand1 != null && nextIns.Operand1!.isNotEmpty) {
          operandRows.add(OperandRow(
            type: nextIns.Operand1!.toLowerCase(),
            isDestination: nextIns.DestinationOperand == 0,
          ));
        }

// Operand 2
        if (nextIns.Operand2 != null && nextIns.Operand2!.isNotEmpty) {
          operandRows.add(OperandRow(
            type: nextIns.Operand2!.toLowerCase(),
            isDestination: nextIns.DestinationOperand == 1,
          ));
        }

// Operand 3
        if (nextIns.Operand3 != null && nextIns.Operand3!.isNotEmpty) {
          operandRows.add(OperandRow(
            type: nextIns.Operand3!.toLowerCase(),
            isDestination: nextIns.DestinationOperand == 2,
          ));
        }

// Final fallback safety check
        if (operandRows.isEmpty && !isInterruptInstruction) {
          operandRows = [OperandRow(type: 'register')];
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("All instructions reviewed.")),
        );
      }
    });
  }

  void nextAddressingMode() {
    if (modes.isEmpty) return;

    setState(() {
      // 1. CAPTURE
      modes[currentModeIndex].AddressingModeName = selectedMode ?? "";
      modes[currentModeIndex].AddressingModeCode = selectedModeCode ?? "";
      modes[currentModeIndex].AddressingModeSymbol = modeSymbolController.text;

      // 2. ADVANCE
      if (currentModeIndex < modes.length - 1) {
        currentModeIndex++;

        // 3. POPULATE
        selectedMode = modes[currentModeIndex].AddressingModeName;
        selectedModeCode = modes[currentModeIndex].AddressingModeCode;
        modeSymbolController.text = modes[currentModeIndex].AddressingModeSymbol ?? "";
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("All addressing modes reviewed")),
        );
      }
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

      body: isLoading
        ? const Center(child: CircularProgressIndicator()) // Show this while waiting
        : SingleChildScrollView(
        child: Column(
          children: [
            Padding(padding: EdgeInsets.all(16),
              child: Column(
                spacing: 15,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('Edit Architecture', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Color(0xFF1E3A8A)),),
                    ],
                  ),
                  Card(
                    color: Colors.white,
                    elevation: 5,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Center(child: Text('CPU DESIGN', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1E3A8A), fontSize: 20),)),
                          SizedBox(height: 28,),

                          Text('Architecture Name',
                            textAlign: TextAlign.left,
                          ),
                          SizedBox(height: 8,),
                          TextFormField(
                            controller: ArchController,
                            decoration: appTextFieldDecoration(hint: 'Enter Architecture Name'),
                          ),
                          SizedBox(height: 12,),

                          Text('Memory Size'),
                          SizedBox(height: 8,),

                          TextFormField(
                            controller: MemoryController,
                            decoration: appTextFieldDecoration(hint: 'Enter Memory Size'),
                          ),
                          SizedBox(height: 12,),

                          Text('Bus Size'),
                          SizedBox(height: 8,),

                          TextFormField(
                            controller: BusController,
                            decoration: appTextFieldDecoration(hint: 'Enter Bus Size'),
                          ),
                          SizedBox(height: 12,),

                          Text('Stack Size'),
                          SizedBox(height: 8,),

                          TextFormField(
                            controller: StackSizeController,
                            decoration: appTextFieldDecoration(hint: 'Enter Stack Size'),
                          ),
                          SizedBox(height: 12,),

                          Text('No of Registers'),
                          SizedBox(height: 8,),

                          TextFormField(
                            controller: NoOfRegController,
                            decoration: appTextFieldDecoration(hint: 'Enter No of Registers'),
                          ),
                          SizedBox(height: 12,),

                          Text('No of Instructions'),
                          SizedBox(height: 8,),

                          TextFormField(
                            controller: NoOfInsController,
                            decoration: appTextFieldDecoration(hint: 'Enter No of Instructions'),
                          ),
                          SizedBox(height: 24,),

                          GestureDetector(
                            onTap: () {
                              // 1. Validation check
                              if (ArchController.text.isEmpty || MemoryController.text.isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text('Please fill in Architecture Name and Memory Size')),
                                );
                                return;
                              }

                              // 2. Logic: Sync the controllers to the local 'architecture' object
                              setState(() {
                                architecture.Name = ArchController.text;
                                architecture.MemorySize = int.tryParse(MemoryController.text) ?? 0;
                                architecture.BusSize = int.tryParse(BusController.text) ?? 0;
                                architecture.StackSize = int.tryParse(StackSizeController.text) ?? 0;
                                // We don't usually let the user edit counts manually if the lists determine them,
                                // but we'll save them for consistency.
                                architecture.NumberOfRegisters = int.tryParse(NoOfRegController.text) ?? registers.length;
                                architecture.NumberOfInstructions = int.tryParse(NoOfInsController.text) ?? instructions.length;
                              });

                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Architecture Specs Saved Locally')),
                              );
                            },
                            child: Container(
                              height: 45,
                              decoration: BoxDecoration(
                                color: Color(0xFF1E3A8A),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Center(child: Text('Add', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),)),
                            ),
                          ),
                          SizedBox(height: 18,),
                        ],
                      ),
                    ),
                  ),


//////////////////////////////////////////// REGISTER DESIGN SECTION /////////////////////////////////////////////////////////////////////////////////////////
                  Form(
                    key: _formKey1,
                    child: Column(
                      children: [
                        // --- Register Design Card ---
                        Card(
                          color: Colors.white,
                          elevation: 5,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Padding(
                            padding: EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Register Design Title
                                Center(
                                  child: Text(
                                    'Register Design',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 20, // largeTextSize + smallTextSize
                                      color: Color(0xFF1E3A8A),
                                    ),
                                  ),
                                ),
                                SizedBox(height: 16),

                                // Add Registers subtitle
                                Text(
                                  'Add Registers',
                                  style: TextStyle(fontSize: 18),
                                ),
                                // SizedBox(height: 12),

                                // // Flag Register Name
                                // Text(
                                //   'Flag Register Name',
                                //   style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                // ),
                                // SizedBox(height: 8),
                                // TextFormField(
                                //   controller: flagRegNameController,
                                //   decoration: InputDecoration(
                                //     hintText: 'Enter Flag Register Name',
                                //     border: OutlineInputBorder(
                                //       borderRadius: BorderRadius.circular(8),
                                //     ),
                                //     contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                //   ),
                                // ),
                                // SizedBox(height: 8),

                                // // Flag Register Action
                                // Text(
                                //   'Flag Register Action',
                                //   style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                // ),
                                // SizedBox(height: 8),
                                // TextFormField(
                                //   controller: flagRegActionController,
                                //   decoration: InputDecoration(
                                //     hintText: 'Flag Register Action(Java)',
                                //     border: OutlineInputBorder(
                                //       borderRadius: BorderRadius.circular(8),
                                //     ),
                                //     contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                //   ),
                                //   minLines: 6,
                                //   maxLines: 6,
                                //   keyboardType: TextInputType.multiline,
                                // ),
                                // SizedBox(height: 8),
                                //
                                // Row(
                                //   mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                //   children: [
                                //     //Button to navigate through the list of registers
                                //     Expanded(
                                //       child: GestureDetector(
                                //         onTap: () {
                                //           nextRegister();
                                //         },
                                //         child: Container(
                                //           height: 45,
                                //           // width: double.infinity,
                                //           decoration: BoxDecoration(
                                //             color: Color(0xFF1E3A8A),
                                //             borderRadius: BorderRadius.circular(8),
                                //           ),
                                //           child: Center(child: Text('Next', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),)),
                                //         ),
                                //       ),
                                //     ),
                                //   ],
                                // ),

                                // SizedBox(height: 16),
                                SizedBox(height: 16),

                                // General Purpose Register Name
                                Text(
                                  'General Purpose Register Name',
                                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                ),
                                SizedBox(height: 8),
                                TextFormField(
                                  controller: gpRegNameController,
                                  decoration: InputDecoration(
                                    hintText: 'Enter General Purpose Register Name',
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                  ),
                                ),
                                SizedBox(height: 8),

                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    //Button to navigate through the list of registers
                                    Expanded(
                                      child: GestureDetector(
                                        onTap: () {
                                          nextRegister();
                                        },
                                        child: Container(
                                          height: 45,
                                          // width: double.infinity,
                                          decoration: BoxDecoration(
                                            color: Color(0xFF1E3A8A),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Center(child: Text('Next', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),)),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),

                        SizedBox(height: 16),

                        // -------------------------------- Addressing Modes Card -------------------------------
                        Card(
                          color: Colors.white,
                          elevation: 5,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Padding(
                            padding: EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Add Addressing Modes',
                                  style: TextStyle(fontSize: 18),
                                ),
                                SizedBox(height: 16),

                                // Addressing Modes
                                Text(
                                  'Addressing Modes',
                                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                ),
                                SizedBox(height: 8),
                                InputDecorator(
                                  decoration: InputDecoration(
                                    hintText: 'Select Addressing Mode',
                                    hintStyle: TextStyle(color: Colors.grey),
                                    filled: true,
                                    fillColor: Color(0xFFF8FAFC),
                                    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      borderSide: BorderSide(color: Colors.grey, width: 1.2),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      borderSide: BorderSide(color: Color(0xFF7FB0FF), width: 3),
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
                                      value: selectedMode,
                                      hint: Text('Select Addressing Mode', style: TextStyle(color: Colors.grey)),
                                      isExpanded: true,
                                      dropdownColor: Color(0xFFF8FAFC),
                                      elevation: 4,
                                      onChanged: (value) => setState(() => selectedMode = value),
                                      items: AddressingModeOptions.map((mode) => DropdownMenuItem<String>(
                                        value: mode,
                                        child: Text(mode),
                                      )).toList(),
                                    ),
                                  ),
                                ),
                                SizedBox(height: 8),

                                // Addressing Mode Code
                                Text(
                                  'Addressing Mode Code',
                                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                ),
                                SizedBox(height: 8),
                                InputDecorator(
                                  decoration: InputDecoration(
                                    hintText: 'Select Addressing Mode Code',
                                    hintStyle: TextStyle(color: Colors.grey),
                                    filled: true,
                                    fillColor: Color(0xFFF8FAFC),
                                    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                    enabledBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      borderSide: BorderSide(color: Colors.grey, width: 1.2),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                      borderSide: BorderSide(color: Color(0xFF7FB0FF), width: 3),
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
                                      value: selectedModeCode,
                                      hint: Text('Select Addressing Mode Code', style: TextStyle(color: Colors.grey)),
                                      isExpanded: true,
                                      dropdownColor: Color(0xFFF8FAFC),
                                      elevation: 4,
                                      onChanged: (value) => setState(() => selectedModeCode = value),
                                      items: codes.map((mode) => DropdownMenuItem<String>(
                                        value: mode,
                                        child: Text(mode),
                                      )).toList(),
                                    ),
                                  ),
                                ),
                                SizedBox(height: 8),

                                // Addressing Mode Symbol
                                Text(
                                  'Addressing Mode Symbol',
                                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                ),
                                SizedBox(height: 8),
                                TextFormField(
                                  controller: modeSymbolController,
                                  decoration: InputDecoration(
                                    hintText: 'Enter Addressing Mode Symbol',
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                  ),
                                ),
                                SizedBox(height: 16),

                                // ADD Button for Addressing Mode
                                GestureDetector(
                                  onTap: () {
                                    nextAddressingMode();
                                  },
                                  child: Container(
                                    height: 48,
                                    decoration: BoxDecoration(
                                      color: Color(0xFF1E3A8A),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Center(
                                      child: Text(
                                        'Next',
                                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),


///////////////////////////////////////////////// INSTRUCTION DESIGN SECTION ////////////////////////////////////////////////////////////////////////////////////////
                  Card(
                    color: Colors.white,
                    elevation: 5,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Column(
                        children: [
                          Form(
                            key: _formKey2,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [

                                // Instruction Design Title
                                Center(
                                  child: Text(
                                    'Instruction Design',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 20, // largeTextSize + smallTextSize
                                      color: Color(0xFF1E3A8A),
                                    ),
                                  ),
                                ),
                                SizedBox(height: 8),

                                // Interrupt Instruction Checkbox
                                CheckboxListTile(
                                  title: const Text('Interrupt Instruction'),
                                  value: isInterruptInstruction,
                                  controlAffinity: ListTileControlAffinity.leading,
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

                                // Operation Code
                                Text(
                                  'Operation Code',
                                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                ),
                                SizedBox(height: 8),
                                TextFormField(
                                  keyboardType: TextInputType.number,
                                  controller: opCodeController,
                                  decoration: InputDecoration(
                                    hintText: 'Enter Operation Code',
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                  ),
                                  validator: (value) {
                                    if (value == null || value.trim().isEmpty) {
                                      return 'Operation Code is required';
                                    }
                                    return null;
                                  },
                                ),
                                SizedBox(height: 8),

                                // Mnemonic
                                Text(
                                  'Mnemonic',
                                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                ),
                                SizedBox(height: 8),
                                TextFormField(
                                  controller: mnemonicController,
                                  textCapitalization: TextCapitalization.characters,
                                  decoration: InputDecoration(
                                    hintText: 'Enter Mnemonic',
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                  ),
                                  validator: (value) {
                                    if (value == null || value.trim().isEmpty) {
                                      return 'Mnemonic is required';
                                    }
                                    return null;
                                  },
                                ),
                                SizedBox(height: 16),

                                // Conditional: Interrupt Symbol or Operand Rows
                                isInterruptInstruction
                                    ? Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Interrupt Symbol',
                                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                    ),
                                    SizedBox(height: 8),
                                    InputDecorator(
                                      decoration: InputDecoration(
                                        hintText: 'Select Interrupt Symbol',
                                        hintStyle: TextStyle(color: Colors.grey),
                                        filled: true,
                                        fillColor: Color(0xFFF8FAFC),
                                        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                                        enabledBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(8),
                                          borderSide: BorderSide(color: Colors.grey, width: 1.2),
                                        ),
                                        focusedBorder: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(8),
                                          borderSide: BorderSide(color: Color(0xFF7FB0FF), width: 3),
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
                                          hint: Text('Select Interrupt Symbol', style: TextStyle(color: Colors.grey)),
                                          isExpanded: true,
                                          dropdownColor: Color(0xFFF8FAFC),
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
                                    // Headers
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            'Operands',
                                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                          ),
                                        ),
                                        Expanded(
                                          child: Text(
                                            'Destination',
                                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                          ),
                                        ),
                                      ],
                                    ),
                                    SizedBox(height: 8),

                                    /// DYNAMIC ROWS (Cleaned up for Assembler Workflow with Safety Logic)
                                    Column(
                                      children: List.generate(operandRows.length, (index) {
                                        final row = operandRows[index];

                                        return Padding(
                                          padding: const EdgeInsets.symmetric(vertical: 6),
                                          child: Row(
                                            children: [
                                              // Label: "Operand 1, 2, etc."
                                              Expanded(
                                                flex: 2,
                                                child: myTextStyleLeft(
                                                  'Operand ${index + 1}',
                                                  consts.mediumTextSize,
                                                  consts,
                                                ),
                                              ),

                                              // Dropdown Selector
                                              Expanded(
                                                flex: 3,
                                                child: InputDecorator(
                                                  decoration: InputDecoration(
                                                    hintText: 'Select Type',
                                                    hintStyle: TextStyle(color: AppColors.hintText),
                                                    filled: true,
                                                    fillColor: AppColors.textFieldFill,
                                                    contentPadding: EdgeInsets.symmetric(
                                                        horizontal: 16,
                                                        vertical: consts.smallerTextSize
                                                    ),
                                                    enabledBorder: OutlineInputBorder(
                                                      borderRadius: BorderRadius.circular(8),
                                                      borderSide: BorderSide(color: AppColors.textFieldBorder, width: 1.2),
                                                    ),
                                                    focusedBorder: OutlineInputBorder(
                                                      borderRadius: BorderRadius.circular(8),
                                                      borderSide: BorderSide(color: const Color(0xFF7FB0FF), width: 3),
                                                    ),
                                                  ),
                                                  child: DropdownButtonHideUnderline(
                                                    child: DropdownButton<String>(
                                                      // Safety logic: ensures if row.type is null or weird, it shows the hint instead of crashing
                                                      value: ['register', 'memory', 'immediate'].contains(row.type?.toLowerCase())
                                                          ? row.type?.toLowerCase()
                                                          : null,
                                                      isExpanded: true,
                                                      dropdownColor: AppColors.textFieldFill,
                                                      hint: Text('Select Type', style: TextStyle(color: AppColors.hintText)),
                                                      onChanged: (String? newValue) {
                                                        if (newValue != null) {
                                                          setState(() {
                                                            row.type = newValue;
                                                          });
                                                        }
                                                      },
                                                      items: const [
                                                        DropdownMenuItem(value: 'register', child: Text('Register')),
                                                        DropdownMenuItem(value: 'memory', child: Text('Memory')),
                                                        DropdownMenuItem(value: 'immediate', child: Text('Immediate')),
                                                        DropdownMenuItem(value: 'Indirect', child: Text('Indirect')),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                              ),

                                              mySmallSpacing(consts),

                                              // Action Buttons Group (Radio, Delete, Add)
                                              Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  // Destination Radio Button
                                                  SizedBox(
                                                    width: 40,
                                                    child: Radio<bool>(
                                                      value: true,
                                                      groupValue: row.isDestination,
                                                      visualDensity: VisualDensity.compact,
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
                                                    )
                                                  else
                                                    const SizedBox(width: 35), // Alignment placeholder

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
                                                              operandRows.add(
                                                                OperandRow(
                                                                  type: 'register',
                                                                  isDestination: false,
                                                                ),
                                                              );
                                                            });
                                                          } else {
                                                            // User feedback for the limit
                                                            ScaffoldMessenger.of(context).showSnackBar(
                                                              const SnackBar(
                                                                content: Text("Maximum of 3 operands allowed."),
                                                                duration: Duration(seconds: 2),
                                                              ),
                                                            );
                                                          }
                                                        },
                                                      ),
                                                    )
                                                  else
                                                    const SizedBox(width: 35), // Keeps alignment consistent
                                                ],
                                              ),
                                            ],
                                          ),
                                        );
                                      }),
                                    ),
                                  ],
                                ),

                                SizedBox(height: 8),

                                // Micro-Operation
                                Text(
                                  'Micro-Operation',
                                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                ),
                                SizedBox(height: 8),
                                TextFormField(
                                  controller: microOperationInsController,
                                  decoration: InputDecoration(
                                    hintText: 'Enter Micro-Operation',
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 48),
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
                                // SizedBox(height: 8),

                                SizedBox(height: 16),
                                SizedBox(height: 12,),

                                if(isInterruptInstruction)
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment
                                        .start,
                                    children: [

                                      const Text(
                                        "Input Register",
                                        style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16),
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
                                        items: getFilteredRegisters(
                                            selectedOutputReg),
                                      ),

                                      const SizedBox(height: 16),

                                      const Text(
                                        "Output Register",
                                        style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16),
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
                                        items: getFilteredRegisters(
                                            selectedInputReg),
                                      ),
                                    ],
                                  ),

                                SizedBox(height: 16),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    //Button to navigate through the list of registers
                                    Expanded(
                                      child: GestureDetector(
                                        onTap: () {
                                          nextInstruction();
                                        },
                                        child: Container(
                                          height: 45,
                                          // width: double.infinity,
                                          decoration: BoxDecoration(
                                            color: Color(0xFF1E3A8A),
                                            borderRadius: BorderRadius.circular(8),
                                          ),
                                          child: Center(child: Text('Next', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),)),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),

                                SizedBox(height: 16),

                                // Create Architecture Button
                                GestureDetector(
                                  onTap: () {
                                    _handleFinalUpdate();
                                  },
                                  child: Container(
                                    height: 48,
                                    decoration: BoxDecoration(
                                      color: Color(0xFF1E3A8A),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Center(
                                      child: Text(
                                        'Update Architecture',
                                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.white),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                ],
              )
            )
          ],
        ),
      ),
      bottomNavigationBar: appBottomNavBar(context: context, activeScreen: 'dashboard'),
    );
  }

  //method to filter selected Input, output register
  List<String> getFilteredRegisters(String? excludeValue) {
    return dynamicRegisterNames
        .where((name) => name != excludeValue)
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