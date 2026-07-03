const int defaultFetchCycles = 2;
const int defaultDecodeCycles = 1;
const int defaultExecuteCycles = 1;

const int memoryDirectPenalty = 7;
const int memoryIndirectPenalty = 12;
const int registerOrImmediatePenalty = 1;

class TimingData {
  final List<String> fetch;
  final List<String> decode;
  final List<String> execute;

  TimingData({
    required this.fetch,
    required this.decode,
    required this.execute,
  });
}

class CycleStep {
  final int lineNumber;
  final String originalLine;
  final String instructionText;
  final String mnemonic;

  final dynamic action;
  final List<String> actionSteps;

  final int fetchCycles;
  final int decodeCycles;
  final int executeCycles;
  final int totalCycles;

  final TimingData timing;
  final String reason;

  CycleStep({
    required this.lineNumber,
    required this.originalLine,
    required this.instructionText,
    required this.mnemonic,
    required this.action,
    required this.actionSteps,
    required this.fetchCycles,
    required this.decodeCycles,
    required this.executeCycles,
    required this.totalCycles,
    required this.timing,
    required this.reason,
  });
}

class CycleBreakdown {
  int fetch;
  int decode;
  int execute;
  int total;
  int unknownInstructions;

  CycleBreakdown({
    required this.fetch,
    required this.decode,
    required this.execute,
    required this.total,
    required this.unknownInstructions,
  });
}

class CountCycleResult {
  final int totalCycles;
  final int instructionCount;
  final String mode;
  final CycleBreakdown breakdown;
  final List<CycleStep> steps;

  CountCycleResult({
    required this.totalCycles,
    required this.instructionCount,
    required this.mode,
    required this.breakdown,
    required this.steps,
  });
}

class ParsedLine {
  final int lineNumber;
  final String rawLine;
  final String instructionText;
  final String mnemonic;
  final List<String> operands; // ADDED: Parsed out list of operands

  ParsedLine({
    required this.lineNumber,
    required this.rawLine,
    required this.instructionText,
    required this.mnemonic,
    required this.operands,
  });
}

class CountCycleService {

  static bool isEmptyValue(dynamic value) {
    return value == null || value == "" || value == "-" || value == "NULL" || value == "null";
  }

  static int toNumber(dynamic value, [int fallback = 0]) {
    if (value == null) return fallback;
    if (value is int) return value;
    return int.tryParse(value.toString()) ?? fallback;
  }

  static dynamic firstDefined(List<dynamic> values) {
    for (final value in values) {
      if (!isEmptyValue(value)) return value;
    }
    return null;
  }

  static String normalize(dynamic value) {
    return value.toString().trim().toUpperCase();
  }

  static List<dynamic> getArchitectureInstructions(Map<String, dynamic> architecture) {
    return architecture["Instructions"] ??
        architecture["instructions"] ??
        architecture["ArchitectureInstructions"] ??
        architecture["architectureInstructions"] ??
        [];
  }

  static List<String> splitMnemonicValues(dynamic value) {
    if (isEmptyValue(value)) return [];
    if (value is List) {
      return value.expand((item) => splitMnemonicValues(item)).toList();
    }
    return value.toString().split(RegExp(r'[,/|]+')).map((e) => normalize(e)).where((e) => e.isNotEmpty).toList();
  }

  static List<String> getInstructionMnemonicList(Map<String, dynamic> instruction) {
    final values = [
      instruction["Mnemonics"], instruction["mnemonics"],
      instruction["Mnemonic"], instruction["mnemonic"],
      instruction["InstructionName"], instruction["instructionName"],
      instruction["Name"], instruction["name"],
      instruction["Aliases"], instruction["aliases"],
      instruction["AlternativeMnemonics"], instruction["alternativeMnemonics"],
    ];
    return values.expand((value) => splitMnemonicValues(value)).where((e) => e.isNotEmpty).toList();
  }

  static dynamic getInstructionAction(Map<String, dynamic> instruction) {
    return firstDefined([
      instruction["Action"], instruction["action"],
      instruction["Actions"], instruction["actions"],
      instruction["InstructionAction"], instruction["instructionAction"],
      instruction["MicroOperations"], instruction["microOperations"],
      instruction["MicroOperation"], instruction["microOperation"],
      instruction["Operation"], instruction["operation"],
    ]);
  }

  static String stripInlineComment(String line) {
    return line.replaceAll(RegExp(r'//.*$'), '').replaceAll(RegExp(r';.*$'), '').trim();
  }

  static String removeLabel(String line) {
    final value = line.trim();
    if (!value.contains(":")) return value;
    final parts = value.split(":");
    return parts.sublist(1).join(":").trim();
  }

  // --- UPDATED PARSER: Extracts Mnemonic and Operands Separately ---
  static List<ParsedLine> parseProgram(String code) {
    final lines = code.split("\n");

    return lines.asMap().entries.map((entry) {
      final index = entry.key;
      final rawLine = entry.value;
      final withoutComment = stripInlineComment(rawLine);
      final instructionText = removeLabel(withoutComment);

      if (instructionText.isEmpty) {
        return ParsedLine(lineNumber: index + 1, rawLine: rawLine, instructionText: "", mnemonic: "", operands: []);
      }

      // Separate the mnemonic from everything following it
      final firstSpace = instructionText.indexOf(RegExp(r'\s+'));
      String mnemonic = "";
      List<String> operands = [];

      if (firstSpace == -1) {
        mnemonic = normalize(instructionText);
      } else {
        mnemonic = normalize(instructionText.substring(0, firstSpace));
        String operandsPart = instructionText.substring(firstSpace).trim();

        if (operandsPart.isNotEmpty) {
          // Split by commas, then clean up spaces/tokens
          operands = operandsPart.split(',').map((op) => op.trim()).where((op) => op.isNotEmpty).toList();
        }
      }

      return ParsedLine(
        lineNumber: index + 1,
        rawLine: rawLine,
        instructionText: instructionText,
        mnemonic: mnemonic,
        operands: operands,
      );
    }).where((line) {
      if (line.instructionText.isEmpty) return false;
      if (line.mnemonic.isEmpty) return false;
      if (line.mnemonic.startsWith(".")) return false;
      return true;
    }).toList();
  }

  static Map<String, dynamic>? findInstructionByMnemonic(String mnemonic, List<dynamic> instructions) {
    for (final instruction in instructions) {
      final inst = instruction as Map<String, dynamic>;
      final mnemonics = getInstructionMnemonicList(inst);
      if (mnemonics.contains(mnemonic)) return inst;
    }
    return null;
  }

  static List<String> getActionSteps(dynamic action) {
    if (isEmptyValue(action)) return [];
    if (action is List) {
      return action.map((step) {
        if (step is String) return step.trim();
        if (step is Map<String, dynamic>) {
          return firstDefined([
            step["Action"], step["action"],
            step["MicroOperation"], step["microOperation"],
            step["Operation"], step["operation"],
            step["Step"], step["step"],
          ])?.toString() ?? "";
        }
        return "";
      }).where((step) => step.isNotEmpty).toList();
    }
    return action.toString().split(RegExp(r'[\n;]+')).map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
  }

  static int getExecuteCyclesFromAction(Map<String, dynamic> instruction) {
    final directExecuteCycles = firstDefined([
      instruction["ExecuteCycles"], instruction["executeCycles"],
      instruction["ExecutionCycles"], instruction["executionCycles"],
    ]);

    if (directExecuteCycles != null) {
      return toNumber(directExecuteCycles, defaultExecuteCycles);
    }

    final action = getInstructionAction(instruction);
    final actionSteps = getActionSteps(action);

    return actionSteps.length > defaultExecuteCycles ? actionSteps.length : defaultExecuteCycles;
  }

  static int getFetchCycles(Map<String, dynamic> architecture, Map<String, dynamic> instruction) {
    return toNumber(
      firstDefined([
        instruction["FetchCycles"], instruction["fetchCycles"],
        architecture["FetchCycles"], architecture["fetchCycles"],
        architecture["CycleConfig"]?["FetchCycles"], architecture["cycleConfig"]?["fetchCycles"],
      ]),
      defaultFetchCycles,
    );
  }

  static int getDecodeCycles(Map<String, dynamic> architecture, Map<String, dynamic> instruction) {
    return toNumber(
      firstDefined([
        instruction["DecodeCycles"], instruction["decodeCycles"],
        architecture["DecodeCycles"], architecture["decodeCycles"],
        architecture["CycleConfig"]?["DecodeCycles"], architecture["cycleConfig"]?["decodeCycles"],
      ]),
      defaultDecodeCycles,
    );
  }

  static Map<String, dynamic> _analyzeOperandAddressing(List<String> operands, Map<String, dynamic> architecture) {
    int penalty = 0;
    List<String> penaltyReasons = [];

    String directSymbol = architecture["DirectSymbol"] ?? architecture["directSymbol"] ?? "@";
    String indirectSymbol = architecture["IndirectSymbol"] ?? architecture["indirectSymbol"] ?? "#";

    for (var op in operands) {
      String upperOp = op.toUpperCase();

      if (upperOp.startsWith(indirectSymbol)) {
        penalty += memoryIndirectPenalty;
        penalty += memoryIndirectPenalty;
        penaltyReasons.add("Indirect Addressing ($indirectSymbol) penalty on '$op' (+$memoryIndirectPenalty cycles)");
      }
      else if (upperOp.startsWith(directSymbol) || (upperOp.startsWith('[') && upperOp.endsWith(']')) || upperOp.startsWith('M[')) {
        penalty += memoryDirectPenalty; // +2 Cycles
        penaltyReasons.add("Direct Addressing ($directSymbol) penalty on '$op' (+$memoryDirectPenalty cycles)");
      }
      else {
        penalty += registerOrImmediatePenalty; // 0 Cycles
      }
    }

    return {
      "penalty": penalty,
      "reasons": penaltyReasons
    };
  }

  static CountCycleResult calculateCountCycle(String code, Map<String, dynamic> selectedArchitecture) {
    final instructions = getArchitectureInstructions(selectedArchitecture);
    final parsedLines = parseProgram(code);

    final invalidInstructions = <String>[];
    for (final line in parsedLines) {
      final instruction = findInstructionByMnemonic(line.mnemonic, instructions);
      if (instruction == null) {
        invalidInstructions.add('Line ${line.lineNumber}: "${line.instructionText}" is not defined in this architecture.');
      }
    }

    if (invalidInstructions.isNotEmpty) {
      throw Exception(invalidInstructions.join("\n"));
    }

    final steps = <CycleStep>[];

    for (final line in parsedLines) {
      final instruction = findInstructionByMnemonic(line.mnemonic, instructions)!;

      final fetchCycles = getFetchCycles(selectedArchitecture, instruction);
      final decodeCycles = getDecodeCycles(selectedArchitecture, instruction);

      final action = getInstructionAction(instruction);
      final actionSteps = getActionSteps(action);
      final baseExecuteCycles = getExecuteCyclesFromAction(instruction);

      final operandAnalysis = _analyzeOperandAddressing(line.operands, selectedArchitecture);
      final int operandPenalty = operandAnalysis["penalty"];
      final List<String> penaltiesText = List<String>.from(operandAnalysis["reasons"]);

      final finalExecuteCycles = baseExecuteCycles + operandPenalty;
      final totalCycles = fetchCycles + decodeCycles + finalExecuteCycles;

      String breakdownExplanation = "Base cycles (Fetch: $fetchCycles, Decode: $decodeCycles, Execute Steps: $baseExecuteCycles).";
      if (penaltiesText.isNotEmpty) {
        breakdownExplanation += " Addressing penalties applied: ${penaltiesText.join(', ')}";
      } else {
        breakdownExplanation += " Operands evaluated as rapid registers/immediates (0 penalty).";
      }

      List<String> modifiedExecutionTimings = [];
      for (int i = 0; i < actionSteps.length; i++) {
        modifiedExecutionTimings.add("T${i + 3}: ${actionSteps[i]}");
      }
      int tTracker = actionSteps.length + 3;
      for (var reason in penaltiesText) {
        modifiedExecutionTimings.add("T$tTracker: Wait state - $reason");
        tTracker++;
      }

      steps.add(
        CycleStep(
          lineNumber: line.lineNumber,
          originalLine: line.rawLine,
          instructionText: line.instructionText,
          mnemonic: line.mnemonic,
          action: action,
          actionSteps: actionSteps,
          fetchCycles: fetchCycles,
          decodeCycles: decodeCycles,
          executeCycles: finalExecuteCycles, // Reflects the update
          totalCycles: totalCycles,
          timing: TimingData(
            fetch: ["T0: AR <- PC", "T1: IR <- M[AR]"],
            decode: ["T2: Decode opcode, mode and address"],
            execute: modifiedExecutionTimings,
          ),
          reason: breakdownExplanation,
        ),
      );
    }

    int fetch = 0;
    int decode = 0;
    int execute = 0;
    int total = 0;

    for (final step in steps) {
      fetch += step.fetchCycles;
      decode += step.decodeCycles;
      execute += step.executeCycles;
      total += step.totalCycles;
    }

    final breakdown = CycleBreakdown(
      fetch: fetch,
      decode: decode,
      execute: execute,
      total: total,
      unknownInstructions: 0,
    );

    return CountCycleResult(
      totalCycles: breakdown.total,
      instructionCount: steps.length,
      mode: "operand-addressing-mode-aware-evaluation",
      breakdown: breakdown,
      steps: steps,
    );
  }

  static Map<String, dynamic> getCycleSummary(String code, Map<String, dynamic> architecture) {
    final result = calculateCountCycle(code, architecture);
    return {
      "totalCycles": result.totalCycles,
      "instructionCount": result.instructionCount,
      "fetchCycles": result.breakdown.fetch,
      "decodeCycles": result.breakdown.decode,
      "executeCycles": result.breakdown.execute,
      "unknownInstructions": result.breakdown.unknownInstructions,
      "mode": result.mode,
    };
  }
}
