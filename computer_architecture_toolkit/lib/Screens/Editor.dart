import 'package:computer_architecture_toolkit/Shared/Styles.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../Services/ApiService.dart';
import '../Shared/Constants.dart';
import 'Comparison.dart';
import 'RegisterVisualization.dart';
import 'RunStep.dart';

class editorScreen extends StatefulWidget {
  final int selectedArchId; // Store the ID passed from Dashboard
  const editorScreen({super.key, required this.selectedArchId});

  @override
  State<editorScreen> createState() => _editorScreenState();
}

class _editorScreenState extends State<editorScreen> {
  late Constants consts;
  late ApiService apiService;
  List<Map<String, dynamic>> savedFiles = [];
  Map<String, dynamic>? selectedFileMap;

  @override
  void initState() {
    super.initState();
    // Keep the ApiService here, it doesn't need context
    apiService = ApiService();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // It is safe to use MediaQuery/Theme/Provider here
    consts = Constants(context);
  }

  final TextEditingController AssemblyCodeController = TextEditingController();
  final TextEditingController ErrorDisplayController = TextEditingController();
  final TextEditingController saveFileController = TextEditingController();

  // Logic variables
  bool isCompiling = false;
  String? selectedFile;
  // List<String> fileOptions = ['Program1', 'Program2', 'Program3'];


  @override
  void dispose() {
    AssemblyCodeController.dispose();
    ErrorDisplayController.dispose();
    saveFileController.dispose();
    super.dispose();
  }

  // --- API INTEGRATION METHOD ---
  Future<void> runCode() async {
    final code = AssemblyCodeController.text.trim();

    if (code.isEmpty) {
      setState(() => ErrorDisplayController.text = "Error: Please enter assembly code.");
      return;
    }

    setState(() {
      isCompiling = true;
      ErrorDisplayController.text = "Compiling and simulating... please wait."; // Feedback!
    });

    await Future.delayed(Duration.zero);

    setState(() {
      isCompiling = true;
      ErrorDisplayController.clear();
    });

    try {
      final response = await apiService.executeAssembly(
          archId: widget.selectedArchId,
          code: code
      );

      if (response != null) {
        Constants.latestExecutionResult = response;

        if (response.success) {
          if (!mounted) return;
          Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => registerVisualizationScreen(
                    simulationResult: response.data,
                    selectedArchId: widget.selectedArchId,
                  )
              )
          );
        } else {
          setState(() => ErrorDisplayController.text = response.errorMessage ?? "Unknown Error");
        }
      }
    } catch (e) {
      setState(() => ErrorDisplayController.text = "Connection Error: $e");
    } finally {
      setState(() => isCompiling = false);
    }
  }

  Future<void> _loadFiles() async {
    final files = await apiService.getCodeFiles(widget.selectedArchId);
    setState(() {
      savedFiles = files;
    });
  }

  Future<void> handleSave() async {
    if (saveFileController.text.trim().isEmpty) return;

    bool success = await apiService.saveCodeFile(
        widget.selectedArchId,
        saveFileController.text, // The name the user typed
        AssemblyCodeController.text // The big block of code
    );

    if (success) {
      await _loadFiles(); // Refresh list
      Navigator.pop(context);
      saveFileController.clear();
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("File saved successfully!"))
      );
    }
  }

  Future<void> handleOpen() async {
    if (selectedFileMap == null) return;

    final fileData = await apiService.getCodeFileById(selectedFileMap!['FileID']);

    if (fileData != null) {
      setState(() {
        AssemblyCodeController.text = fileData['Code'] ?? "";
      });

      Navigator.pop(context);

      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("File loaded successfully"))
      );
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
                padding: const EdgeInsets.all(16),
                child: Card(
                  color: Colors.white,
                  elevation: 5,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            GestureDetector(
                              onTap: isCompiling ? null : () => runCode(),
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
                                    isCompiling
                                        ? const SizedBox(
                                      height: 15,
                                      width: 15,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                        : const Icon(Icons.play_arrow_outlined, color: Colors.white),
                                    SizedBox(width: 4,),
                                    Text('Run', style: TextStyle(color: Colors.white),)
                                  ],
                                ),
                              ),
                            ),

                            GestureDetector(
                              onTap: () {
                                Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) => runStepScreen(
                                          selectedIndex: 3,
                                          selectedArchId: widget.selectedArchId,
                                          initialCode: AssemblyCodeController.text, // Pass the current text here!
                                        )
                                    )
                                );
                              },
                              child: Container(
                                height: 40,
                                width: 100,

                                decoration: BoxDecoration(
                                  color: Color(0xFF1E3A8A),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.smart_display_outlined, color: Colors.white,),
                                    SizedBox(width: 2,),
                                    Text('Run Step', style: TextStyle(color: Colors.white),)
                                  ],
                                ),
                              ),
                            ),

                            GestureDetector(
                              onTap: () {
                                showDialog(
                                  context: context,
                                  barrierDismissible: false, // Prevents tapping outside to close
                                  builder: (context) {
                                    return Dialog(
                                      backgroundColor: Colors.transparent,
                                      child: SingleChildScrollView(
                                        child: Container(
                                          width: MediaQuery.of(context).size.width * 0.85, // 85% width
                                          padding: EdgeInsets.all(16),
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius: BorderRadius.circular(16),
                                          ),
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Row(
                                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                children: [
                                                  SizedBox(width: 50,),
                                                  Text(
                                                    "Save File",
                                                    style: TextStyle(
                                                      fontSize: 20,
                                                      fontWeight: FontWeight.bold,
                                                      color: Colors.black,
                                                    ),
                                                  ),
                                                  IconButton(
                                                    padding: EdgeInsets.zero,
                                                    constraints: BoxConstraints(),
                                                    icon: Icon(Icons.close, size: 24, color: Colors.grey[700]),
                                                    onPressed: () => Navigator.pop(context),
                                                  ),
                                                ],
                                              ),

                                              SizedBox(height: 20),
                                              Text('File Name', style: TextStyle(fontSize: 16, color: Color(0xFF1E3A8A))),
                                              SizedBox(height: 8),
                                              TextFormField(
                                                controller: saveFileController, // your controller
                                                minLines: 1,
                                                maxLines: 1,
                                                decoration: appTextFieldDecoration(
                                                  hint: 'Enter file name',
                                                  contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                                ).copyWith(
                                                  filled: true,
                                                  fillColor: const Color(0xFFF8FAFC),
                                                ),
                                              ),

                                              SizedBox(height: 24),
                                              Row(
                                                mainAxisAlignment: MainAxisAlignment.end,
                                                children: [
                                                  GestureDetector(
                                                    onTap: () {
                                                      handleSave();
                                                    },
                                                    child: Container(
                                                      height: 35,
                                                      width: 305,
                                                      decoration: BoxDecoration(
                                                        color: Color(0xFF1E3A8A),
                                                        borderRadius: BorderRadius.circular(8),
                                                      ),
                                                      child: Row(
                                                        mainAxisAlignment: MainAxisAlignment.center,
                                                        children: [
                                                          Text('Save File', style: TextStyle(color: Colors.white, fontSize: 18),)
                                                        ],
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                );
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
                                    Icon(Icons.save_outlined, color: Colors.white,),
                                    SizedBox(width: 2,),
                                    Text('Save', style: TextStyle(color: Colors.white),)
                                  ],
                                ),
                              ),
                            ),

                            GestureDetector(
                              onTap: () async {
                                await _loadFiles();

                                setState(() {
                                  selectedFileMap = null;
                                });

                                if (!mounted) return;

                                showDialog(
                                  context: context,
                                  barrierDismissible: false,
                                  builder: (context) {
                                    return StatefulBuilder(
                                      builder: (context, setDialogState) {
                                        return Dialog(
                                          backgroundColor: Colors.transparent,
                                          child: SingleChildScrollView(
                                            child: Container(
                                              width: MediaQuery.of(context).size.width * 0.85,
                                              padding: const EdgeInsets.all(16),
                                              decoration: BoxDecoration(
                                                color: Colors.white,
                                                borderRadius: BorderRadius.circular(16),
                                              ),
                                              child: Column(
                                                mainAxisSize: MainAxisSize.min,
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  // Header Row
                                                  Row(
                                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                    children: [
                                                      const SizedBox(width: 40),
                                                      const Text("Open File", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                                                      IconButton(
                                                        icon: const Icon(Icons.close),
                                                        onPressed: () => Navigator.pop(context),
                                                      ),
                                                    ],
                                                  ),

                                                  const SizedBox(height: 20),
                                                  const Text('Select File', style: TextStyle(fontSize: 16, color: Color(0xFF1E3A8A))),
                                                  const SizedBox(height: 8),

                                                  // The Dropdown
                                                  Container(
                                                    padding: const EdgeInsets.symmetric(horizontal: 12),
                                                    decoration: BoxDecoration(
                                                      color: const Color(0xFFF8FAFC),
                                                      borderRadius: BorderRadius.circular(8),
                                                      border: Border.all(color: Colors.grey.shade400),
                                                    ),
                                                    child: DropdownButton<Map<String, dynamic>>(
                                                      value: selectedFileMap,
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
                                                        // This updates the UI INSIDE the dialog
                                                        setDialogState(() {
                                                          selectedFileMap = newValue;
                                                        });
                                                      },
                                                    ),
                                                  ),

                                                  const SizedBox(height: 24),

                                                  // The Open Button
                                                  GestureDetector(
                                                    onTap: () async {
                                                      if (selectedFileMap != null) {
                                                        await handleOpen(); // Fetches code and updates AssemblyCodeController
                                                      }
                                                    },
                                                    child: Container(
                                                      height: 40,
                                                      width: double.infinity, // Fills the dialog width better
                                                      decoration: BoxDecoration(
                                                        color: const Color(0xFF1E3A8A),
                                                        borderRadius: BorderRadius.circular(8),
                                                      ),
                                                      child: const Center(
                                                        child: Text('Open File', style: TextStyle(color: Colors.white, fontSize: 16)),
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        );
                                      },
                                    );
                                  },
                                );
                              },
                              child: Container(
                                height: 40,
                                width: 80,
                                decoration: BoxDecoration(
                                  color: const Color(0xFF1E3A8A),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.folder_copy_outlined, color: Colors.white, size: 18),
                                    SizedBox(width: 4),
                                    Text('Open', style: TextStyle(color: Colors.white)),
                                  ],
                                ),
                              ),
                            )
                          ],
                        ),

                        SizedBox(height: 12,),
                        GestureDetector(
                          onTap: () {
                            Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => comparisonScreen(
                                      selectedIndex: 3, // Assuming this is for your nav bar index
                                      selectedArchId: widget.selectedArchId, // Pass the ID here
                                    )
                                )
                            );
                          },
                          child: Container(
                            height: consts.largeTextSize+consts.smallTextSize*2,
                            decoration: BoxDecoration(
                              color: Color(0xFF1E3A8A),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.swap_horiz_outlined, color: Colors.white,),
                                SizedBox(width: 2,),
                                Text('Compare', style: TextStyle(color: Colors.white),)
                              ],
                            ),
                          ),
                        ),

                        SizedBox(height: 24,),

                        TextFormField(
                          controller: AssemblyCodeController,
                          minLines: 15,
                          maxLines: 15,
                          textCapitalization: TextCapitalization.characters,
                          keyboardType: TextInputType.multiline,
                          decoration: appTextFieldDecoration(
                            hint: 'Write Assembly Code here to compile and execute',
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: consts.largeTextSize,
                            ),
                          ).copyWith(
                            filled: true,                       // enable background fill
                            fillColor: const Color(0xFFF8FAFC), // your desired background color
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
                                  controller: ErrorDisplayController,
                                  readOnly: true,
                                  decoration: appTextFieldDecoration(hint: 'No Errors to display',
                                    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: consts.largeTextSize),
                                  ),
                                  minLines: 2,
                                  maxLines: 5,
                                  keyboardType: TextInputType.multiline,

                                ),
                              ],
                            ),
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
