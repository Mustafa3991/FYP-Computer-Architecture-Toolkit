import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/Architecture.dart';
import '../models/Register.dart';
import '../models/Instruction.dart';
import '../models/ArchitectureDetailsDTO.dart';
import '../models/AddressingModes.dart';

class ApiService {
  static const String _defaultBaseUrl = "http://192.168.1.10:8090";
  // 192.168.100.229
  // 10.130.71.44
  // 192.168.29.242
  // 192.168.1.10
  final String baseUrl;

  // 2. Update the constructor to use the static value as a default
  ApiService({String? baseUrl}) : baseUrl = baseUrl ?? _defaultBaseUrl;

  //--------------------------------- Architectures ---------------------------------

  Future<List<Architecture>> getAllArchitectures() async {
    final res = await http.get(Uri.parse('$baseUrl/api/architecture/all'));
    if (res.statusCode == 200) {
      final List list = jsonDecode(res.body);
      return list.map((e) => Architecture.fromJson(e)).toList();
    } else {
      throw Exception('Failed to fetch architectures');
    }
  }

  Future<Architecture?> getArchitectureById(int id) async {
    final res = await http.get(Uri.parse('$baseUrl/api/architecture/$id'));
    if (res.statusCode == 200) {
      return Architecture.fromJson(jsonDecode(res.body));
    }
    return null;
  }


  Future<ArchitectureDetailsDTO?> getArchitectureDetails(int id) async {
    try {
      final url = '$baseUrl/api/architecture/$id/details';
      print("DEBUG: Calling URL: $url");

      final res = await http.get(Uri.parse(url));

      if (res.statusCode == 200) {
        final jsonData = jsonDecode(res.body);
        // This is usually where the crash happens:
        return ArchitectureDetailsDTO.fromJson(jsonData);
      } else {
        print("DEBUG: Server returned status ${res.statusCode}");
        return null;
      }
    } catch (e, stack) {
      print("DEBUG: The exact parsing error is: $e");
      print("DEBUG: Stacktrace: $stack");
      return null;
    }
  }

  //--------------------------------- Registers ---------------------------------

  Future<bool> addRegister(int archId, Register register) async {
    final res = await http.post(
      Uri.parse('$baseUrl/api/architecture/$archId/register/add'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(register.toJson()),
    );
    return res.statusCode == 200;
  }

  Future<List<Register>> getRegisters(int archId) async {
    final res = await http.get(Uri.parse('$baseUrl/api/architecture/$archId/register/all'));
    if (res.statusCode == 200) {
      final List list = jsonDecode(res.body);
      return list.map((e) => Register.fromJson(e)).toList();
    }
    return [];
  }

  //--------------------------------- Instructions ---------------------------------

  Future<bool> addInstruction(int archId, Instruction instruction) async {
    final res = await http.post(
      Uri.parse('$baseUrl/api/architecture/$archId/instruction/add'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(instruction.toJson()),
    );
    return res.statusCode == 200;
  }

  Future<List<Instruction>> getInstructions(int archId) async {
    final res = await http.get(Uri.parse('$baseUrl/api/architecture/$archId/instruction/all'));
    if (res.statusCode == 200) {
      final List list = jsonDecode(res.body);
      return list.map((e) => Instruction.fromJson(e)).toList();
    }
    return [];
  }

  //--------------------------------- Addressing Modes ---------------------------------

  Future<bool> addAddressingMode(int archId, AddressingModes mode) async {
    final res = await http.post(
      Uri.parse('$baseUrl/api/architecture/$archId/addressingmode/add'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(mode.toJson()),
    );
    return res.statusCode == 200;
  }

  Future<List<AddressingModes>> getAddressingModes(int archId) async {
    final res = await http.get(Uri.parse('$baseUrl/api/architecture/$archId/addressingmode/all'));
    if (res.statusCode == 200) {
      final List list = jsonDecode(res.body);
      return list.map((e) => AddressingModes.fromJson(e)).toList();
    }
    return [];
  }

  //--------------------------------- Bulk Save ---------------------------------

  Future<bool> saveFullArchitecture(ArchitectureDetailsDTO details) async {
    try {
      final res = await http.post(
        Uri.parse('$baseUrl/api/architecture/create-full'), // Verify this endpoint with your backend
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(details.toJson()),
      );

      if (res.statusCode == 200 || res.statusCode == 201) {
        return true;
      } else {
        print("Server Error: ${res.body}");
        return false;
      }
    } catch (e) {
      print("Connection Error: $e");
      return false;
    }
  }

  //--------------------------------- Full Update ---------------------------------

  Future<bool> updateFullArchitecture(int id, ArchitectureDetailsDTO details) async {
    try {
      final url = '$baseUrl/api/architecture/update-full/$id';
      print("DEBUG: Updating Architecture at: $url");

      final res = await http.put( // Use PUT for updates
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(details.toJson()),
      );

      if (res.statusCode == 200) {
        return true;
      } else {
        print("Update Server Error: ${res.body}");
        return false;
      }
    } catch (e) {
      print("Update Connection Error: $e");
      return false;
    }
  }

  //-----------------------------------Execution Code--------------------------------------------
  Future<ExecutionResponse> executeAssembly({required int archId, required String code}) async {
    try {
      // 1. Split the single string into a List<string> for C# [FromBody] List<string>
      List<String> codeLines = code.split('\n').where((line) => line.trim().isNotEmpty).toList();

      final url = '$baseUrl/api/execution/execute/$archId';

      final res = await http.post(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(codeLines), // Sending the List<string> directly
      );

      final jsonData = jsonDecode(res.body);

      if (res.statusCode == 200) {
        // jsonData is the 'executionResult' object from C#
        return ExecutionResponse(
          success: true,
          data: jsonData,
        );
      } else {
        // C# returns executionResult.Errors in a BadRequest
        // We'll join them into a single string for your Error Display box
        String errorMsg = "Execution Error";
        if (jsonData is List) {
          errorMsg = jsonData.join("\n");
        } else if (jsonData is Map && jsonData.containsKey('Errors')) {
          errorMsg = (jsonData['Errors'] as List).join("\n");
        }

        return ExecutionResponse(
          success: false,
          errorMessage: errorMsg,
        );
      }
    } catch (e) {
      return ExecutionResponse(
        success: false,
        errorMessage: "Connection Error: $e",
      );
    }
  }


  // ----------------------------------------------Code Files---------------------------------------------
  Future<List<Map<String, dynamic>>> getCodeFiles(int architectureId) async {
    try {
      final response = await http.get(
          Uri.parse('$baseUrl/api/architecture/$architectureId/codefile/all')
      );
      if (response.statusCode == 200) {
        return List<Map<String, dynamic>>.from(jsonDecode(response.body));
      }
    } catch (e) {
      print("Fetch Files Error: $e");
    }
    return [];
  }

  // Save a new code file
  Future<bool> saveCodeFile(int architectureId, String fileName, String code) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/architecture/$architectureId/codefile/add'),
        headers: {'Content-Type': 'application/json'},
        // ONLY send the fields your SQL query actually uses
        body: jsonEncode({
          'FileName': fileName,
          'ArchitectureID': architectureId,
          'Code': code,
        }),
      );

      if (response.statusCode != 200) {
        print("Backend Error Body: ${response.body}"); // THIS will tell you exactly why
      }

      return response.statusCode == 200;
    } catch (e) {
      print("Save Error: $e");
      return false;
    }
  }

  // Get full details of one file (to get the Code string)
  Future<Map<String, dynamic>?> getCodeFileById(int fileId) async {
    try {
      final response = await http.get(
          Uri.parse('$baseUrl/api/architecture/codefile/$fileId')
      );
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      }
    } catch (e) {
      print("Get File Error: $e");
    }
    return null;
  }

  // Helper for headers
  static Map<String, String> get _headers => {
    "Content-Type": "application/json",
    "Accept": "application/json",
  };

  // ================= SAFE JSON PARSE =================
  // Mimics your safeJsonParse to catch HTML error pages gracefully
   dynamic _safeJsonParse(http.Response response) {
    try {
      if (response.body.isEmpty) return null;
      return jsonDecode(response.body);
    } catch (e) {
      print("API returned non-JSON response: ${response.body}");
      throw Exception(
          "API returned HTML instead of JSON. Please check API URL, IIS publish, or backend route.");
    }
  }

  // ================= AUTH & USER MANAGEMENT =================

  Future<dynamic> loginUser(String email, String password) async {
    final response = await http.post(
      // ADDED: /api/architecture/ before the route name
      Uri.parse("$baseUrl/api/architecture/login"),
      headers: _headers,
      body: jsonEncode({"Email": email, "Password": password}),
    );
    return _safeJsonParse(response);
  }

  Future<dynamic> registerUser(String email, String password) async {
    final response = await http.post(
      Uri.parse("$baseUrl/api/architecture/register"),
      headers: _headers,
      body: jsonEncode({"Email": email, "Password": password}),
    );
    return _safeJsonParse(response);
  }

  Future<List<dynamic>> getAllUsers() async {
    final response = await http.get(
        Uri.parse("$baseUrl/api/architecture/users"),
        headers: _headers
    );
    final data = _safeJsonParse(response);
    if (response.statusCode != 200) throw Exception("Failed to fetch users");
    return data is List ? data : [];
  }

  Future<dynamic> forgotPassword(String email, String newPassword) async {
    final response = await http.put(
      Uri.parse("$baseUrl/api/architecture/forgot-password"),
      headers: _headers,
      body: jsonEncode({
        "Email": email,
        "Password": newPassword
      }),
    );
    return _safeJsonParse(response);
  }

  Future<dynamic> makeAdmin(int userId) async {
    final response = await http.put(
        Uri.parse("$baseUrl/api/architecture/make-admin/$userId"),
        headers: _headers
    );
    return _safeJsonParse(response);
  }

  Future<dynamic> makeUser(int userId) async {
    final response = await http.put(
        Uri.parse("$baseUrl/api/architecture/make-user/$userId"),
        headers: _headers
    );
    return _safeJsonParse(response);
  }

  Future<dynamic> deleteUser(int userId) async {
    final response = await http.delete(
        Uri.parse("$baseUrl/api/architecture/delete-user/$userId"),
        headers: _headers
    );
    return _safeJsonParse(response);
  }

  Future<bool> deleteArchitecture(int architectureId) async {
    final url = Uri.parse('$baseUrl/api/architecture/$architectureId/delete');

    try {
      final response = await http.delete(
        url,
        headers: {
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        print("DEBUG: Successfully deleted architecture ID: $architectureId");
        return true;
      } else {
        print("DEBUG: Failed to delete architecture. Status code: ${response.statusCode}");
        return false;
      }
    } catch (e) {
      print("Error calling delete architecture API: $e");
      return false;
    }
  }

  // --------------------------------- User Favorites ---------------------------------

  /// Fetches the plain list of Architecture IDs that the current user has favorited
  Future<List<int>> getUserFavoriteIds(int userId) async {
    final url = Uri.parse('$baseUrl/api/architecture/user/$userId/favorites');

    try {
      final response = await http.get(
        url,
        headers: _headers, // Uses your existing _headers map
      );

      if (response.statusCode == 200) {
        // Safely decode the plain JSON integer array coming from your C# endpoint
        List<dynamic> data = jsonDecode(response.body);
        return data.cast<int>();
      } else {
        print("DEBUG: Failed to fetch favorite IDs. Status: ${response.statusCode}");
        return [];
      }
    } catch (e) {
      print("Error getting favorite IDs: $e");
      return [];
    }
  }

  /// Toggles the favorite status of a specific architecture for a specific user
  Future<bool> toggleFavorite({required int userId, required int architectureId, required bool isFavourite}) async {
    final url = Uri.parse('$baseUrl/api/architecture/toggle-favorite');

    try {
      final response = await http.put(
        url,
        headers: _headers,
        body: jsonEncode({
          'UserId': userId,
          'ArchitectureId': architectureId,
          'IsFavourite': isFavourite,
        }),
      );

      if (response.statusCode == 200) {
        print("DEBUG: Successfully toggled favorite status to $isFavourite for Arch ID: $architectureId");
        return true;
      } else {
        print("DEBUG: Failed to toggle favorite. Status: ${response.statusCode} - ${response.body}");
        return false;
      }
    } catch (e) {
      print("Error calling toggle favorite API: $e");
      return false;
    }
  }
}






// Simple Helper Class for the response
class ExecutionResponse {
  final bool success;
  final Map<String, dynamic>? data; // This holds Registers, MemorySummary, etc.
  final String? errorMessage;

  ExecutionResponse({required this.success, this.data, this.errorMessage});

  // Helper getters to make accessing the C# data easier
  List<int> get registers => List<int>.from(data?['Registers'] ?? []);
  Map<String, int> get memorySummary => Map<String, int>.from(data?['MemorySummary'] ?? {});
  Map<String, int> get stackSummary => Map<String, int>.from(data?['StackSummary'] ?? {});
  List<bool> get flags => List<bool>.from(data?['Flags'] ?? []);

  // Update this getter in your ExecutionResponse class
  // In ExecutionResponse class
  int get stackPointer {
    // Check the exact C# property name first
    if (data != null && data!.containsKey('StackPointer')) {
      return data!['StackPointer'] as int;
    }
    // Fallback for lowercase
    if (data != null && data!.containsKey('stackPointer')) {
      return data!['stackPointer'] as int;
    }
    return 0; // Default if not found
  }

  // --- ADD THIS GETTER ---
  List<InstructionMapping> get instructionDetails {
    var list = data?['InstructionDetails'] as List? ?? [];
    return list.map((item) => InstructionMapping.fromJson(item)).toList();
  }
}

class InstructionMapping {
  final int lineNumber;
  final String assemblyCode;
  final String binaryFormat;

  InstructionMapping({
    required this.lineNumber,
    required this.assemblyCode,
    required this.binaryFormat,
  });

  factory InstructionMapping.fromJson(Map<String, dynamic> json) {
    return InstructionMapping(
      // Changed to match your Postman keys: 'LineNumber', 'AssemblyCode', 'BinaryFormat'
      lineNumber: json['LineNumber'] ?? 0,
      assemblyCode: json['AssemblyCode'] ?? '',
      binaryFormat: json['BinaryFormat'] ?? '',
    );
  }
}