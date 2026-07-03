class AddressingModes {
  int AddressingModeID;        // Removed final
  int ArchitectureID;          // Removed final
  String AddressingModeName;   // Removed final
  String AddressingModeCode;   // Removed final
  String AddressingModeSymbol; // Removed final
  DateTime? CreatedOn;
  DateTime? UpdatedOn;

  AddressingModes({
    this.AddressingModeID = 0,
    this.ArchitectureID = 0,
    required this.AddressingModeName,
    required this.AddressingModeCode,
    required this.AddressingModeSymbol,
    this.CreatedOn,
    this.UpdatedOn,
  });

  factory AddressingModes.fromJson(Map<String, dynamic> json) {
    return AddressingModes(
      AddressingModeID: json['AddressingModeID'] ?? 0,
      ArchitectureID: json['ArchitectureID'] ?? 0,
      AddressingModeName: json['AddressingModeName'] ?? "",
      AddressingModeCode: json['AddressingModeCode'] ?? "",
      AddressingModeSymbol: json['AddressingModeSymbol'] ?? "",
      // Added safety check for date parsing
      CreatedOn: json['CreatedOn'] != null ? DateTime.parse(json['CreatedOn']) : null,
      UpdatedOn: json['UpdatedOn'] != null ? DateTime.parse(json['UpdatedOn']) : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'AddressingModeID': AddressingModeID,
      'ArchitectureID': ArchitectureID,
      'AddressingModeName': AddressingModeName,
      'AddressingModeCode': AddressingModeCode,
      'AddressingModeSymbol': AddressingModeSymbol,
      'CreatedOn': CreatedOn?.toIso8601String(),
      'UpdatedOn': UpdatedOn?.toIso8601String(),
    };
  }
}