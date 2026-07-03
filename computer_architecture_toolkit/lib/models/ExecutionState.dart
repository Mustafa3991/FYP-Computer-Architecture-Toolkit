class ExecutionState {
  final int StateID;
  final int ArchitectureID;
  final int InstructionID;
  final String RegisterSnapshot;
  final String StackSnapshot;
  final String MemorySnapshot;
  final String FlagRegisterSnapshot;
  final String InstructionSnapshot;
  final int StepNumber;

  ExecutionState({
    required this.StateID,
    required this.ArchitectureID,
    required this.InstructionID,
    required this.RegisterSnapshot,
    required this.StackSnapshot,
    required this.MemorySnapshot,
    required this.FlagRegisterSnapshot,
    required this.InstructionSnapshot,
    required this.StepNumber,
  });

  factory ExecutionState.fromJson(Map<String, dynamic> json) {
    return ExecutionState(
      StateID: json['StateID'],
      ArchitectureID: json['ArchitectureID'],
      InstructionID: json['InstructionID'],
      RegisterSnapshot: json['RegisterSnapshot'],
      StackSnapshot: json['StackSnapshot'],
      MemorySnapshot: json['MemorySnapshot'],
      FlagRegisterSnapshot: json['FlagRegisterSnapshot'],
      InstructionSnapshot: json['InstructionSnapshot'],
      StepNumber: json['StepNumber'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'StateID': StateID,
      'ArchitectureID': ArchitectureID,
      'InstructionID': InstructionID,
      'RegisterSnapshot': RegisterSnapshot,
      'StackSnapshot': StackSnapshot,
      'MemorySnapshot': MemorySnapshot,
      'FlagRegisterSnapshot': FlagRegisterSnapshot,
      'InstructionSnapshot': InstructionSnapshot,
      'StepNumber': StepNumber,
    };
  }
}