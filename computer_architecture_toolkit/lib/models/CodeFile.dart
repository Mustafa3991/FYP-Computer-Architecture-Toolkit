class CodeFile {
  final int FileID;
  final String FileName;
  final int ArchitectureID;
  final DateTime SavedOn;
  final String Code;

  CodeFile({
    required this.FileID,
    required this.FileName,
    required this.ArchitectureID,
    required this.SavedOn,
    required this.Code,
  });

  factory CodeFile.fromJson(Map<String, dynamic> json) {
    return CodeFile(
      FileID: json['FileID'],
      FileName: json['FileName'],
      ArchitectureID: json['ArchitectureID'],
      SavedOn: DateTime.parse(json['SavedOn']),
      Code: json['Code'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'FileID': FileID,
      'FileName': FileName,
      'ArchitectureID': ArchitectureID,
      'SavedOn': SavedOn.toIso8601String(),
      'Code': Code,
    };
  }
}