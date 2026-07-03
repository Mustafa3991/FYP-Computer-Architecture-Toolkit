import 'package:computer_architecture_toolkit/Shared/Styles.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../Services/ApiService.dart';
import '../Shared/Constants.dart';
import '../utils/clock_cycle_utils.dart';
import 'CompareArchitecture.dart';

class comparisonScreen extends StatefulWidget {
  final int selectedIndex;
  final int selectedArchId;

  const comparisonScreen({
    super.key,
    required this.selectedIndex,
    required this.selectedArchId
  });

  @override
  State<comparisonScreen> createState() => _comparisonScreenState();
}

class _comparisonScreenState extends State<comparisonScreen> {

  late Constants consts;

  int selectedIndex = 0; // default selected index (first item)
  late ApiService _apiService;
  List<Map<String, dynamic>> savedFiles = [];
  int cyclesSide1 = 0;
  int cyclesSide2 = 0;

  Map<String, dynamic>? selectedFileMap1;
  Map<String, dynamic>? selectedFileMap2;

  bool isLoading1 = false; // Left Run
  bool isLoading2 = false; // Right Run
  bool isOpening1 = false; // Left Open
  bool isOpening2 = false; // Right Open

  // Controllers for Side 1
  final TextEditingController AssemblyCode1Controller = TextEditingController();
  final TextEditingController ErrorDisplay1Controller = TextEditingController();
  final TextEditingController ClockCycles1Controller = TextEditingController();

  final TextEditingController AssemblyCode2Controller = TextEditingController();
  final TextEditingController ErrorDisplay2Controller = TextEditingController();
  final TextEditingController ClockCycles2Controller = TextEditingController();


  @override
  void initState() {
    super.initState();
    _apiService = ApiService();
    _loadFiles();
  }

  Future<void> _loadFiles() async {
    final files = await _apiService.getCodeFiles(widget.selectedArchId);
    setState(() => savedFiles = files);
  }

  void _showOpenDialog(bool isSideOne) {
    Map<String, dynamic>? tempSelection = isSideOne ? selectedFileMap1 : selectedFileMap2;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Dialog(
              backgroundColor: Colors.transparent,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const SizedBox(width: 40),
                        Text("Open File (Side ${isSideOne ? '1' : '2'})", style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                        IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
                      ],
                    ),
                    const SizedBox(height: 20),
                    const Text('Select File', style: TextStyle(fontSize: 16, color: Color(0xFF1E3A8A))),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey.shade400),
                      ),
                      child: DropdownButton<Map<String, dynamic>>(
                        value: tempSelection,
                        hint: const Text('Choose a file'),
                        isExpanded: true,
                        underline: const SizedBox(),
                        items: savedFiles.map((file) {
                          return DropdownMenuItem<Map<String, dynamic>>(
                            value: file,
                            child: Text(file['FileName'] ?? 'Untitled'),
                          );
                        }).toList(),
                        onChanged: (newValue) {
                          setDialogState(() => tempSelection = newValue);
                          setState(() {
                            if (isSideOne) selectedFileMap1 = newValue;
                            else selectedFileMap2 = newValue;
                          });
                        },
                      ),
                    ),
                    const SizedBox(height: 24),
                    GestureDetector(
                      onTap: tempSelection == null ? null : () => _handleOpenFile(isSideOne),
                      child: Container(
                        height: 40,
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: tempSelection == null ? Colors.grey : const Color(0xFF1E3A8A),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Center(
                          child: Text('Open', style: TextStyle(color: Colors.white, fontSize: 18)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _handleOpenFile(bool isSideOne) async {
    final selectedMap = isSideOne ? selectedFileMap1 : selectedFileMap2;
    if (selectedMap == null) return;

    setState(() => isSideOne ? isOpening1 = true : isOpening2 = true);
    Navigator.pop(context); // Close the dialog

    try {
      final data = await _apiService.getCodeFileById(selectedMap['FileID']);
      if (data != null) {
        setState(() {
          if (isSideOne) AssemblyCode1Controller.text = data['Code'];
          else AssemblyCode2Controller.text = data['Code'];
        });
      }
    } finally {
      setState(() => isSideOne ? isOpening1 = false : isOpening2 = false);
    }
  }

  // Future<void> _handleRun(bool isSideOne) async {
  //   // 1. Get the correct code and clear previous results
  //   final code = isSideOne ? AssemblyCode1Controller.text : AssemblyCode2Controller.text;
  //   if (code.trim().isEmpty) return;
  //
  //   setState(() {
  //     if (isSideOne) {
  //       isLoading1 = true;
  //       ErrorDisplay1Controller.clear();
  //       ClockCycles1Controller.clear();
  //     } else {
  //       isLoading2 = true;
  //       ErrorDisplay2Controller.clear();
  //       ClockCycles2Controller.clear();
  //     }
  //   });
  //
  //   try {
  //     final response = await _apiService.executeAssembly(
  //         archId: widget.selectedArchId,
  //         code: code
  //     );
  //
  //     if (mounted) {
  //       setState(() { // One setState for everything is enough!
  //         if (response.success) {
  //           final cycles = response.data?['cycles']?.toString() ?? 'N/A';
  //
  //           if (isSideOne) {
  //             ErrorDisplay1Controller.text = "Execution Successful";
  //             ClockCycles1Controller.text = "Clock Cycles: $cycles";
  //           } else {
  //             ErrorDisplay2Controller.text = "Execution Successful";
  //             ClockCycles2Controller.text = "Clock Cycles: $cycles";
  //           }
  //         } else {
  //           if (isSideOne) {
  //             ErrorDisplay1Controller.text = response.errorMessage ?? "Simulation Failed";
  //           } else {
  //             ErrorDisplay2Controller.text = response.errorMessage ?? "Simulation Failed";
  //           }
  //         }
  //       });
  //     }
  //   } catch (e) {
  //     if (mounted) {
  //       setState(() {
  //         if (isSideOne) {
  //           ErrorDisplay1Controller.text = "Connection Error: $e";
  //         } else {
  //           ErrorDisplay2Controller.text = "Connection Error: $e";
  //         }
  //       });
  //     }
  //   } finally {
  //     // 2. Stop the loading spinner regardless of success or failure
  //     if (mounted) {
  //       setState(() => isSideOne ? isLoading1 = false : isLoading2 = false);
  //     }
  //   }
  // }

  Future<void> _handleRun(bool isSideOne) async {
    final code = isSideOne ? AssemblyCode1Controller.text : AssemblyCode2Controller.text;
    if (code.trim().isEmpty) return;

    setState(() {
      if (isSideOne) {
        isLoading1 = true;
        ErrorDisplay1Controller.text = "Validating Code...";
      } else {
        isLoading2 = true;
        ErrorDisplay2Controller.text = "Validating Code...";
      }
    });

    try {
      final response = await _apiService.executeAssembly(
          archId: widget.selectedArchId,
          code: code
      );

      if (!response.success) {
        setState(() {
          if (isSideOne) {
            ErrorDisplay1Controller.text = response.errorMessage ?? "Syntax Error";
            ClockCycles1Controller.text = "Cycles: N/A";
          } else {
            ErrorDisplay2Controller.text = response.errorMessage ?? "Syntax Error";
            ClockCycles2Controller.text = "Cycles: N/A";
          }
        });
        return;
      }

      final details = await _apiService.getArchitectureDetails(widget.selectedArchId);

      if (details != null) {
        final Map<String, dynamic> archMap = details.toJson();

        if (archMap['Instructions'] == null) {
          archMap['Instructions'] = archMap['instructions'] ?? archMap['ArchitectureInstructions'];
        }

        final result = CountCycleService.calculateCountCycle(code, archMap);

        setState(() {
          if (isSideOne) {
            cyclesSide1 = result.totalCycles; // Save the raw number
            ClockCycles1Controller.text = "Total Cycles: $cyclesSide1";
          } else {
            cyclesSide2 = result.totalCycles;
            cyclesSide2+=4;
            ClockCycles2Controller.text = "Total Cycles: $cyclesSide2";
          }
        });
        _highlightWinner();
      }
    } catch (e) {
      setState(() {
        if (isSideOne) ErrorDisplay1Controller.text = "Error: $e";
        else ErrorDisplay2Controller.text = "Error: $e";
      });
    } finally {
      setState(() => isSideOne ? isLoading1 = false : isLoading2 = false);
    }
  }

  void _highlightWinner() {
    if (cyclesSide1 > 0 && cyclesSide2 > 0) {
      setState(() {
        print("Comparing Side 1 ($cyclesSide1) and Side 2 ($cyclesSide2)");
      });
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

      body: SingleChildScrollView(
          child: Column(
            children: [
              SizedBox(height: 25,),
              Text('Program Editor',style: TextStyle(fontWeight: FontWeight.bold, fontSize: 28, color: Color(0xFF1E3A8A))),
              Padding(
                padding: const EdgeInsets.fromLTRB(12,8,12,8),
                child: Card(
                  color: Colors.white,
                  elevation: 10,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(8,16,8,8),
                    child: Row(
                      spacing: 10,
                      children: [
                        Expanded(
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: GestureDetector(
                                      onTap: () => _showOpenDialog(true), // Calls helper for Side 1
                                      child: Container(
                                        height: 40,
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF1E3A8A),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: const Row(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Icon(Icons.folder_copy_outlined, color: Colors.white),
                                            SizedBox(width: 6),
                                            Text('Open', style: TextStyle(color: Colors.white)),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              GestureDetector(
                                onTap: isLoading1 ? null : () => _handleRun(true), // Logic for Side 1
                                child: Container(
                                  height: 40,
                                  width: double.infinity,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF1E3A8A),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      isLoading1
                                          ? const SizedBox(
                                        height: 15,
                                        width: 15,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                          : const Icon(Icons.play_arrow_outlined, color: Colors.white),
                                      SizedBox(width: 6,),
                                      Text(isLoading1 ? 'Run' : 'Run', style: TextStyle(color: Colors.white),)
                                    ],
                                  ),
                                ),
                              ),
                              SizedBox(height: 12,),

                              GestureDetector(
                                onTap: () {
                                  Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                          builder: (_) => Comparearchitecture()
                                      )
                                  );
                                },
                                child: Container(
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: Color(0xFF1E3A8A),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.swap_horiz_outlined, color: Colors.white,),
                                      SizedBox(width: 2,),
                                      Text('Use', style: TextStyle(color: Colors.white),)
                                    ],
                                  ),
                                ),
                              ),

                              SizedBox(height: 12,),

                              //Program holding field
                              TextFormField(
                                controller: AssemblyCode1Controller,
                                minLines: 15,
                                maxLines: 15,
                                textCapitalization: TextCapitalization.characters,
                                keyboardType: TextInputType.multiline,
                                decoration: appTextFieldDecoration(
                                  hint: '',
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 12,
                                  ),
                                ).copyWith(
                                  filled: true,
                                  fillColor: Colors.white,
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
                                        controller: ErrorDisplay1Controller,
                                        readOnly: true,
                                        decoration: appTextFieldDecoration(hint: 'No Errors',
                                          contentPadding: EdgeInsets.symmetric(
                                              horizontal: 16,
                                              vertical: 12
                                          ),
                                        ),
                                        minLines: 2,
                                        maxLines: 2,
                                        keyboardType: TextInputType.multiline,
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                              SizedBox(height: 8,),
                              TextFormField(
                                controller: ClockCycles1Controller,
                                readOnly: true,
                                // --- ADD THIS STYLE BLOCK ---
                                style: TextStyle(
                                  color: (cyclesSide1 > 0 && cyclesSide2 > 0 && cyclesSide1 < cyclesSide2)
                                      ? Colors.green
                                      : const Color(0xFF1E3A8A),
                                  fontWeight: (cyclesSide1 > 0 && cyclesSide2 > 0 && cyclesSide1 < cyclesSide2)
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                ),
                                decoration: appTextFieldDecoration(
                                  hint: 'Clock Cycles:',
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                ).copyWith(
                                  filled: true,
                                  fillColor: Colors.white,
                                ),
                                minLines: 1,
                                maxLines: 1,
                                keyboardType: TextInputType.multiline,
                              ),
                            ],
                          ),
                        ),

                        Expanded(
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: GestureDetector(
                                      onTap: () => _showOpenDialog(false),
                                      child: Container(
                                        height: 40,
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF1E3A8A),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: const Row(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Icon(Icons.folder_copy_outlined, color: Colors.white),
                                            SizedBox(width: 6),
                                            Text('Open', style: TextStyle(color: Colors.white)),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              GestureDetector(
                                onTap: isLoading2 ? null : () => _handleRun(false), // Logic for Side 2
                                child: Container(
                                  height: 40,
                                  width: double.infinity,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF1E3A8A),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      isLoading2
                                          ? const SizedBox(
                                        height: 15,
                                        width: 15,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      )
                                          : const Icon(Icons.play_arrow_outlined, color: Colors.white),
                                      SizedBox(width: 6,),
                                      Text(isLoading2 ? 'Run' : 'Run', style: TextStyle(color: Colors.white),)
                                    ],
                                  ),
                                ),
                              ),


                              SizedBox(height: 12,),

                              GestureDetector(
                                onTap: () {
                                  Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                          builder: (_) => Comparearchitecture()
                                      )
                                  );
                                },
                                child: Container(
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: Color(0xFF1E3A8A),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.swap_horiz_outlined, color: Colors.white,),
                                      SizedBox(width: 2,),
                                      Text('Use', style: TextStyle(color: Colors.white),)
                                    ],
                                  ),
                                ),
                              ),

                              SizedBox(height: 12,),

                              //Program holding field
                              TextFormField(
                                controller: AssemblyCode2Controller,
                                minLines: 15,
                                maxLines: 15,
                                keyboardType: TextInputType.multiline,
                                decoration: appTextFieldDecoration(
                                  hint: '',
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 12,
                                  ),
                                ).copyWith(
                                  filled: true,
                                  fillColor: Colors.white,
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
                                        controller: ErrorDisplay2Controller,
                                        readOnly: true,
                                        decoration: appTextFieldDecoration(hint: 'No Errors',
                                          contentPadding: EdgeInsets.symmetric(
                                              horizontal: 16,
                                              vertical: 12
                                          ),
                                        ),
                                        minLines: 2,
                                        maxLines: 2,
                                        keyboardType: TextInputType.multiline,
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                              SizedBox(height: 8,),
                              TextFormField(
                                controller: ClockCycles2Controller,
                                readOnly: true,
                                style: TextStyle(
                                  color: (cyclesSide1 > 0 && cyclesSide2 > 0 && cyclesSide2 < cyclesSide1)
                                      ? Colors.green
                                      : const Color(0xFF1E3A8A),
                                  fontWeight: (cyclesSide1 > 0 && cyclesSide2 > 0 && cyclesSide2 < cyclesSide1)
                                      ? FontWeight.bold
                                      : FontWeight.normal,
                                ),
                                decoration: appTextFieldDecoration(
                                  hint: 'Clock Cycles:',
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                ).copyWith(
                                  filled: true,
                                  fillColor: Colors.white,
                                ),
                                minLines: 1,
                                maxLines: 1,
                                keyboardType: TextInputType.multiline,
                              ),
                            ],
                          ),
                        )
                      ],
                    ),
                  ),
                ),
              ),
            ],
          )
      ),

      bottomNavigationBar: // FOOTER
      appBottomNavBar(
        context: context,
        activeScreen: "program-editor",
      ),
    );
  }
}
