class Instruction {
  int InstructionID;
  int ArchitectureID;
  String Mnemonics;
  String Opcode;
  int NumberOfOperands;
  int DestinationOperand;
  String Action;
  int ClockCycles;
  String? InterruptSymbol;
  String InputRegister;
  String OutputRegister;

  // New Operand Type Attributes
  String? Operand1;
  String? Operand2;
  String? Operand3;

  Instruction({
    this.InstructionID = 0,
    this.ArchitectureID = 0,
    required this.Mnemonics,
    required this.Opcode,
    required this.NumberOfOperands,
    this.DestinationOperand = 0,
    required this.Action,
    this.ClockCycles = 0,
    this.InterruptSymbol,
    this.InputRegister = "",
    this.OutputRegister = "",
    this.Operand1,
    this.Operand2,
    this.Operand3,
  });

  factory Instruction.fromJson(Map<String, dynamic> json) {
    return Instruction(
      InstructionID: json['InstructionID'] ?? 0,
      ArchitectureID: json['ArchitectureID'] ?? 0,
      Mnemonics: json['Mnemonics'] ?? "",
      Opcode: json['Opcode'] ?? "",
      NumberOfOperands: json['NumberOfOperands'] ?? 0,
      DestinationOperand: json['DestinationOperand'] ?? 0,
      Action: json['Action'] ?? "",
      ClockCycles: json['ClockCycles'] ?? 0,
      InterruptSymbol: json['InterruptSymbol'],
      InputRegister: json['InputRegister'] ?? "",
      OutputRegister: json['OutputRegister'] ?? "",
      // Map the new fields from JSON
      Operand1: json['Operand1'],
      Operand2: json['Operand2'],
      Operand3: json['Operand3'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'InstructionID': InstructionID,
      'ArchitectureID': ArchitectureID,
      'Mnemonics': Mnemonics,
      'Opcode': Opcode,
      'NumberOfOperands': NumberOfOperands,
      'DestinationOperand': DestinationOperand,
      'Action': Action,
      'ClockCycles': ClockCycles,
      'InterruptSymbol': InterruptSymbol,
      'InputRegister': InputRegister,
      'OutputRegister': OutputRegister,
      // Include the new fields in the request to the API
      'Operand1': Operand1,
      'Operand2': Operand2,
      'Operand3': Operand3,
    };
  }
}