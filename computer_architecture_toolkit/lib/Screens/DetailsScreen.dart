import 'package:flutter/material.dart';
import '../models/ArchitectureDetailsDTO.dart';
import '../services/ApiService.dart';
import '../shared/Styles.dart';

class DetailsScreen extends StatefulWidget {
  final int selectedArchId;
  final Function(String)? onNavigate;

  const DetailsScreen({super.key, this.onNavigate, required this.selectedArchId});

  @override
  State<DetailsScreen> createState() => _DetailsScreenState();
}

class _DetailsScreenState extends State<DetailsScreen> {
  ArchitectureDetailsDTO? architectureDetails;
  bool _isLoading = true;
  final api = ApiService();

  // Instructions that typically do not affect flags
  final List<String> noFlagInstructions = ["MOV", "MOVE", "SET", "LOAD", "STORE", "PUSH", "POP", "JMP", "RET"];

  @override
  void initState() {
    super.initState();
    _fetchArchitectureDetails();
  }

  // --- Logic Helpers ---

  String getAffectedFlags(dynamic inst) {
    if (noFlagInstructions.contains(inst.Mnemonics.toUpperCase())) {
      return "NULL";
    }
    return "Zero, Carry, Sign, Overflow";
  }

  void _fetchArchitectureDetails() async {
    setState(() => _isLoading = true);
    try {
      final details = await api.getArchitectureDetails(widget.selectedArchId);
      if (mounted) {
        setState(() {
          architectureDetails = details;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }



  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (architectureDetails == null) return const Scaffold(body: Center(child: Text("Error loading data")));

    final arch = architectureDetails!.architecture;
    final registers = architectureDetails!.registers ?? [];
    final instructions = architectureDetails!.instructions ?? [];
    final modes = architectureDetails!.addressingModes ?? [];

    return Scaffold(
      backgroundColor: const Color(0xFFF1F5F9),
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(70),
        child: appHeader(onBack: () => Navigator.pop(context)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Text("Details", style: TextStyle(fontSize: 32, color: Color(0xFF1E3A8A), fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),

            _buildSectionCard("Architecture Specifications", [
              _buildMiniRow("Architecture ID", arch.ArchitectureID?.toString() ?? "-"),
              _buildMiniRow("Name", arch.Name),
              _buildMiniRow("Memory Size", "${arch.MemorySize} Words"),
              _buildMiniRow("Bus Size", "${arch.BusSize} Bits"),
              _buildMiniRow("Stack Size", "${arch.StackSize} Words"),
              _buildMiniRow("Total Registers", arch.NumberOfRegisters.toString()),
              _buildMiniRow("Total Instructions", arch.NumberOfInstructions.toString()),
            ]),

            // 2. Register File (Split into GP and Flags)
            _buildSectionCard("Register File", [
              // --- General Purpose Registers ---
              const Text("● GENERAL PURPOSE",
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF1E3A8A))),
              const SizedBox(height: 8),

              SizedBox(
                width: double.infinity, // Forces full card width
                child: _buildLegacyTable(
                  ["Name", "Code", "Size"],
                  registers
                      .where((r) => r.FlagStatus == false)
                      .map((r) => [
                    r.Name,
                    r.RegisterCode ?? "N/A",
                    "${r.RegisterSize} bits"
                  ])
                      .toList(),
                ),
              ),

              const SizedBox(height: 20),

              // --- Flag Registers ---
              // const Text("● FLAG REGISTERS",
              //     style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF1E3A8A))),
              // const SizedBox(height: 8),
              //
              // SizedBox(
              //   width: double.infinity, // Forces full card width
              //   child: _buildLegacyTable(
              //     ["Name", "Action"],
              //     registers
              //         .where((r) => r.FlagStatus == true)
              //         .map((r) => [
              //       r.Name,
              //       r.Action ?? "N/A"
              //     ])
              //         .toList(),
              //   ),
              // ),
              // --- Flag Registers ---
              const SizedBox(height: 12),

              // --- Flag Registers (Pure Hardcoded for UI Display) ---
              const Text("● FLAG REGISTERS",
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF1E3A8A))),
              const SizedBox(height: 8),

              SizedBox(
                width: double.infinity,
                child: _buildLegacyTable(
                  ["Name", "Action Logic"],
                  [
                    ["Zero (Z)", "result == 0"],
                    ["Carry (C)", "result > max_unsigned"],
                    ["Sign (S)", "result < 0  ||  (result & 0x8000) != 0"],
                    ["Overflow (V)", "((a > 0 && b > 0 && result < 0) || (a < 0 && b < 0 && result > 0))"],
                  ],
                ),
              ),
            ]),
            // Inside the Column children...

            const Align(
              alignment: Alignment.centerLeft,
              child: Text("Instruction Set", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1E3A8A))),
            ),
            const SizedBox(height: 10),

            _buildSectionCard("Available Instructions", [
              _buildInstructionTable(instructions),
            ]),

            // Inside your build method for Register/Addressing sections:
            _buildSectionCard("Addressing Modes", [
              SizedBox(
                width: double.infinity, // This forces the table to span the full card
                child: _buildLegacyTable(
                  ["Name", "Code", "Symbol"],
                  modes.map((m) => [m.AddressingModeName, m.AddressingModeCode, m.AddressingModeSymbol]).toList(),
                ),
              ),
            ]),          ],
        ),
      ),
      bottomNavigationBar: appBottomNavBar(context: context, activeScreen: "dashboard"),
    );
  }

  Widget _buildSectionCard(String title, List<Widget> content) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      width: double.infinity,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF1E3A8A))),
        const SizedBox(height: 12),
        ...content,
      ],
      ),
    );
  }

  Widget _buildMiniRow(String label, String value) {
    return Container(
      decoration: const BoxDecoration(border: Border(top: BorderSide(color: Color(0xFFE2E8F0)))),
      child: Row(
        children: [
          Container(
            width: 140,
            padding: const EdgeInsets.all(9),
            color: const Color(0xFFF8FAFC),
            child: Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Color(0xFF1E3A8A))),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(9),
              child: Text(value, style: const TextStyle(fontSize: 11, color: Color(0xFF334155))),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLegacyTable(List<String> headers, List<List<String>> rows) {
    return Table(
      // We use Intrinsic for the content, but we'll force the Table container
      // to stretch in the sections where we want full width.
      defaultColumnWidth: const IntrinsicColumnWidth(),
      border: TableBorder.all(color: Colors.grey.shade300),
      children: [
        TableRow(
          decoration: BoxDecoration(color: Colors.grey.shade200),
          children: headers.map((h) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Text(
              h,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: Color(0xFF1E3A8A)),
              softWrap: false, // Important: prevents squishing
            ),
          )).toList(),
        ),
        ...rows.map((row) => TableRow(
          children: row.map((cell) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Text(
              cell,
              style: const TextStyle(fontSize: 11, color: Color(0xFF334155)),
              softWrap: false, // Important: prevents squishing
            ),
          )).toList(),
        )),
      ],
    );
  }

  Widget _buildInstructionTable(List<dynamic> instructions) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Container(
            // Ensures the table is at least the width of the card
            constraints: BoxConstraints(minWidth: MediaQuery.of(context).size.width - 56),
            child: _buildLegacyTable(
              [
                // "ID",
                "Mnemonic", "Opcode", "Action","Op 1",
                "Op 2", "Op 3", "Total Ops", "Dest Op", "Flags"
              ],
              instructions.map<List<String>>((inst) {
                return [
                  // inst.InstructionID.toString(),
                  inst.Mnemonics?.toString() ?? "N/A",
                  inst.Opcode?.toString() ?? "N/A",
                  inst.Action?.toString() ?? "N/A",
                  // inst.InstructionFormat?.toString() ?? "-",
                  inst.Operand1?.toString() ?? "-",
                  inst.Operand2?.toString() ?? "-",
                  inst.Operand3?.toString() ?? "-",
                  inst.NumberOfOperands?.toString() ?? "0",
                  inst.DestinationOperand?.toString() ?? "0",
                  getAffectedFlags(inst),
                ];
              }).toList(),
            ),
          ),
        ),
        const Padding(
          padding: EdgeInsets.only(top: 8),
          child: Text("← Swipe horizontally to see all fields →",
              style: TextStyle(fontSize: 10, color: Colors.grey, fontStyle: FontStyle.italic)),
        ),
      ],
    );
  }
}

