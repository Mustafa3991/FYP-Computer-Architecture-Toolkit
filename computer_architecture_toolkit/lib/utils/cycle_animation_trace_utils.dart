import 'dart:convert';
import 'dart:math';

class Cycle {
  final String tState;
  final int clockCycle;
  final String stage;
  final String instruction;
  final String microOperation;
  final Map<String, dynamic> registers;
  final Map<String, int> flags;
  final Map<String, dynamic> memory;
  final List<String> changedRegisters;
  final List<String> changedFlags;
  final List<String> changedMemory;

  Cycle({
    required this.tState,
    required this.clockCycle,
    required this.stage,
    required this.instruction,
    required this.microOperation,
    required this.registers,
    required this.flags,
    required this.memory,
    this.changedRegisters = const [],
    this.changedFlags = const [],
    this.changedMemory = const [],
  });
}

class CycleAnimationTrace {
  static const List<String> defaultFlags = ["Zero", "Carry", "Sign", "Overflow"];
  static const int defaultBitSize = 32;

  static const Map<String, int> backendFlagIndices = {
    'CARRY': 0,
    'OVERFLOW': 1,
    'SIGN': 2,
    'ZERO': 3
  };

  static String normalize(String? value) => (value ?? "").trim().toUpperCase();

  static dynamic cleanValue(dynamic value) {
    if (value == null || value == "" || value == "-" || value == "null") return 0;
    return value;
  }

  static Map<String, int> createInitialFlags() {
    return {"Carry": 0, "Overflow": 0, "Sign": 0, "Zero": 0};
  }

  static Map<String, dynamic> createInitialRegisters(Map architecture, List steps) {
    Map<String, dynamic> names = {};

    // 1. Get EVERY register defined in the architecture JSON
    // This ensures all 8 registers show up, not just the ones in assembly
    var archRegs = architecture['generalRegisters'] ?? architecture['registers'] ?? [];
    for (var reg in archRegs) {
      if (reg['isFlagRegister'] != true) {
        String name = reg['name'] ?? "";
        if (name.isNotEmpty) {
          names[name] = 0;
        }
      }
    }

    // 2. Safety Fallback: Ensure registers found in assembly also exist
    for (var step in steps) {
      var parsed = parseInstructionLine(step['instructionText']);
      for (var op in parsed['operands']!) {
        if (looksLikeRegister(op) && !names.containsKey(op)) {
          names[op] = 0;
        }
      }
    }
    return names;
  }

  static Map<String, List<dynamic>> parseInstructionLine(String? text) {
    text = (text ?? "").trim();
    int firstSpace = text.indexOf(RegExp(r'\s'));
    if (firstSpace == -1) {
      return {'mnemonic': [text], 'operands': []};
    }
    String mnemonic = text.substring(0, firstSpace).trim();
    String operandText = text.substring(firstSpace + 1).trim();
    List<String> operands = operandText.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
    return {'mnemonic': [mnemonic], 'operands': operands};
  }

  static bool looksLikeRegister(String op) {
    if (op.isEmpty || op.startsWith('[') || double.tryParse(op.replaceFirst('#', '')) != null) return false;
    return RegExp(r'^[A-Za-z][A-Za-z0-9_]*$').hasMatch(op);
  }

  static int wrapToSigned(num value, int bitSize) {
    num modulo = pow(2, bitSize);
    num signLimit = pow(2, bitSize - 1);
    int wrapped = ((value % modulo) + modulo).toInt() % modulo.toInt();
    if (wrapped >= signLimit) {
      wrapped = (wrapped - modulo).toInt();
    }
    return wrapped;
  }

  static List<Cycle> buildTrace({
    required Map countResult,
    required Map architecture,
    required dynamic executionResult,
  }) {
    List steps = countResult['steps'] ?? [];
    List<Cycle> trace = [];

    // 1. Setup Initial State
    Map<String, dynamic> registers = createInitialRegisters(architecture, steps);
    Map<String, int> flags = createInitialFlags();
    Map<String, dynamic> memory = {};

    // 2. Prepare the FINAL data from your backend JSON
    // Since the backend gives final state, we'll apply it at the very end of the animation
    List<dynamic> finalRegList = executionResult['Registers'] ?? [];
    List<dynamic> finalFlagList = executionResult['Flags'] ?? [];
    Map<String, dynamic> finalMemory = executionResult['MemorySummary'] ?? {};

    int tIndex = 0;

    for (int i = 0; i < steps.length; i++) {
      bool isLastInstruction = (i == steps.length - 1);
      var step = steps[i];
      String instr = step['instructionText'] ?? "";
      int fetch = int.tryParse(step['fetchCycles'].toString()) ?? 0;
      int decode = int.tryParse(step['decodeCycles'].toString()) ?? 0;
      List actionSteps = step['actionSteps'] ?? ["Execute"];

      // COMBINED STAGES (Fetch, Decode, and initial Execute cycles)
      // We add all cycles for this instruction
      int totalCyclesForInstr = fetch + decode + actionSteps.length;

      for (int cycleInInstr = 0; cycleInInstr < totalCyclesForInstr; cycleInInstr++) {
        bool isVeryLastCycleOfProgram = (isLastInstruction && (cycleInInstr == totalCyclesForInstr - 1));

        String stage = "Execute";
        if (cycleInInstr < fetch) stage = "Fetch";
        else if (cycleInInstr < fetch + decode) stage = "Decode";

        // 3. APPLY UPDATES: Only on the very last cycle of the entire program
        if (isVeryLastCycleOfProgram) {
          // Update Registers using index (R0, R1, R2...)
          List<String> sortedRegNames = registers.keys.toList()..sort();
          for (int r = 0; r < finalRegList.length; r++) {
            if (r < sortedRegNames.length) {
              registers[sortedRegNames[r]] = finalRegList[r];
            }
          }

          // Update Flags using your backend indices: CARRY:0, OVERFLOW:1, SIGN:2, ZERO:3
          flags["Carry"] = (finalFlagList.length > 0 && finalFlagList[0] == true) ? 1 : 0;
          flags["Overflow"] = (finalFlagList.length > 1 && finalFlagList[1] == true) ? 1 : 0;
          flags["Sign"] = (finalFlagList.length > 2 && finalFlagList[2] == true) ? 1 : 0;
          flags["Zero"] = (finalFlagList.length > 3 && finalFlagList[3] == true) ? 1 : 0;

          // Update Memory
          memory.addAll(finalMemory);
        }

        trace.add(Cycle(
          tState: "T${tIndex + 1}",
          clockCycle: tIndex + 1,
          stage: stage,
          instruction: instr,
          microOperation: (stage == "Execute")
              ? actionSteps[cycleInInstr - (fetch + decode)].toString()
              : "$stage Stage",
          registers: Map.from(registers),
          flags: Map.from(flags),
          memory: Map.from(memory),
          // Highlight everything as "changed" on the last cycle to show the final result
          changedRegisters: isVeryLastCycleOfProgram ? registers.keys.toList() : [],
          changedFlags: isVeryLastCycleOfProgram ? ["Zero", "Carry", "Sign", "Overflow"] : [],
        ));
        tIndex++;
      }
    }
    return trace;
  }
}