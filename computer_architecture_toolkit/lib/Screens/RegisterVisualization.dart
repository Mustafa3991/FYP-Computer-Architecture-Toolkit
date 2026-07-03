import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../Services/ApiService.dart';
import '../Shared/Constants.dart';
import '../Shared/Styles.dart';
import '../models/Register.dart';

class registerVisualizationScreen extends StatefulWidget {
  final int selectedArchId;
  final dynamic simulationResult;

  const registerVisualizationScreen({
    super.key,
    required this.selectedArchId,
    required this.simulationResult
  });

  @override
  State<registerVisualizationScreen> createState() => _registerVisualizationScreenState();
}

class _registerVisualizationScreenState extends State<registerVisualizationScreen> {
  late Constants consts;

  // Update this with your actual server IP/URL
  final ApiService apiService = ApiService();

  final TextEditingController AssemblyCodeController = TextEditingController();

  // Dynamic holders
  List<String> gpRegisterNames = [];
  final List<String> flagRegisterNames = ['Carry', 'Overflow', 'Sign', 'Zero'];

  List<TextEditingController> gpControllers = [];
  List<TextEditingController> flagControllers = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchMetadataAndPopulate();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    consts = Constants(context);
  }

  Future<void> _fetchMetadataAndPopulate() async {
    // Case A: Preview Mode (id is 0)
    if (widget.selectedArchId == 0) {
      gpRegisterNames = ['R1', 'R2', 'R3', 'R4', 'PC', 'SP', 'IR'];
    }
    // Case B: Valid Architecture (id > 0)
    else {
      try {
        List<Register> registersFromApi = await apiService.getRegisters(widget.selectedArchId);
        // This is the dynamic part!
        gpRegisterNames = registersFromApi.map((r) => r.Name).toList();
      } catch (e) {
        print("API Error: $e");
        gpRegisterNames = ['Error', 'Loading', 'Failed']; // Visual cue for error
      }
    }

    // After getting names (either mock or real), build the controllers
    setState(() {
      _parseSimulationData();
      isLoading = false;
    });
  }

  void _parseSimulationData() {
    List<int> regsValues = [];
    List<bool> flagValues = [];

    // Only attempt to wrap the result if it actually exists
    if (widget.simulationResult != null) {
      ExecutionResponse result = ExecutionResponse(
          success: true,
          data: widget.simulationResult as Map<String, dynamic>
      );
      regsValues = result.registers;
      flagValues = result.flags;
    }

    // If result was null, regsValues is empty, so 'val' will default to "0"
    gpControllers = List.generate(gpRegisterNames.length, (i) {
      String val = i < regsValues.length ? regsValues[i].toString() : "0";
      return TextEditingController(text: val);
    });

    flagControllers = List.generate(flagRegisterNames.length, (i) {
      String val = i < flagValues.length ? (flagValues[i] ? "1" : "0") : "0";
      return TextEditingController(text: val);
    });
  }

  @override
  void dispose() {
    for (var c in gpControllers) c.dispose();
    for (var c in flagControllers) c.dispose();
    AssemblyCodeController.dispose();
    super.dispose();
  }

  // --- HELPER UI METHODS (Internal to the State class) ---
  Widget _getGpRegisters(int index) {
    return Row(
      children: List.generate(4, (i) {
        int actualIndex = index + i;
        if (actualIndex >= gpRegisterNames.length) return Expanded(child: Container());

        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4.0),
            child: Column(
              children: [
                Text(gpRegisterNames[actualIndex],
                    style: const TextStyle(fontWeight: FontWeight.w500, color: Color(0xFF1E3A8A))),
                const SizedBox(height: 8),
                _buildRegisterField(gpControllers[actualIndex]),
              ],
            ),
          ),
        );
      }),
    );
  }

  Widget _getflagRegisters(int index) {
    return Row(
      children: List.generate(4, (i) {
        int actualIndex = index + i;
        if (actualIndex >= flagRegisterNames.length) return Expanded(child: Container());

        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4.0),
            child: Column(
              children: [
                Text(flagRegisterNames[actualIndex],
                    style: const TextStyle(fontWeight: FontWeight.w500, color: Color(0xFF1E3A8A))),
                const SizedBox(height: 8),
                _buildRegisterField(flagControllers[actualIndex]),
              ],
            ),
          ),
        );
      }),
    );
  }

  Widget _buildRegisterField(TextEditingController controller) {
    return TextFormField(
      controller: controller,
      readOnly: true,
      textAlign: TextAlign.center,
      decoration: appTextFieldDecoration(hint: '').copyWith(
        filled: true,
        fillColor: const Color(0xFFF8FAFC),
        contentPadding: const EdgeInsets.symmetric(vertical: 10),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(70),
        child: appHeader(onBack: () => Navigator.pop(context)),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 25),
            const Text('Register Visualization',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 28, color: Color(0xFF1E3A8A))),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Card(
                color: Colors.white,
                elevation: 5,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Register Display',
                          style: TextStyle(fontSize: 18, color: Color(0xFF1E3A8A))),
                      const SizedBox(height: 12),
                      Card(
                        elevation: 3,
                        color: const Color(0xFFEFF6FF),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: [
                              for (int i = 0; i < gpRegisterNames.length; i += 4) ...[
                                _getGpRegisters(i),
                                if (i + 4 < gpRegisterNames.length) const SizedBox(height: 12),
                              ]
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      const Text('Flag Registers Display',
                          style: TextStyle(fontSize: 18, color: Color(0xFF1E3A8A))),
                      const SizedBox(height: 12),
                      Card(
                        elevation: 3,
                        color: const Color(0xFFEFF6FF),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            children: [
                              for (int i = 0; i < flagRegisterNames.length; i += 4) ...[
                                _getflagRegisters(i),
                                if (i + 4 < flagRegisterNames.length) const SizedBox(height: 12),
                              ]
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      const Text('Output',
                          style: TextStyle(fontSize: 18, color: Color(0xFF1E3A8A))),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: AssemblyCodeController,
                        readOnly: true,
                        minLines: 2,
                        maxLines: 2,
                        decoration: appTextFieldDecoration(hint: 'No output to display').copyWith(
                          filled: true,
                          fillColor: const Color(0xFFF8FAFC),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: appBottomNavBar(context: context, activeScreen: "register-viz"),
    );
  }
}