class Architecture {
  int? ArchitectureID; // Removed final
  String Name;         // Removed final
  int MemorySize;      // Removed final
  int StackSize;       // Removed final
  int BusSize;         // Removed final
  int NumberOfRegisters;
  int NumberOfInstructions;
  DateTime? CreatedOn;
  DateTime? UpdatedOn;

  Architecture({
    this.ArchitectureID,
    required this.Name,
    required this.MemorySize,
    required this.StackSize,
    required this.BusSize,
    required this.NumberOfRegisters,
    required this.NumberOfInstructions,
    this.CreatedOn,
    this.UpdatedOn,
  });

  factory Architecture.fromJson(Map<String, dynamic> json) {
    return Architecture(
      ArchitectureID: json['ArchitectureID'],
      Name: json['Name'] ?? '',
      MemorySize: json['MemorySize'] ?? 0,
      StackSize: json['StackSize'] ?? 0,
      BusSize: json['BusSize'] ?? 0,
      NumberOfRegisters: json['NumberOfRegisters'] ?? 0,
      NumberOfInstructions: json['NumberOfInstructions'] ?? 0,
      // Safe parsing for dates
      CreatedOn: json['CreatedOn'] != null ? DateTime.parse(json['CreatedOn']) : null,
      UpdatedOn: json['UpdatedOn'] != null ? DateTime.parse(json['UpdatedOn']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'ArchitectureID': ArchitectureID,
      'Name': Name,
      'MemorySize': MemorySize,
      'StackSize': StackSize,
      'BusSize': BusSize,
      'NumberOfRegisters': NumberOfRegisters,
      'NumberOfInstructions': NumberOfInstructions,
      // Only include dates if they exist
      'CreatedOn': CreatedOn?.toIso8601String(),
      'UpdatedOn': UpdatedOn?.toIso8601String(),
    };
  }
}