import 'package:computer_architecture_toolkit/Shared/Styles.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../Services/ApiService.dart';
import '../Shared/Constants.dart';

class memoryScreen extends StatefulWidget {
  const memoryScreen({super.key});

  @override
  State<memoryScreen> createState() => _memoryScreenState();
}

class _memoryScreenState extends State<memoryScreen> {
  late Constants consts = Constants(context);
  final ApiService apiService = ApiService();
  int? architectureId;
  bool showInstructions = true;

  // Changed to 16 bits to meet committee specifications
  int cellsPerRow = 16;
  final int codeSegmentLimit = 100;

  int memorySizeInBytes = 0;
  int stackSizeInBytes = 0;
  bool isLoading = true;
  int stackPointer = 0;

  List<int> memoryBits = [];
  List<int> stackBits = [];

  @override
  void initState() {
    super.initState();
    _loadMemorySettings();
  }

  Future<void> _loadMemorySettings() async {
    try {
      final SharedPreferences prefs = await SharedPreferences.getInstance();
      final int? activeIdFromStorage = prefs.getInt('selected_arch_id');

      if (activeIdFromStorage == null) {
        if (mounted) setState(() => isLoading = false);
        return;
      }

      final details = await apiService.getArchitectureDetails(activeIdFromStorage);

      if (details != null) {
        memorySizeInBytes = details.architecture.MemorySize ?? 16;
        stackSizeInBytes = details.architecture.StackSize ?? 8;
        architectureId = activeIdFromStorage;

        memoryBits = List.filled(memorySizeInBytes * 8, 0);
        stackBits = List.filled(stackSizeInBytes * 8, 0);

        if (Constants.latestExecutionResult != null) {
          final res = Constants.latestExecutionResult!;

          res.memorySummary.forEach((address, value) {
            try {
              _updateBitsFromValue(memoryBits, int.parse(address), value);
            } catch (e) { print("Memory Parse Error: $e"); }
          });

          res.stackSummary.forEach((address, value) {
            try {
              _updateBitsFromValue(stackBits, int.parse(address), value);
            } catch (e) { print("Stack Parse Error: $e"); }
          });

          int apiSP = res.stackPointer;
          if (apiSP != null) {
            stackPointer = apiSP;
            print("STACK POINTER: $stackPointer");
          } else {
            stackPointer = -1;
          }
        }
      }
    } catch (e) {
      print("General Initialization Error: $e");
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  void syncExecutionData(ExecutionResponse response) {
    setState(() {
      Constants.latestExecutionResult = response;

      final instructions = response.instructionDetails;
      if (instructions.isNotEmpty) {
        for (int i = 0; i < instructions.length; i++) {
          if (i >= 50) break;
          String binary = instructions[i].binaryFormat.replaceAll(" ", "").padLeft(16, '0');
          for (int bitIdx = 0; bitIdx < 16; bitIdx++) {
            int globalBitIndex = (i * 16) + bitIdx;
            if (globalBitIndex < memoryBits.length) {
              memoryBits[globalBitIndex] = int.tryParse(binary[bitIdx]) ?? 0;
            }
          }
        }
      }

      response.memorySummary.forEach((address, value) {
        int? addr = int.tryParse(address);
        if (addr != null && addr >= 100) {
          _updateBitsFromValue(memoryBits, addr, value);
        }
      });

      stackBits = List.filled(stackSizeInBytes * 8, 0);
      response.stackSummary.forEach((address, value) {
        int? addr = int.tryParse(address);
        if (addr != null) {
          _updateBitsFromValue(stackBits, addr, value);
        }
      });

      dynamic rawSP = response.data?['StackPointer'] ?? response.data?['stackPointer'];
      int? apiSP = (rawSP != null) ? int.tryParse(rawSP.toString()) : null;

      if (apiSP != null) {
        stackPointer = apiSP;
      } else {
        stackPointer = -1;
      }
    });
  }

  void updateMemoryByte(int address, int byteValue) {
    String binaryString = byteValue.toRadixString(2).padLeft(8, '0');
    for (int i = 0; i < 8; i++) {
      setState(() {
        memoryBits[(address * 8) + i] = int.parse(binaryString[i]);
      });
    }
  }

  void _updateBitsFromValue(List<int> bitList, int address, int value) {
    int startIndex = address * 8;
    if (startIndex + 7 >= bitList.length) return;

    for (int i = 0; i < 8; i++) {
      bitList[startIndex + i] = (value >> i) & 1;
    }
  }

  int _getRawDecimalValue(int byteIndex, List<int> dataSource) {
    int startIndex = byteIndex * 8;
    if (startIndex + 7 >= dataSource.length) return 0;

    int val = 0;
    for (int i = 0; i < 8; i++) {
      if (dataSource[startIndex + i] == 1) {
        val += (1 << i);
      }
    }
    return val;
  }

  void pushValue() {
    setState(() {
      if (stackPointer > 0) {
        stackPointer--;
      }
    });
  }

  void popValue() {
    setState(() {
      if (stackPointer < stackSizeInBytes - 1) {
        stackPointer++;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // Total words calculation (2 bytes per row)
    int totalMemoryWords = memorySizeInBytes ~/ 2;
    int totalStackWords = stackSizeInBytes ~/ 2;

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(70),
        child: appHeader(onBack: () => Navigator.pop(context)),
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('   Memory Values', style: TextStyle(fontSize: 18, color: Color(0xFF1E3A8A))),
                  Row(
                    children: [
                      ActionChip(
                        backgroundColor: const Color(0xFF1E3A8A).withOpacity(0.1),
                        label: Text("$cellsPerRow Bits",
                            style: const TextStyle(fontSize: 11, color: Color(0xFF1E3A8A))),
                        onPressed: () {
                          // Clean switch toggle if you still want variance, otherwise locked to 16
                          setState(() => cellsPerRow = (cellsPerRow == 16 ? 8 : 16));
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          if (isLoading)
            const SliverToBoxAdapter(child: Center(child: CircularProgressIndicator()))
          else
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                      (context, index) {
                    // Two byte addresses fit into one row index
                    int startByteAddress = index * 2;
                    bool isCodeSegment = startByteAddress < codeSegmentLimit;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (index == 0)
                          _buildSegmentHeader("CODE SEGMENT (Instructions 0-99)", Colors.blue.withOpacity(0.05)),

                        if (startByteAddress == codeSegmentLimit || startByteAddress == codeSegmentLimit + 1)
                          _buildSegmentHeader("DATA SEGMENT (Address $codeSegmentLimit+)", Colors.grey.withOpacity(0.1)),

                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 12),
                          child: _getMemoryBlocks(index, memoryBits, isCodeSegment),
                        ),
                      ],
                    );
                  },
                  childCount: totalMemoryWords,
                ),
              ),
            ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 30, 16, 10),
              child: const Text('   Stack Values', style: TextStyle(fontSize: 18, color: Color(0xFF1E3A8A))),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 40),
              child: _buildStackVisualization(totalStackWords),
            ),
          ),
        ],
      ),
      bottomNavigationBar: appBottomNavBar(context: context, activeScreen: "memory"),
    );
  }

  Widget _buildSegmentHeader(String text, Color bgColor) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      color: bgColor,
      width: double.infinity,
      child: Text(
        "--- $text ---",
        style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: Color(0xFF1E3A8A),
            letterSpacing: 1.1
        ),
      ),
    );
  }

  Widget _getMemoryBlocks(int index, List<int> dataSource, bool isCodeSegment) {
    bool shouldShowBinaryFormat = showInstructions && isCodeSegment;
    Color primaryBlue = const Color(0xFF1E3A8A);
    const double cellSize = 12.0; // Slightly smaller to comfortably fit 16 circles on a phone width

    // Map word row to base byte addresses
    int targetAddress = (cellsPerRow == 16) ? index * 2 : index;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        children: [
          _buildAddressRow(
            address: targetAddress,
            dataSource: dataSource,
            isCodeSegment: isCodeSegment,
            shouldShowBinaryFormat: shouldShowBinaryFormat,
            cellSize: cellSize,
            primaryBlue: primaryBlue,
            bitsToGenerate: cellsPerRow,
          ),
        ],
      ),
    );
  }

  Widget _buildAddressRow({
    required int address,
    required List<int> dataSource,
    required bool isCodeSegment,
    required bool shouldShowBinaryFormat,
    required double cellSize,
    required Color primaryBlue,
    required int bitsToGenerate,
  }) {
    // Label display matches Word Addressing or base pair address
    String displayHex = (bitsToGenerate == 16)
        ? "W0x${(address ~/ 2).toRadixString(16).padLeft(2, '0').toUpperCase()}"
        : "0x${address.toRadixString(16).padLeft(2, '0').toUpperCase()}";

    return Row(
      children: [
        SizedBox(
          width: 65,
          child: Text(
            displayHex,
            style: TextStyle(
              fontSize: 13,
              fontFamily: 'monospace',
              color: isCodeSegment ? primaryBlue : Colors.grey.shade600,
              fontWeight: isCodeSegment ? FontWeight.bold : FontWeight.w500,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(bitsToGenerate, (bitIndex) {
              return _buildBitCircle(address, bitIndex, dataSource, shouldShowBinaryFormat, cellSize, primaryBlue);
            }),
          ),
        ),
        const SizedBox(width: 4),
      ],
    );
  }

  Widget _buildBitCircle(int baseAddress, int bitIndex, List<int> dataSource, bool shouldShowBinaryFormat, double size, Color color) {
    String bitValue = "0";

    // For 16-bit visualization rows, determine which exact byte we are stepping through
    int targetAddress = baseAddress;
    int structuralBitIndex = bitIndex;

    if (cellsPerRow == 16 && bitIndex >= 8) {
      targetAddress = baseAddress + 1;
      structuralBitIndex = bitIndex - 8;
    }

    bool isInsideInstructionZone = targetAddress < codeSegmentLimit;

    if (isInsideInstructionZone && shouldShowBinaryFormat && Constants.latestExecutionResult != null) {
      var details = Constants.latestExecutionResult!.instructionDetails;

      // Compute direct index in the absolute instruction bit array sequence
      int globalBitPosition = (baseAddress * 8) + bitIndex;
      int instructionIndex = globalBitPosition ~/ 16;
      int bitWithinInstruction = globalBitPosition % 16;

      if (instructionIndex < details.length) {
        String binary = details[instructionIndex].binaryFormat.replaceAll(" ", "").padLeft(16, '0');
        if (bitWithinInstruction < binary.length) {
          bitValue = binary[bitWithinInstruction];
        }
      }
    } else {
      int globalBitIndex = (targetAddress * 8) + structuralBitIndex;
      if (globalBitIndex < dataSource.length) {
        bitValue = dataSource[globalBitIndex].toString();
      }
    }

    bool isFilled = bitValue == "1";

    return Container(
      height: size,
      width: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isFilled ? color : Colors.white,
        border: Border.all(
          color: isFilled ? color : color.withOpacity(0.3),
          width: 1.2,
        ),
      ),
    );
  }

  Widget _buildStackVisualization([int? totalStackWords]) {
    if (isLoading) return const Center(child: CircularProgressIndicator());

    // Default fallback calculation if parameter omitted
    int displayCount = totalStackWords ?? (stackSizeInBytes ~/ 2);

    return Card(
      elevation: 3,
      margin: const EdgeInsets.symmetric(horizontal: 16),
      color: const Color(0xFFEFF6FF),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        child: ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: displayCount,
          itemBuilder: (context, index) {
            // Processing row structures to display 16-bit word blocks
            int currentWordIdx = (displayCount - 1) - index;
            int highByteAddr = currentWordIdx * 2;
            int lowByteAddr = (currentWordIdx * 2) + 1;

            int highVal = _getRawDecimalValue(highByteAddr, stackBits);
            int lowVal = _getRawDecimalValue(lowByteAddr, stackBits);

            // Combine values to display as a full 16-bit word value
            int combinedWordValue = (highVal << 8) | lowVal;

            // The row gets the SP marker if the stack pointer targets either byte inside it
            bool isTop = (stackPointer == highByteAddr || stackPointer == lowByteAddr);
            bool hasData = highByteAddr <= stackPointer || lowByteAddr <= stackPointer;

            return Padding(
              padding: const EdgeInsets.only(bottom: 6.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'W${currentWordIdx.toString().padLeft(2, '0')} ',
                    style: const TextStyle(fontFamily: 'monospace', color: Colors.grey),
                  ),
                  Container(
                    width: 160,
                    height: 35,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isTop ? Colors.white : Colors.white.withOpacity(0.6),
                      border: Border.all(
                        color: isTop ? const Color(0xFF1E3A8A) : Colors.blueGrey.withOpacity(0.2),
                        width: isTop ? 2 : 1,
                      ),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      hasData ? combinedWordValue.toString() : "0",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: isTop ? const Color(0xFF1E3A8A) : Colors.black87,
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 80,
                    child: isTop
                        ? const Row(
                      children: [
                        Icon(Icons.arrow_back, size: 18, color: Color(0xFF1E3A8A)),
                        SizedBox(width: 4),
                        Text(
                          "SP",
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: Color(0xFF1E3A8A),
                          ),
                        ),
                      ],
                    )
                        : const SizedBox(),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

// import 'package:computer_architecture_toolkit/Shared/Styles.dart';
// import 'package:flutter/material.dart';
// import 'package:shared_preferences/shared_preferences.dart';
// import '../Services/ApiService.dart';
// import '../Shared/Constants.dart';
//
// class memoryScreen extends StatefulWidget {
//   const memoryScreen({super.key});
//
//   @override
//   State<memoryScreen> createState() => _memoryScreenState();
// }
//
// class _memoryScreenState extends State<memoryScreen> {
//
//   late Constants consts = Constants(context);
//   // Add this to your State class
//   final ApiService apiService = ApiService();
// // You should pass this ID from the previous screen via the constructor
//   int? architectureId;
// // At the top of your state class
//   bool showInstructions = true;
//   int cellsPerRow = 8;
//   // Inside _memoryScreenState
//   final int codeSegmentLimit = 100;
//
// // Dynamic values from SQL
//   int memorySizeInBytes = 0;
//   int stackSizeInBytes = 0;
//   bool isLoading = true;
// // The current index the stack is pointing to
//   int stackPointer = 0;
//
// // Data representation: Each index is 1 bit (0 or 1)
// // Total length = SizeInBytes * 8
//   List<int> memoryBits = [];
//   List<int> stackBits = [];
//
//
//   @override
//   void initState() {
//     super.initState();
//     _loadMemorySettings();
//   }
//
//
//   // --- FIX 1: Optimized Initialization ---
//   Future<void> _loadMemorySettings() async {
//     try {
//       final SharedPreferences prefs = await SharedPreferences.getInstance();
//       final int? activeIdFromStorage = prefs.getInt('selected_arch_id');
//
//       if (activeIdFromStorage == null) {
//         if (mounted) setState(() => isLoading = false);
//         return;
//       }
//
//       final details = await apiService.getArchitectureDetails(activeIdFromStorage);
//
//       if (details != null) {
//         memorySizeInBytes = details.architecture.MemorySize ?? 16;
//         stackSizeInBytes = details.architecture.StackSize ?? 8;
//         architectureId = activeIdFromStorage;
//
//         memoryBits = List.filled(memorySizeInBytes * 8, 0);
//         stackBits = List.filled(stackSizeInBytes * 8, 0);
//
//         if (Constants.latestExecutionResult != null) {
//           final res = Constants.latestExecutionResult!;
//
//           // Map Memory
//           res.memorySummary.forEach((address, value) {
//             try {
//               _updateBitsFromValue(memoryBits, int.parse(address), value);
//             } catch (e) { print("Memory Parse Error: $e"); }
//           });
//
//           // Map Stack Bits
//           res.stackSummary.forEach((address, value) {
//             try {
//               _updateBitsFromValue(stackBits, int.parse(address), value);
//             } catch (e) { print("Stack Parse Error: $e"); }
//           });
//
//           // --- THE FIX ---
//           // Use the getter which handles 'StackPointer' vs 'stackPointer'
//           int apiSP = res.stackPointer;
//
//           if (apiSP != null) {
//             // Convert API address into reversed UI row position
//             stackPointer = apiSP;
//             print("STACK POINTER: $stackPointer");
//           } else {
//             stackPointer = -1;
//           }
//         }
//       }
//     } catch (e) {
//       print("General Initialization Error: $e");
//     } finally {
//       if (mounted) setState(() => isLoading = false);
//     }
//   }
//
//   // void syncExecutionData(ExecutionResponse response) {
//   //   setState(() {
//   //     Constants.latestExecutionResult = response;
//   //
//   //     // 1. Map Instructions (Code Segment)
//   //     final instructions = response.instructionDetails;
//   //     if (instructions != null && instructions.isNotEmpty) {
//   //       for (int i = 0; i < instructions.length; i++) {
//   //         if (i >= 50) break;
//   //
//   //         // Use the actual property from your model (binaryFormat)
//   //         String binary = instructions[i].binaryFormat.replaceAll(" ", "");
//   //         binary = binary.padLeft(16, '0');
//   //
//   //         for (int bitIdx = 0; bitIdx < 16; bitIdx++) {
//   //           int globalBitIndex = (i * 16) + bitIdx;
//   //           if (globalBitIndex < memoryBits.length) {
//   //             // Using tryParse is safer just in case a non-binary char sneaks in
//   //             memoryBits[globalBitIndex] = int.tryParse(binary[bitIdx]) ?? 0;
//   //           }
//   //         }
//   //       }
//   //     }
//   //
//   //     // 2. Map Data Memory (Address 50+)
//   //     response.memorySummary.forEach((address, value) {
//   //       // Use int.tryParse to prevent crashes if 'address' isn't a clean number string
//   //       int? addr = int.tryParse(address);
//   //       if (addr != null && addr >= 100) {
//   //         _updateBitsFromValue(memoryBits, addr, value);
//   //       }
//   //     });
//   //
//   //     // 3. Map Stack Memory
//   //     response.stackSummary.forEach((address, value) {
//   //       int? addr = int.tryParse(address);
//   //       if (addr != null) {
//   //         _updateBitsFromValue(stackBits, addr, value);
//   //         stackPointer = addr;
//   //       }
//   //     });
//   //   });
//   // }
//
//   void syncExecutionData(ExecutionResponse response) {
//     setState(() {
//       Constants.latestExecutionResult = response;
//
//       // 1. Map Instructions
//       final instructions = response.instructionDetails;
//       if (instructions.isNotEmpty) {
//         for (int i = 0; i < instructions.length; i++) {
//           if (i >= 50) break;
//           String binary = instructions[i].binaryFormat.replaceAll(" ", "").padLeft(16, '0');
//           for (int bitIdx = 0; bitIdx < 16; bitIdx++) {
//             int globalBitIndex = (i * 16) + bitIdx;
//             if (globalBitIndex < memoryBits.length) {
//               // Instructions are usually written MSB first in strings,
//               // so we parse the string character directly.
//               memoryBits[globalBitIndex] = int.tryParse(binary[bitIdx]) ?? 0;
//             }
//           }
//         }
//       }
//
//       // 2. Map Data Memory (Address 100+)
//       response.memorySummary.forEach((address, value) {
//         int? addr = int.tryParse(address);
//         if (addr != null && addr >= 100) {
//           _updateBitsFromValue(memoryBits, addr, value);
//         }
//       });
//
//       // 3. Map Stack Memory
//       stackBits = List.filled(stackSizeInBytes * 8, 0);
//       response.stackSummary.forEach((address, value) {
//         int? addr = int.tryParse(address);
//         if (addr != null) {
//           _updateBitsFromValue(stackBits, addr, value);
//         }
//       });
//
//       // 4. Pointer Logic
//       dynamic rawSP = response.data?['StackPointer'] ?? response.data?['stackPointer'];
//       int? apiSP = (rawSP != null) ? int.tryParse(rawSP.toString()) : null;
//
//       if (apiSP != null) {
//         stackPointer = apiSP;
//       } else {
//         stackPointer = -1;
//       }
//     });
//   }
//
// // // Helper to update our bit list when the API gives us a byte value
// //   void _updateBitsFromValue(List<int> bitList, int address, int value) {
// //     String binary = value.toRadixString(2).padLeft(8, '0');
// //     for (int i = 0; i < 8; i++) {
// //       bitList[(address * 8) + i] = int.parse(binary[i]);
// //     }
// //   }
//
//   void updateMemoryByte(int address, int byteValue) {
//     // Converts an integer (like 255) into 8 bits and updates the list
//     String binaryString = byteValue.toRadixString(2).padLeft(8, '0');
//     for (int i = 0; i < 8; i++) {
//       setState(() {
//         memoryBits[(address * 8) + i] = int.parse(binaryString[i]);
//       });
//     }
//   }
//
//   // Helper: Consistent way to push an integer (0-255) into our bit list
//   void _updateBitsFromValue(List<int> bitList, int address, int value) {
//     int startIndex = address * 8;
//     if (startIndex + 7 >= bitList.length) return;
//
//     for (int i = 0; i < 8; i++) {
//       // Extracts bits from Least Significant (LSB) to Most Significant (MSB)
//       bitList[startIndex + i] = (value >> i) & 1;
//     }
//   }
//
// // Helper: Consistent way to read bits back into an integer (for UI display)
//   int _getRawDecimalValue(int byteIndex, List<int> dataSource) {
//     int startIndex = byteIndex * 8;
//     if (startIndex + 7 >= dataSource.length) return 0;
//
//     int val = 0;
//     for (int i = 0; i < 8; i++) {
//       if (dataSource[startIndex + i] == 1) {
//         // Must match the (>> i) logic used in the update method
//         val += (1 << i);
//       }
//     }
//     return val;
//   }
//
//   void pushValue() {
//     setState(() {
//       if (stackPointer > 0) {
//         stackPointer--; // Move pointer up
//       }
//     });
//   }
//
//   void popValue() {
//     setState(() {
//       if (stackPointer < stackSizeInBytes - 1) {
//         stackPointer++; // Move pointer down
//       }
//     });
//   }
//
//
//   // --- FIX 2: Performance-First Build Method ---
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: const Color(0xFFF8FAFC),
//       appBar: PreferredSize(
//         preferredSize: const Size.fromHeight(70),
//         child: appHeader(onBack: () => Navigator.pop(context)),
//       ),
//       // CustomScrollView allows Slivers, which are MUCH faster for large lists
//       body: CustomScrollView(
//         slivers: [
//           // Title & Header Section
//           SliverToBoxAdapter(
//             child: Padding(
//               padding: const EdgeInsets.all(16.0),
//               child: // Inside CustomScrollView -> SliverToBoxAdapter -> Column
//               Row(
//                 mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                 children: [
//                   const Text('   Memory Values', style: TextStyle(fontSize: 18, color: Color(0xFF1E3A8A))),
//                   Row(
//                     children: [
//                       ActionChip(
//                         backgroundColor: const Color(0xFF1E3A8A).withOpacity(0.1),
//                         label: Text(cellsPerRow == 8 ? "8 Bits" : "4 Bits",
//                             style: const TextStyle(fontSize: 11, color: Color(0xFF1E3A8A))),
//                         onPressed: () => setState(() => cellsPerRow = (cellsPerRow == 8 ? 4 : 8)),
//                       ),
//                     ],
//                   ),
//                 ],
//               ),
//             ),
//           ),
//
//           // Memory List - Efficiently rendered
//           if (isLoading)
//             const SliverToBoxAdapter(child: Center(child: CircularProgressIndicator()))
//           else
//             SliverPadding(
//               padding: const EdgeInsets.symmetric(horizontal: 12),
//               sliver: SliverList(
//                 delegate: SliverChildBuilderDelegate(
//                       (context, index) {
//                     bool isCodeSegment = index < codeSegmentLimit;
//
//                     return Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         // --- ADD THIS: Label for the very start of memory ---
//                         if (index == 0)
//                           _buildSegmentHeader("CODE SEGMENT (Instructions 0-99)", Colors.blue.withOpacity(0.05)),
//
//                         // Visual Divider at the boundary (Address 100)
//                         if (index == codeSegmentLimit)
//                           _buildSegmentHeader("DATA SEGMENT (Address $codeSegmentLimit+)", Colors.grey.withOpacity(0.1)),
//
//                         Padding(
//                           padding: const EdgeInsets.symmetric(vertical: 2, horizontal: 12),
//                           child: _getMemoryBlocks(index, memoryBits, isCodeSegment),
//                         ),
//                       ],
//                     );
//                   },
//                   childCount: memorySizeInBytes,
//                 ),
//               ),
//             ),
//
//           // Stack Section
//           SliverToBoxAdapter(
//             child: Padding(
//               padding: const EdgeInsets.fromLTRB(16, 30, 16, 10),
//               child: const Text('   Stack Values', style: TextStyle(fontSize: 18, color: Color(0xFF1E3A8A))),
//             ),
//           ),
//
//           // Stack Visualization
//           SliverToBoxAdapter(
//             child: Padding(
//               padding: const EdgeInsets.only(bottom: 40), // Space for nav bar
//               child: _buildStackVisualization(),
//             ),
//           ),
//         ],
//       ),
//       bottomNavigationBar: appBottomNavBar(context: context, activeScreen: "memory"),
//     );
//   }
//
//   // Helper method to keep your build method clean:
//   Widget _buildSegmentHeader(String text, Color bgColor) {
//     return Container(
//       margin: const EdgeInsets.symmetric(vertical: 8),
//       padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
//       color: bgColor,
//       width: double.infinity,
//       child: Text(
//         "--- $text ---",
//         style: const TextStyle(
//             fontSize: 12,
//             fontWeight: FontWeight.bold,
//             color: Color(0xFF1E3A8A),
//             letterSpacing: 1.1
//         ),
//       ),
//     );
//   }
//
//   Widget _getMemoryBlocks(int index, List<int> dataSource, bool isCodeSegment) {
//     bool shouldShowBinaryFormat = showInstructions && isCodeSegment;
//     Color primaryBlue = const Color(0xFF1E3A8A);
//     const double cellSize = 16.0;
//
//     // FIX: If we are in 4-bit mode, this block represents TWO addresses.
//     // We multiply the incoming index by 2 so the addresses go: 0&1, 2&3, 4&5...
//     int firstAddress = (cellsPerRow == 4) ? index * 2 : index;
//     int secondAddress = firstAddress + 1;
//
//     return Padding(
//       padding: const EdgeInsets.symmetric(vertical: 8),
//       child: Column(
//         children: [
//           // Address Row 1 (Always shown)
//           _buildAddressRow(
//             address: firstAddress,
//             dataSource: dataSource,
//             isCodeSegment: isCodeSegment,
//             shouldShowBinaryFormat: shouldShowBinaryFormat,
//             cellSize: cellSize,
//             primaryBlue: primaryBlue,
//             // If in 8-bit mode, draw 8 bits. If in 4-bit mode, draw 4.
//             bitsToGenerate: cellsPerRow,
//             bitOffset: 0,
//           ),
//
//           // Address Row 2 (Only shown in 4-bit mode)
//           if (cellsPerRow == 4) ...[
//             const SizedBox(height: 8),
//             _buildAddressRow(
//               address: secondAddress,
//               dataSource: dataSource,
//               isCodeSegment: isCodeSegment,
//               shouldShowBinaryFormat: shouldShowBinaryFormat,
//               cellSize: cellSize,
//               primaryBlue: primaryBlue,
//               bitsToGenerate: 4,
//               bitOffset: 4, // Next nibble for binary instructions
//             ),
//           ],
//         ],
//       ),
//     );
//   }
//
//   Widget _buildAddressRow({
//     required int address,
//     required List<int> dataSource,
//     required bool isCodeSegment,
//     required bool shouldShowBinaryFormat,
//     required double cellSize,
//     required Color primaryBlue,
//     required int bitsToGenerate,
//     required int bitOffset,
//   }) {
//     return Row(
//       children: [
//         SizedBox(
//           width: 55,
//           child: Text(
//             "0x${address.toRadixString(16).padLeft(2, '0').toUpperCase()}",
//             style: TextStyle(
//               fontSize: 13,
//               fontFamily: 'monospace',
//               color: isCodeSegment ? primaryBlue : Colors.grey.shade600,
//               fontWeight: isCodeSegment ? FontWeight.bold : FontWeight.w500,
//             ),
//           ),
//         ),
//         const SizedBox(width: 12),
//         Expanded(
//           child: Row(
//             mainAxisAlignment: MainAxisAlignment.spaceBetween,
//             children: List.generate(bitsToGenerate, (bitIndex) {
//               return _buildBitCircle(address, bitIndex, dataSource, shouldShowBinaryFormat, cellSize, primaryBlue, bitOffset);
//             }),
//           ),
//         ),
//         const SizedBox(width: 4),
//       ],
//     );
//   }
//
//   Widget _buildBitCircle(int address, int bitIndex, List<int> dataSource, bool shouldShowBinaryFormat, double size, Color color, int bitOffset) {
//     String bitValue = "0";
//
//     // The first 50-100 bytes are typically reserved for the "Code Segment"
//     bool isInsideInstructionZone = address < codeSegmentLimit;
//
//     // 1. INSTRUCTION MAPPING LOGIC
//     if (isInsideInstructionZone && shouldShowBinaryFormat && Constants.latestExecutionResult != null) {
//       var details = Constants.latestExecutionResult!.instructionDetails;
//
//       // Calculate the global bit position in memory based on the current address and bit index
//       int bitsPerRow = (cellsPerRow == 4) ? 4 : 8;
//       int globalBitPosition = (address * bitsPerRow) + bitIndex;
//
//       // Since instructions are 16 bits, we find which instruction object this bit belongs to
//       int instructionIndex = globalBitPosition ~/ 16;
//       int bitWithinInstruction = globalBitPosition % 16;
//
//       if (instructionIndex < details.length) {
//         // Get the binary string and pad to 16 bits (handles your 11-bit custom opcodes)
//         String binary = details[instructionIndex].binaryFormat.replaceAll(" ", "").padLeft(16, '0');
//
//         if (bitWithinInstruction < binary.length) {
//           bitValue = binary[bitWithinInstruction];
//         }
//       }
//     }
//     // 2. DATA SEGMENT / NON-INSTRUCTION VIEW
//     else {
//       int bitsPerAddr = (cellsPerRow == 4) ? 4 : 8;
//       int globalBitIndex = (address * bitsPerAddr) + bitIndex;
//
//       if (globalBitIndex < dataSource.length) {
//         bitValue = dataSource[globalBitIndex].toString();
//       }
//     }
//
//     bool isFilled = bitValue == "1";
//
//     // Visual representation (Read-Only)
//     return Container(
//       height: size,
//       width: size,
//       decoration: BoxDecoration(
//         shape: BoxShape.circle,
//         color: isFilled ? color : Colors.white,
//         border: Border.all(
//           color: isFilled ? color : color.withOpacity(0.3),
//           width: 1.5,
//         ),
//       ),
//     );
//   }
//
//   Widget _buildStackVisualization() {
//     if (isLoading) return const Center(child: CircularProgressIndicator());
//
//     return Card(
//       elevation: 3,
//       margin: const EdgeInsets.symmetric(horizontal: 16),
//       color: const Color(0xFFEFF6FF),
//       child: Padding(
//         padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
//         child: ListView.builder(
//           shrinkWrap: true,
//           physics: const NeverScrollableScrollPhysics(),
//           itemCount: stackSizeInBytes,
//           itemBuilder: (context, index) {
//             // Inside _buildStackVisualization -> itemBuilder
//             int currentAddr = (stackSizeInBytes - 1) - index;
//             int decimalValue = _getRawDecimalValue(currentAddr, stackBits);
//
//             bool isTop = currentAddr == stackPointer;
// // Only show data if API actually returned something for this address
//             bool inSummary =
//                 Constants.latestExecutionResult?.stackSummary
//                     .containsKey(currentAddr.toString()) ??
//                     false;
//
//             // bool hasData = inSummary;
//             bool hasData = currentAddr <= stackPointer;
//             return Padding(
//               padding: const EdgeInsets.only(bottom: 6.0),
//               child: Row(
//                 mainAxisAlignment: MainAxisAlignment.center,
//                 children: [
//                   Text(
//                     '${currentAddr.toString().padLeft(2, '0')} ',
//                     style: const TextStyle(fontFamily: 'monospace', color: Colors.grey),
//                   ),
//                   Container(
//                     width: 160,
//                     height: 35,
//                     alignment: Alignment.center,
//                     decoration: BoxDecoration(
//                       color: isTop ? Colors.white : Colors.white.withOpacity(0.6),
//                       border: Border.all(
//                         color: isTop ? const Color(0xFF1E3A8A) : Colors.blueGrey.withOpacity(0.2),
//                         width: isTop ? 2 : 1,
//                       ),
//                       borderRadius: BorderRadius.circular(4),
//                     ),
//                     child: Text(
//                       // Use decimalValue directly if we are within the pointer range
//                       hasData ? decimalValue.toString() : "",
//                       style: TextStyle(
//                         fontWeight: FontWeight.bold,
//                         color: isTop ? const Color(0xFF1E3A8A) : Colors.black87,
//                       ),
//                     ),
//                   ),
//                   SizedBox(
//                     width: 80,
//                     child: isTop
//                         ? const Row(
//                       children: [
//                         Icon(
//                           Icons.arrow_back,
//                           size: 18,
//                           color: Color(0xFF1E3A8A),
//                         ),
//                         SizedBox(width: 4),
//                         Text(
//                           "SP",
//                           style: TextStyle(
//                             fontWeight: FontWeight.bold,
//                             fontSize: 13,
//                             color: Color(0xFF1E3A8A),
//                           ),
//                         ),
//                       ],
//                     )
//                         : const SizedBox(),
//                   ),
//                 ],
//               ),
//             );
//           },
//         ),
//       ),
//     );
//   }
// }
//
// int _getRawDecimalValue(int byteIndex, List<int> dataSource) {
//   int startIndex = byteIndex * 8;
//   if (startIndex + 7 >= dataSource.length) return 0;
//
//   int val = 0;
//   for (int i = 0; i < 8; i++) {
//     if (dataSource[startIndex + i] == 1) {
//       // Use the same direction as the mapper (1 << i)
//       val += (1 << i);
//     }
//   }
//   return val;
// }