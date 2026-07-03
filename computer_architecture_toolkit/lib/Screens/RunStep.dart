import 'package:computer_architecture_toolkit/Shared/Styles.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../Services/ApiService.dart';
import '../Shared/Constants.dart';
import '../models/Register.dart';

class runStepScreen extends StatefulWidget {
  final int selectedArchId;
  final int selectedIndex;
  final String initialCode; // ADD THIS

  const runStepScreen({
    super.key,
    required this.selectedArchId,
    required this.selectedIndex,
    required this.initialCode, // ADD THIS
  });

  @override
  State<runStepScreen> createState() => _runStepScreenState();
}

class _runStepScreenState extends State<runStepScreen> {
  late Constants consts = Constants(context);
  // ADD THIS: You need an instance of your ApiService
  final ApiService _apiService = ApiService();
  bool isLoading = false;
  bool isSteppingBack = false;
  // Keep track of which line we are on
  int currentStepLine = 1;
  bool isStepping = false;
  bool isRunning = false; // For the "Run" action if it exists on this screen


  // Dynamic lists for the UI
  List<String> gpRegisterNames = [];
  List<TextEditingController> gpControllers = [];

  // Use your specific order for flags
  final List<String> flagRegisterNames = ['Carry', 'Overflow', 'Sign', 'Zero'];
  List<TextEditingController> flagControllers = [];

  final TextEditingController assemblyCodeController = TextEditingController();
  final TextEditingController errorDisplayController = TextEditingController();
  final TextEditingController outputDisplayController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Set the text from the previous screen
    assemblyCodeController.text = widget.initialCode;

    flagControllers = List.generate(4, (_) => TextEditingController(text: "0"));
    _fetchMetadataAndPopulate();
  }

  TextSpan _buildHighlightedText(String code, int highlightLine) {
    // If the code is empty, show a placeholder hint
    if (code.trim().isEmpty) {
      return const TextSpan(
        text: "No code provided...",
        style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic),
      );
    }

    List<String> lines = code.split('\n');
    List<TextSpan> spans = [];

    for (int i = 0; i < lines.length; i++) {
      // CurrentStepLine starts at 1, loop starts at 0. Matches perfectly.
      bool isCurrentLine = (i + 1 == highlightLine);

      spans.add(
        TextSpan(
          text: lines[i] + (i == lines.length - 1 ? "" : "\n"),
          style: TextStyle(
            color: Colors.black,
            // Use a slightly stronger opacity for better visibility on white backgrounds
            backgroundColor: isCurrentLine
                ? Colors.yellow.withOpacity(0.4)
                : Colors.transparent,
            fontFamily: 'Courier',
            fontSize: 16,
            height: 1.4, // Slightly increased line height for readability
          ),
        ),
      );
    }

    return TextSpan(children: spans);
  }

  // Same logic as before: Fetch names and build the grid
  Future<void> _fetchMetadataAndPopulate() async {
    setState(() => isLoading = true);

    try {
      if (widget.selectedArchId == 0) {
        gpRegisterNames = ['R1', 'R2', 'R3', 'R4', 'PC', 'SP', 'IR'];
      } else {
        List<Register> registersFromApi = await _apiService.getRegisters(widget.selectedArchId);
        gpRegisterNames = registersFromApi.map((r) => r.Name).toList();
      }

      // CRITICAL: Initialize controllers immediately after getting names
      gpControllers = List.generate(
          gpRegisterNames.length,
              (_) => TextEditingController(text: "0")
      );

      setState(() {
        isLoading = false;
      });
    } catch (e) {
      print("Error: $e");
      setState(() => isLoading = false);
    }
  }

  Future<void> handleForward() async {
    // Use a single variable for the "busy" state to keep it simple
    if (isLoading) return;

    // 1. Clean the code
    List<String> allLines = assemblyCodeController.text
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();

    // 2. Check bounds
    if (currentStepLine > allLines.length) {
      setState(() {
        errorDisplayController.text = "End of program reached.";
      });
      return;
    }

    // START LOADING: Set both variables or just use isLoading
    setState(() {
      isLoading = true;
      isStepping = true;
      errorDisplayController.clear();
    });

    try {
      String codeToRun = allLines.take(currentStepLine).join('\n');

      final response = await _apiService.executeAssembly(
          archId: widget.selectedArchId,
          code: codeToRun
      );

      if (response.success) {
        setState(() {
          _parseSimulationData(responseData: response.data);
          currentStepLine++;
        });
      } else {
        setState(() => errorDisplayController.text = response.errorMessage ?? "Error");
      }
    } catch (e) {
      setState(() => errorDisplayController.text = "Error: $e");
    } finally {
      // STOP LOADING: Reset everything in the finally block
      if (mounted) {
        setState(() {
          isLoading = false;
          isStepping = false;
        });
      }
    }
  }

  Future<void> handleBackward() async {
    if (isLoading || isSteppingBack || currentStepLine <= 1) return;

    // 1. Clean the code
    List<String> allLines = assemblyCodeController.text
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();

    setState(() {
      isSteppingBack = true; // Use the specific back loader
      errorDisplayController.clear();
    });

    try {
      int previousStepCount = currentStepLine - 2;

      if (previousStepCount <= 0) {
        setState(() {
          _parseSimulationData();
          currentStepLine = 1;
        });
      } else {
        String codeToRun = allLines.take(previousStepCount).join('\n');
        final response = await _apiService.executeAssembly(
            archId: widget.selectedArchId,
            code: codeToRun
        );

        if (response.success) {
          setState(() {
            _parseSimulationData(responseData: response.data);
            currentStepLine--;
          });
        } else {
          setState(() => errorDisplayController.text = response.errorMessage ?? "Error");
        }
      }
    } catch (e) {
      setState(() => errorDisplayController.text = "Error: $e");
    } finally {
      if (mounted) {
        setState(() => isSteppingBack = false); // Stop specific back loader
      }
    }
  }


  Future<void> handleRun() async {
    if (isLoading) return;

    setState(() {
      isLoading = true;
      isRunning = true;
      errorDisplayController.clear();
    });

    try {
      final response = await _apiService.executeAssembly(
          archId: widget.selectedArchId,
          code: assemblyCodeController.text
      );

      if (response.success) {
        setState(() {
          _parseSimulationData(responseData: response.data);

          List<String> lines = assemblyCodeController.text
              .split('\n')
              .where((l) => l.trim().isNotEmpty)
              .toList();
          currentStepLine = lines.length + 1;
        });
      } else {
        // Wrap in setState so the error actually shows up
        setState(() {
          errorDisplayController.text = response.errorMessage ?? "Execution Failed";
        });
      }
    } catch (e) {
      setState(() {
        errorDisplayController.text = "Error: $e";
      });
    } finally {
      // CRITICAL: Reset BOTH variables to unlock the UI and stop the spinner
      if (mounted) {
        setState(() {
          isLoading = false;
          isRunning = false;
        });
      }
    }
  }
  // ADD THIS METHOD TO FIX THE ERROR
  void _parseSimulationData({Map<String, dynamic>? responseData}) {
    if (responseData != null) {
      // Wrap the Map in your ExecutionResponse class to use its getters
      final wrapper = ExecutionResponse(success: true, data: responseData);

      // Update GP Registers
      for (int i = 0; i < gpControllers.length; i++) {
        if (i < wrapper.registers.length) {
          gpControllers[i].text = wrapper.registers[i].toString();
        }
      }

      // Update Flag Registers (C, O, S, Z)
      for (int i = 0; i < flagControllers.length; i++) {
        if (i < wrapper.flags.length) {
          flagControllers[i].text = wrapper.flags[i] ? "1" : "0";
        }
      }
    } else {
      // Initialization/Reset logic
      for (var ctrl in gpControllers) {
        ctrl.text = "0";
      }
      for (var ctrl in flagControllers) {
        ctrl.text = "0";
      }
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFF8FAFC),
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(70),
        child: appHeader(
          onBack: () => Navigator.pop(context), // optional
        ),
      ),

      body:
      Column(
            children: [
              SizedBox(height: 12,),
              Text('Debugging Screen',style: TextStyle(fontWeight: FontWeight.bold, fontSize: 28, color: Color(0xFF1E3A8A))),
              Expanded(
                flex: 3,
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: SingleChildScrollView(
                    child: Card(
                      color: Colors.white,
                      elevation: 5,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                GestureDetector(
                                  onTap: (isLoading || isSteppingBack || currentStepLine <= 1) ? null : () => handleBackward(),
                                  child: Container(
                                    height: 40,
                                    width: 95,
                                    decoration: BoxDecoration(
                                      color: (currentStepLine <= 1) ? Colors.grey : const Color(0xFF1E3A8A),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        isSteppingBack // Only show spinner if the Back action is specifically happening
                                            ? const SizedBox(
                                          height: 16,
                                          width: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                            : const Icon(Icons.arrow_back_ios_sharp, color: Colors.white, size: 16),
                                        const SizedBox(width: 4),
                                        const Text('Backward', style: TextStyle(color: Colors.white)),
                                      ],
                                    ),
                                  ),
                                ),

                                GestureDetector(
                                  onTap: () => handleForward(),
                                  child: Container(
                                    height: 40,
                                    width: 95,
                                    decoration: BoxDecoration(
                                      color: Color(0xFF1E3A8A),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Text('Forward', style: TextStyle(color: Colors.white),),
                                        SizedBox(width: 2,),
                                        // Icon(Icons.arrow_forward_ios_sharp, color: Colors.white, size: 16,)
                                        isStepping
                                            ? const SizedBox(
                                          height: 16,
                                          width: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                            : const Icon(Icons.arrow_forward_ios, color: Colors.white, size: 18),
                                      ],
                                    ),
                                  ),
                                ),

                                GestureDetector(
                                  onTap: () {
                                    handleRun(); // Calls the new full-execution logic
                                  },
                                  child: Container(
                                    height: 40,
                                    width: 60,
                                    decoration: BoxDecoration(
                                      color: Color(0xFF1E3A8A),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        isRunning
                                            ? const SizedBox(
                                          height: 16,
                                          width: 16,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            color: Colors.white,
                                          ),
                                        )
                                            : const Icon(Icons.play_arrow, color: Colors.white, size: 20),
                                        SizedBox(width: 2,),
                                        Text('Run', style: TextStyle(color: Colors.white),)
                                      ],
                                    ),
                                  ),
                                ),

                                GestureDetector(
                                  onTap: () {
                                    setState(() {
                                      currentStepLine = 1; // Reset counter
                                      _parseSimulationData(); // Clear UI boxes to 0
                                      errorDisplayController.clear();
                                    });
                                  },
                                  child: Container(
                                    height: 40,
                                    width: 80,

                                    decoration: BoxDecoration(
                                      color: Color(0xFF1E3A8A),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(Icons.restart_alt_outlined, color: Colors.white, size: 22,),
                                        SizedBox(width: 2,),
                                        Text('Reload', style: TextStyle(color: Colors.white),)
                                      ],
                                    ),
                                  ),
                                ),

                              ],
                            ),

                            SizedBox(height: 12,),

                            Text('Program Display',style: TextStyle(fontSize: 18, color: Color(0xFF1E3A8A)), textAlign: TextAlign.left, ),

                            SizedBox(height: 12,),


                            // Inside your build method, replace the TextFormField with this:
                            Container(
                              height: 250,
                              width: double.infinity,
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.grey.shade300),
                              ),
                              child: SingleChildScrollView(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                // Always use RichText to ensure the yellow highlight is visible on line 1
                                child: RichText(
                                  text: _buildHighlightedText(assemblyCodeController.text, currentStepLine),
                                ),
                              ),
                            ),

                            SizedBox(height: 12,),
                            Card(
                              elevation: 2,
                              color: Color(0xFFEFF6FF),
                              child: Padding(
                                padding: const EdgeInsets.all(8.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Error Display', style: TextStyle( fontWeight: FontWeight.normal, fontSize: 18 , color: Color(0xFF1E3A8A)),),
                                    SizedBox(height: 8,),
                                    TextFormField(
                                      controller: errorDisplayController,
                                      readOnly: true,
                                      decoration: appTextFieldDecoration(hint: '',
                                        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: consts.largeTextSize),
                                      ),
                                      minLines: 2,
                                      maxLines: 2,
                                      keyboardType: TextInputType.multiline,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                ),
              ),

              Divider(
                color: Color(0xFF1E3A8A),
                thickness: 2,      // The line's height
                indent: 20,         // Empty space to the left
                endIndent: 20,      // Empty space to the right
              ),

              Expanded(
                flex: 7,
                child: Padding(
                  padding: EdgeInsets.all(8),
                  child: SingleChildScrollView(
                    child: Card(
                      color: Colors.white,
                      elevation: 5,
                      child: Padding(padding: EdgeInsets.all(16),
                        child: Column(
                          children: [
                            Text('Register Display',style: TextStyle(fontSize: 18, color: Color(0xFF1E3A8A)), textAlign: TextAlign.left, ),
                            SizedBox(height: 4,),
                            Card(
                              elevation: 3,
                              color: Color(0xFFEFF6FF),
                              child: Padding(
                                padding: const EdgeInsets.all(6),
                                child: Column(
                                  children: [
                                    for(int i = 0; i < gpRegisterNames.length; i += 4)...[
                                      _getGpRegisters(i),
                                      SizedBox(height: 8,),
                                    ]
                                  ],
                                ),
                              ),
                            ),

                            SizedBox(height: 4,),
                            Text('Flag Registers Display',style: TextStyle(fontSize: 18, color: Color(0xFF1E3A8A)), textAlign: TextAlign.left, ),
                            SizedBox(height: 4,),
                            Card(
                              elevation: 3,
                              color: Color(0xFFEFF6FF),
                              child: Padding(
                                padding: const EdgeInsets.all(6),
                                child: Column(
                                  children: [
                                    for(int i = 0; i < flagRegisterNames.length; i += 4)...[
                                      _getflagRegisters(i),
                                      SizedBox(height: 8,),
                                    ]
                                  ],
                                ),
                              ),
                            ),

                            SizedBox(height: 4,),
                            Text('Output',style: TextStyle(fontSize: 18, color: Color(0xFF1E3A8A)), textAlign: TextAlign.left, ),
                            SizedBox(height: 4,),
                            TextFormField(
                              controller: outputDisplayController,
                              readOnly: true,
                              minLines: 1,
                              maxLines: 1,
                              keyboardType: TextInputType.multiline,
                              decoration: appTextFieldDecoration(
                                hint: '',
                                contentPadding: EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: consts.largeTextSize,
                                ),
                              ).copyWith(
                                filled: true,                       // enable background fill
                                fillColor: const Color(0xFFF8FAFC), // your desired background color
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                ),
              )
            ],
          ),
      // ),

      bottomNavigationBar: // FOOTER
      appBottomNavBar(
        context: context,
        activeScreen: "program-editor",
      ),
    );
  }

  // --- Use this version for GP Registers ---
  Widget _getGpRegisters(int index) {
    return Row(
      children: List.generate(4, (i) {
        int actualIndex = index + i;

        // If we've run out of registers, show an empty space to keep alignment
        if (actualIndex >= gpRegisterNames.length) return Expanded(child: Container());

        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4.0),
            child: Column(
              children: [
                Text(
                  gpRegisterNames[actualIndex],
                  style: const TextStyle(
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF1E3A8A)
                  ),
                ),
                const SizedBox(height: 8),
                _buildRegisterField(gpControllers[actualIndex]),
              ],
            ),
          ),
        );
      }),
    );
  }

// --- Use this version for Flag Registers ---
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
                Text(
                  flagRegisterNames[actualIndex],
                  style: const TextStyle(
                      fontWeight: FontWeight.w500,
                      color: Color(0xFF1E3A8A)
                  ),
                ),
                const SizedBox(height: 8),
                _buildRegisterField(flagControllers[actualIndex]),
              ],
            ),
          ),
        );
      }),
    );
  }
}


//Register text display Boxes
Widget _buildRegisterField(TextEditingController controller) {
  return TextFormField(
    controller: controller,
    readOnly: true,
    textAlign: TextAlign.center,
    decoration: appTextFieldDecoration(
      hint: '',
    ).copyWith(
      filled: true,
      fillColor: const Color(0xFFF8FAFC),
    ),
  );
}