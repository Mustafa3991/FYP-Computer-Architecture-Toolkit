import 'dart:async';
import 'package:flutter/material.dart';
import '../Shared/Styles.dart';
import '../utils/cycle_animation_trace_utils.dart';

class CycleAnimationScreen extends StatefulWidget {
  final List<Cycle> cycleTrace;
  final String architectureName;

  const CycleAnimationScreen({
    Key? key,
    required this.cycleTrace,
    this.architectureName = "Architecture",
  }) : super(key: key);

  @override
  _CycleAnimationScreenState createState() => _CycleAnimationScreenState();
}

class _CycleAnimationScreenState extends State<CycleAnimationScreen> {
  int _currentIndex = 0;
  bool _isPlaying = true;
  Duration _animationSpeed = const Duration(milliseconds: 1000);
  Timer? _timer;
  final ScrollController _timelineController = ScrollController();

  @override
  void initState() {
    super.initState();
    if (widget.cycleTrace.isNotEmpty) {
      _startAnimation();
    }
  }

  void _startAnimation() {
    _timer?.cancel();
    _timer = Timer.periodic(_animationSpeed, (timer) {
      if (_isPlaying) {
        if (_currentIndex < widget.cycleTrace.length - 1) {
          setState(() {
            _currentIndex++;
          });
          _scrollToCurrent();
        } else {
          setState(() => _isPlaying = false);
          _timer?.cancel();
        }
      }
    });
  }

  void _scrollToCurrent() {
    if (!_timelineController.hasClients) return;

    // 1. Each item width is 60.0
    double itemWidth = 60.0;

    // 2. Calculate the raw position of the current item
    // 16.0 is the horizontal padding of the ListView
    double itemPosition = (_currentIndex * itemWidth) + 16.0;

    // 3. Calculate the offset to center the item
    double screenWidth = MediaQuery.of(context).size.width;
    double centerOffset = (screenWidth / 2) - (itemWidth / 2);

    // 4. Final target position
    double targetScroll = itemPosition - centerOffset;

    // 5. Clamp the value so we don't scroll into empty space
    double maxScroll = _timelineController.position.maxScrollExtent;
    double minScroll = _timelineController.position.minScrollExtent;
    targetScroll = targetScroll.clamp(minScroll, maxScroll);

    _timelineController.animateTo(
      targetScroll,
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOutCubic, // Use easeOutCubic for a smooth, natural finish
    );
  }

  Color _getStageColor(String stage) {
    switch (stage) {
      case "Fetch": return Colors.blue.shade700;
      case "Decode": return Colors.purple.shade700;
      case "Execute": return Colors.green.shade700;
      default: return Colors.blue;
    }
  }


  @override
  Widget build(BuildContext context) {
    if (widget.cycleTrace.isEmpty) {
      return const Scaffold(body: Center(child: Text("No Trace Available")));
    }

    final currentCycle = widget.cycleTrace[_currentIndex];
    final stageColor = _getStageColor(currentCycle.stage);
    final progressPercent = (_currentIndex + 1) / widget.cycleTrace.length;

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(70),
        child: appHeader(
          onBack: () => Navigator.pop(context), // optional
        ),
      ),
      body: SingleChildScrollView( // Changed to ScrollView to fit all sections
        child: Column(
          children: [
            // 1. Summary Row
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Row(
                children: [
                  _buildSummaryCard("Total", "${widget.cycleTrace.length}"),
                  const SizedBox(width: 8),
                  _buildSummaryCard("Current", currentCycle.tState),
                  const SizedBox(width: 8),
                  _buildSummaryCard("Status", _currentIndex == widget.cycleTrace.length - 1 ? "Done" : "Run"),
                ],
              ),
            ),

            // 2. Main Animation Card
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey.shade300),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          SizedBox(
                            width: 80,
                            height: 80,
                            child: CircularProgressIndicator(
                              value: progressPercent,
                              strokeWidth: 8,
                              color: stageColor,
                              backgroundColor: Colors.grey[200],
                            ),
                          ),
                          Text(currentCycle.tState,
                              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: stageColor)),
                        ],
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(color: stageColor.withOpacity(0.1), borderRadius: BorderRadius.circular(4)),
                              child: Text(currentCycle.stage.toUpperCase(),
                                  style: TextStyle(color: stageColor, fontWeight: FontWeight.bold, fontSize: 12)),
                            ),
                            const SizedBox(height: 4),
                            const Text("Instruction", style: TextStyle(color: Colors.grey, fontSize: 12, fontWeight: FontWeight.bold)),
                            Text(currentCycle.instruction,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                overflow: TextOverflow.ellipsis),
                          ],
                        ),
                      )
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                        color: const Color(0xFFF8FBFF),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: stageColor.withOpacity(0.3))
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text("Micro Operation", style: TextStyle(color: Colors.grey, fontSize: 10, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 2),
                        Text(currentCycle.microOperation,
                            style: TextStyle(color: stageColor, fontWeight: FontWeight.bold, fontSize: 14)),
                      ],
                    ),
                  )
                ],
              ),
            ),

            // 3. Playback Controls
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 4),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade200)),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    IconButton(onPressed: _currentIndex > 0 ? () => setState(() => _currentIndex--) : null, icon: const Icon(Icons.chevron_left)),
                    ElevatedButton.icon(
                      onPressed: () => setState(() {
                        if (_currentIndex == widget.cycleTrace.length - 1) _currentIndex = 0;
                        _isPlaying = !_isPlaying;
                        if (_isPlaying) _startAnimation();
                      }),
                      icon: Icon(_isPlaying ? Icons.pause : Icons.play_arrow, color: Colors.white,),
                      label: Text(_isPlaying ? "Pause" : (_currentIndex == widget.cycleTrace.length - 1 ? "Restart" : "Play"), style: TextStyle(color: Colors.white),),
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF0D47A1)),
                    ),
                    IconButton(onPressed: _currentIndex < widget.cycleTrace.length - 1 ? () => setState(() => _currentIndex++) : null, icon: const Icon(Icons.chevron_right)),
                  ],
                ),
              ),
            ),

            // 4. Timeline
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Align(alignment: Alignment.centerLeft, child: Text("Timeline", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey))),
            ),
            SizedBox(
              height: 90,
              child: ListView.builder(
                controller: _timelineController,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                scrollDirection: Axis.horizontal,
                itemCount: widget.cycleTrace.length,
                itemBuilder: (context, index) {
                  bool active = index == _currentIndex;
                  bool done = index <= _currentIndex;
                  return GestureDetector(
                    onTap: () => setState(() {
                      _currentIndex = index;
                      _isPlaying = false;
                    }),
                    child: SizedBox(
                      width: 60,
                      child: Column(
                        children: [
                          CircleAvatar(
                            radius: active ? 18 : 14,
                            backgroundColor: active ? Colors.blue[900] : (done ? _getStageColor(widget.cycleTrace[index].stage) : Colors.grey[300]),
                            child: active ? const Icon(Icons.play_arrow, size: 16, color: Colors.white) :
                            (done ? const Icon(Icons.check, size: 14, color: Colors.white) :
                            Text(widget.cycleTrace[index].tState.substring(1), style: const TextStyle(color: Colors.white, fontSize: 10))),
                          ),
                          const SizedBox(height: 4),
                          Text(widget.cycleTrace[index].tState, style: TextStyle(fontSize: 10, fontWeight: active ? FontWeight.bold : FontWeight.normal)),
                          Text(widget.cycleTrace[index].stage, style: const TextStyle(fontSize: 9, color: Colors.grey)),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),

            // 5. Registers Section
            _buildRegistersSection(currentCycle),

            // 6. Flags Section
            _buildFlagsSection(currentCycle),

            // 7. Memory Section
            _buildMemorySection(currentCycle),

            // 8. Help Box
            _buildHelpBox(),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

// Helper for Registers Section (similar to Flags but for general registers)
  Widget _buildRegistersSection(Cycle currentCycle) {
    // We sort the keys alphabetically so the registers don't jump around during animation
    final sortedKeys = currentCycle.registers.keys.toList()..sort();

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey.shade200)
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.developer_board, color: Colors.blue.shade900, size: 20),
              const SizedBox(width: 8),
              const Text("General Purpose Registers",
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ],
          ),
          const SizedBox(height: 12),
          // GridView handles any number of registers dynamically
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3, // 3 registers per row
              childAspectRatio: 2.2,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
            ),
            itemCount: sortedKeys.length,
            itemBuilder: (context, index) {
              final key = sortedKeys[index];
              final value = currentCycle.registers[key];
              // Highlight only if this specific register was updated in this cycle
              final isChanged = currentCycle.changedRegisters.contains(key);

              return AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                decoration: BoxDecoration(
                  color: isChanged ? Colors.blue.shade50 : Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isChanged ? Colors.blue.shade400 : Colors.grey.shade200,
                    width: isChanged ? 2 : 1,
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(key,
                        style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: isChanged ? Colors.blue.shade800 : Colors.grey.shade600
                        )),
                    Text(
                      "$value", // Direct integer display
                      style: TextStyle(
                        fontSize: 15, // Slightly larger for readability
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.bold,
                        color: isChanged ? Colors.blue.shade900 : Colors.black87,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard(String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.grey.shade200)),
        child: Column(
          children: [
            Text(label, style: const TextStyle(color: Colors.grey, fontSize: 10, fontWeight: FontWeight.bold)),
            Text(value, style: const TextStyle(color: Color(0xFF0D47A1), fontSize: 18, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  // Widget _buildFlagsSection(Cycle currentCycle) {
  //   // Define your preferred display order here
  //   final preferredOrder = ["Zero", "Carry", "Sign", "Overflow"];
  //
  //   return Container(
  //     margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
  //     padding: const EdgeInsets.all(16),
  //     decoration: BoxDecoration(
  //       color: Colors.white,
  //       borderRadius: BorderRadius.circular(12),
  //       border: Border.all(color: Colors.grey.shade200),
  //     ),
  //     child: Column(
  //       crossAxisAlignment: CrossAxisAlignment.start,
  //       children: [
  //         Row(
  //           children: [
  //             Icon(Icons.flag, color: Colors.purple.shade900, size: 20),
  //             const SizedBox(width: 8),
  //             const Text("Flag Registers", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
  //           ],
  //         ),
  //         const SizedBox(height: 12),
  //         GridView.count( // Changed to GridView.count for fixed order
  //           shrinkWrap: true,
  //           physics: const NeverScrollableScrollPhysics(),
  //           crossAxisCount: 2,
  //           childAspectRatio: 1.4,
  //           crossAxisSpacing: 10,
  //           mainAxisSpacing: 10,
  //           children: preferredOrder.map((name) {
  //             // Pull value from cycle data, default to 0 if not found
  //             final value = currentCycle.flags[name] ?? 0;
  //             // Check if this specific flag was changed in this cycle
  //             final isChanged = currentCycle.changedFlags.any((f) => f.toLowerCase() == name.toLowerCase());
  //
  //             return Container(
  //               decoration: BoxDecoration(
  //                 color: isChanged ? const Color(0xFFF0FDF4) : const Color(0xFFFAF5FF),
  //                 borderRadius: BorderRadius.circular(8),
  //                 border: Border.all(
  //                   color: isChanged ? Colors.green.shade500 : Colors.purple.shade200,
  //                   width: 2,
  //                 ),
  //               ),
  //               child: Column(
  //                 mainAxisAlignment: MainAxisAlignment.center,
  //                 children: [
  //                   Text(name.toUpperCase(),
  //                       style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold,
  //                           color: isChanged ? Colors.green.shade700 : Colors.purple.shade700)),
  //                   Text("$value",
  //                       style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold,
  //                           color: value == 1 ? Colors.green.shade600 : Colors.grey.shade500)),
  //                   Text(value == 1 ? "SET" : "CLEAR",
  //                       style: const TextStyle(fontSize: 9, color: Colors.grey, fontWeight: FontWeight.w500)),
  //                 ],
  //               ),
  //             );
  //           }).toList(),
  //         ),
  //       ],
  //     ),
  //   );
  // }

  Widget _buildFlagsSection(Cycle currentCycle) {
    final preferredOrder = ["Zero", "Carry", "Sign", "Overflow"];

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Flags", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Colors.grey)),
          const SizedBox(height: 10),
          Row(
            children: preferredOrder.map((name) {
              final value = currentCycle.flags[name] ?? 0;
              final isChanged = currentCycle.changedFlags.any((f) => f.toLowerCase() == name.toLowerCase());

              return Expanded(
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 2),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: isChanged ? Colors.green.shade50 : Colors.grey.shade50,
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: isChanged ? Colors.green.shade300 : Colors.grey.shade200,
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(name.substring(0, 1).toUpperCase(), // Just the Initial (Z, C, S, O)
                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey.shade700)),
                      Text("$value",
                          style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: value == 1 ? Colors.green.shade700 : Colors.black87)),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildMemorySection(Cycle currentCycle) {
    if (currentCycle.memory.isEmpty) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.storage, color: Colors.green, size: 20),
              SizedBox(width: 8),
              Text("Memory", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: currentCycle.memory.entries.map((entry) {
              // final isChanged = currentCycle.changedMemory.contains(entry.key);
              final isChanged = currentCycle.changedMemory.any((m) => m.toString() == entry.key.toString());
              return _buildValueCard("[${entry.key}]", entry.value.toString(), isChanged);
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildHelpBox() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFBFDBFE)),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("How to read this?", style: TextStyle(color: Color(0xFF1E3A8A), fontWeight: FontWeight.bold, fontSize: 13)),
          SizedBox(height: 4),
          Text(
            "Each T-state represents one clock cycle. Fetch loads instructions, Decode interprets them, and Execute performs the math. Flags show the CPU status (like if a result was Zero).",
            style: TextStyle(color: Color(0xFF4B5563), fontSize: 11, height: 1.4),
          ),
        ],
      ),
    );
  }

// Re-usable small card for Memory/Registers
  Widget _buildValueCard(String label, String value, bool isChanged) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isChanged ? const Color(0xFFF0FDF4) : Colors.white,
        border: Border.all(color: isChanged ? Colors.green : Colors.grey.shade200),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: isChanged ? Colors.green.shade700 : Colors.grey.shade600)),
          Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }


  @override
  void dispose() {
    _timer?.cancel();
    _timelineController.dispose();
    super.dispose();
  }
}