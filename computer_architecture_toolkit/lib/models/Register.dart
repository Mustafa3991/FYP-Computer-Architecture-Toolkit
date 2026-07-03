class Register {
  int RegisterID;
  String Name;
  int ArchitectureID;
  int RegisterSize;
  String? Action;
  bool FlagStatus;    // NEW
  String? RegisterCode; // NEW

  Register({
    this.RegisterID = 0,
    required this.Name,
    this.ArchitectureID = 0,
    required this.RegisterSize,
    this.Action,
    this.FlagStatus = false, // Default to General Purpose
    this.RegisterCode,
  });

  factory Register.fromJson(Map<String, dynamic> json) {
    return Register(
      RegisterID: json['RegisterID'] ?? 0,
      Name: json['Name'] ?? '',
      ArchitectureID: json['ArchitectureID'] ?? 0,
      RegisterSize: json['RegisterSize'] ?? 0,
      Action: json['Action'],
      // Map the new fields from JSON
      FlagStatus: json['FlagStatus'] ?? false,
      RegisterCode: json['RegisterCode'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'RegisterID': RegisterID,
      'Name': Name,
      'ArchitectureID': ArchitectureID,
      'RegisterSize': RegisterSize,
      'Action': Action,
      // Include new fields in the outgoing JSON
      'FlagStatus': FlagStatus,
      'RegisterCode': RegisterCode,
    };
  }
}