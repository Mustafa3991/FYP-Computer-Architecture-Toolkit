import 'AddressingModes.dart';
import 'Architecture.dart';
import 'Instruction.dart';
import 'Register.dart';

class ArchitectureDetailsDTO {
  final Architecture architecture;
  final List<Register> registers;
  List<Instruction> instructions = [];
  final List<AddressingModes> addressingModes;

  ArchitectureDetailsDTO({
    required this.architecture,
    required this.registers,
    required this.instructions,
    required this.addressingModes,
  });

  // --- ADD THIS METHOD ---
  Map<String, dynamic> toJson() {
    return {
      'architecture': architecture.toJson(),
      'registers': registers.map((e) => e.toJson()).toList(),
      'instructions': instructions.map((e) => e.toJson()).toList(),
      'addressingModes': addressingModes.map((e) => e.toJson()).toList(),
    };
  }

  factory ArchitectureDetailsDTO.fromJson(Map<String, dynamic> json) {
    return ArchitectureDetailsDTO(
      architecture: Architecture.fromJson(
          (json['Architecture'] ?? json['architecture']) as Map<String, dynamic>
      ),

      // Change these lines to explicitly map the lists:
      registers: (json['Registers'] as List<dynamic>?)
          ?.map((e) => Register.fromJson(e as Map<String, dynamic>))
          .toList() ?? [],

      instructions: (json['Instructions'] as List<dynamic>?)
          ?.map((e) => Instruction.fromJson(e as Map<String, dynamic>))
          .toList() ?? [],

      addressingModes: (json['AddressingModes'] as List<dynamic>?)
          ?.map((e) => AddressingModes.fromJson(e as Map<String, dynamic>))
          .toList() ?? [],
    );
  }
}