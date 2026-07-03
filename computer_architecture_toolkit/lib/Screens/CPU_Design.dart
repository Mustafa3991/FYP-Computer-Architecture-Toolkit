import 'package:computer_architecture_toolkit/Shared/Styles.dart';
import 'package:flutter/material.dart';
import '../models/Architecture.dart';
import 'RegisterDesign.dart';

class CPUDesignScreen extends StatefulWidget {
  final Function(String)? onNavigate;

  const CPUDesignScreen({super.key, this.onNavigate});

  @override
  State<CPUDesignScreen> createState() => _CPUDesignScreenState();
}

class _CPUDesignScreenState extends State<CPUDesignScreen> {
  String architectureName = "";
  final TextEditingController ArchController = TextEditingController();
  final TextEditingController MemoryController = TextEditingController();
  final TextEditingController BusController = TextEditingController();
  final TextEditingController stackSizeController = TextEditingController();
  final TextEditingController NoOfRegController = TextEditingController();
  final TextEditingController NoOfInsController = TextEditingController();

  void _moveToNextScreen() {
    // 1. List of all controllers to check for empty fields
    Map<String, TextEditingController> controllers = {
      "Architecture Name": ArchController,
      "Memory Size": MemoryController,
      "Bus Size": BusController,
      "Stack Size": stackSizeController,
      "No of Registers": NoOfRegController,
      "No of Instructions": NoOfInsController,
    };

    // 2. Validate all fields are filled
    for (var entry in controllers.entries) {
      if (entry.value.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Please fill in the ${entry.key}")),
        );
        return;
      }
    }

    // 3. Parse numerical values for specific checks
    int? memorySize = int.tryParse(MemoryController.text);
    int? busSize = int.tryParse(BusController.text);
    int? stackSize = int.tryParse(stackSizeController.text);
    int? numRegs = int.tryParse(NoOfRegController.text);
    int? numIns = int.tryParse(NoOfInsController.text);

    // 4. Memory Size Validation (Must be even)
    if (memorySize == null || memorySize <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Memory Size must be a valid positive number")),
      );
      return;
    }

    if (memorySize % 2 != 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Invalid Architecture: Memory size must be an even value.")),
      );
      return;
    }

    // 5. Build the object only after all checks pass
    final currentArchitecture = Architecture(
      Name: ArchController.text,
      MemorySize: memorySize,
      BusSize: busSize ?? 0,
      StackSize: stackSize ?? 0,
      NumberOfRegisters: numRegs ?? 0,
      NumberOfInstructions: numIns ?? 0,
    );

    print("Collected Architecture: ${currentArchitecture.toJson()}");

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => registerDesignScreen(
          initialData: currentArchitecture,
          selectedIndex: 2,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(70),
        child: appHeader(
          onBack: () => Navigator.pop(context), // optional
        ),
      ),

      body: SingleChildScrollView(
        child: Column(
          children: [
            Padding(padding: EdgeInsets.all(16),
              child: Card(
                color: Colors.white,
                elevation: 5,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [

                      Center(child: Text('CPU DESIGN', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1E3A8A), fontSize: 28),)),
                      SizedBox(height: 28,),

                      Text('Architecture Name',
                        textAlign: TextAlign.left,
                      ),
                      SizedBox(height: 8,),
                      TextFormField(
                        controller: ArchController,
                        decoration: appTextFieldDecoration(hint: 'Enter Architecture Name'),
                      ),
                      SizedBox(height: 12,),

                      Text('Memory Size'),
                      SizedBox(height: 8,),

                      TextFormField(
                        controller: MemoryController,
                        keyboardType: TextInputType.number,
                        decoration: appTextFieldDecoration(hint: 'Enter Memory Size'),
                      ),
                      SizedBox(height: 12,),

                      Text('Bus Size'),
                      SizedBox(height: 8,),

                      TextFormField(
                        controller: BusController,
                        decoration: appTextFieldDecoration(hint: 'Enter Bus Size'),
                      ),
                      SizedBox(height: 12,),

                      Text('Stack Size'),
                      SizedBox(height: 8,),

                      TextFormField(
                        controller: stackSizeController,
                        decoration: appTextFieldDecoration(hint: 'Enter Stack Size'),
                      ),
                      SizedBox(height: 12,),

                      Text('No of Registers'),
                      SizedBox(height: 8,),

                      TextFormField(
                        controller: NoOfRegController,
                        decoration: appTextFieldDecoration(hint: 'Enter No of Registers'),
                      ),
                      SizedBox(height: 12,),

                      Text('No of Instructions'),
                      SizedBox(height: 8,),

                      TextFormField(
                        controller: NoOfInsController,
                        decoration: appTextFieldDecoration(hint: 'Enter No of Instructions'),
                      ),
                      SizedBox(height: 24,),

                      GestureDetector(
                        onTap:_moveToNextScreen,
                        child: Container(
                          height: 45,
                          decoration: BoxDecoration(
                            color: Color(0xFF1E3A8A),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Center(child: Text('Next', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),)),
                        ),
                      ),
                      SizedBox(height: 18,),

                    ],
                  ),
                ),
              )
            )
          ],
        ),
      ),
      bottomNavigationBar: appBottomNavBar(context: context, activeScreen: 'cpu'),
    );
  }
}