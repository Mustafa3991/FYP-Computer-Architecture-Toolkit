import 'package:computer_architecture_toolkit/Screens/Update.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';
import '../Shared/Styles.dart';
import 'Comparison.dart';
import 'DetailsScreen.dart';
import 'Editor.dart';
import '../Services/ApiService.dart';
import '../models/Architecture.dart';
import 'LoginPageStateScreen.dart';

class Comparearchitecture extends StatefulWidget {
  // final String role;
  // final Function(String)? onNavigate;
  // final Function(int)? onSelectArchitecture;

  const Comparearchitecture({super.key,
    // this.onNavigate, this.onSelectArchitecture
    // , required this.role
  });

  @override
  State<Comparearchitecture> createState() => _DashboardScreenState();
}

// ---------------- State Class ----------------
class _DashboardScreenState extends State<Comparearchitecture> {
  // API data
  List<Architecture> _architectures = [];
  Set<int> _favoritedIds = {}; // Track user favorites independently

  // Dynamic filtering array and search controller
  List<Architecture> _filteredArchitectures = [];
  final TextEditingController _searchController = TextEditingController();

  bool _isLoading = true;
  final api = ApiService();

   int ArchID1 = 0;
   int ArchID2 = 0;




  @override
  void initState() {
    super.initState();
    // _saveRole(widget.role);
    _loadInitialData(); // Call unified entry point
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // --- COMBINED LAUNCH ENGINE ---
  void _loadInitialData() async {
    setState(() => _isLoading = true);

    await _fetchArchitectures();
    await _fetchUserFavorites(); // COMMENT OUT TO DISABLE INDEPENDENTLY
    _applyFavoriteSorting();    // COMMENT OUT TO DISABLE INDEPENDENTLY

    setState(() => _isLoading = false);
  }

  void _saveRole(String role) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user_role', role);
  }

  // Helper method to dynamically inspect keys used during your login sequence
  Future<int> _getValidUserId() async {
    final prefs = await SharedPreferences.getInstance();

    int id = prefs.getInt('user_id') ??
        prefs.getInt('userId') ??
        prefs.getInt('id') ??
        0;

    // --- PRESENTATION FALLBACK: If 0, force ID 1 so it works for the demo ---
    if (id == 0) {
      print("DEBUG WARNING: User ID not found in SharedPreferences. Using fallback ID: 1");
      return 1;
    }

    return id;
  }

  // --- UNTOUCHED ORIGINAL FETCH METHOD ---
  Future<void> _fetchArchitectures() async {
    try {
      final list = await api.getAllArchitectures();
      setState(() {
        _architectures = list;
        _filteredArchitectures = list;
      });
    } catch (e) {
      print("Error fetching architectures: $e");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // --- NEW INDEPENDENT METHODS (SAFE TO COMMENT OUT) ---
  Future<void> _fetchUserFavorites() async {
    try {
      int currentUserId = await _getValidUserId();

      if (currentUserId != 0) {
        List<int> favIds = await api.getUserFavoriteIds(currentUserId);
        setState(() {
          _favoritedIds = favIds.toSet();
        });
      } else {
        print("DEBUG WARNING: currentUserId returned 0. Verify your SharedPreferences login storage key.");
      }
    } catch (e) {
      print("Error fetching favorite IDs: $e");
    }
  }

  void _applyFavoriteSorting() {
    if (_architectures.isEmpty) return;

    setState(() {
      _architectures.sort((a, b) {
        bool aIsFav = _favoritedIds.contains(a.ArchitectureID);
        bool bIsFav = _favoritedIds.contains(b.ArchitectureID);

        if (aIsFav && !bIsFav) return -1;
        if (!aIsFav && bIsFav) return 1;
        return 0;
      });

      // Maintain user filters if search is active during sorting updates
      if (_searchController.text.trim().isNotEmpty) {
        _filterSearchResults(_searchController.text);
      } else {
        _filteredArchitectures = List.from(_architectures);
      }
    });
  }

  void _filterSearchResults(String query) {
    if (query.trim().isEmpty) {
      setState(() {
        _filteredArchitectures = List.from(_architectures);
      });
      return;
    }

    final cleanQuery = query.toLowerCase().trim();

    setState(() {
      _filteredArchitectures = _architectures.where((arch) {
        final matchName = arch.Name.toLowerCase().contains(cleanQuery);
        final matchBus = arch.BusSize.toString().contains(cleanQuery);
        final matchMemory = arch.MemorySize.toString().contains(cleanQuery);

        return matchName || matchBus || matchMemory;
      }).toList();
    });
  }


  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final architectures = _filteredArchitectures.map<Map<String, dynamic>>((arch) {
      return {
        "id": arch.ArchitectureID,
        "name": arch.Name,
        "memory": "${arch.MemorySize} Bytes",
        "bus": "${arch.BusSize} bits",
      };
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(70),
        child: appHeader(
          onBack: () {
            Navigator.pushAndRemoveUntil(
              context,
              MaterialPageRoute(builder: (context) => const LoginPage()),
                  (route) => false,
            );
          },
        ),
      ),

      body: Column(
        children: [
          // Container(
          //   padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          //   color: const Color(0xFFF8FAFC),
          //   child: TextFormField(
          //     controller: _searchController,
          //     onChanged: _filterSearchResults,
          //     decoration: appTextFieldDecoration(hint: 'Search by name, bus size, or memory...').copyWith(
          //       filled: true,
          //       fillColor: Colors.white,
          //       prefixIcon: const Icon(Icons.search, color: Color(0xFF1E3A8A), size: 20),
          //       suffixIcon: _searchController.text.isNotEmpty
          //           ? IconButton(
          //         icon: const Icon(Icons.clear, color: Colors.grey, size: 18),
          //         onPressed: () {
          //           setState(() {
          //             _searchController.clear();
          //           });
          //           _filterSearchResults('');
          //         },
          //       )
          //           : null,
          //     ),
          //   ),
          // ),

          // CONTENT LIST
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text(
                  "My Architectures",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1E3A8A),
                  ),
                ),
                const SizedBox(height: 4),

                const Text(
                  "Manage and explore your computer architecture designs",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    color: Colors.grey,
                  ),
                ),
                const SizedBox(height: 18),

                if (architectures.isEmpty) ...[
                  const SizedBox(height: 40),
                  Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.search_off_outlined, size: 48, color: Colors.grey.shade400),
                        const SizedBox(height: 8),
                        Text(
                          "No architectures match '${_searchController.text}'",
                          style: TextStyle(color: Colors.grey.shade600, fontSize: 15, fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
                ] else ...[
                  for (var arch in architectures) ...[
                    _architectureCard(
                      context: context,
                      id: arch["id"] as int,
                      name: arch["name"] as String,
                      memory: arch["memory"] as String,
                      bus: arch["bus"] as String,
                      // role: widget.role,
                    ),
                    const SizedBox(height: 12),
                  ],
                ],
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: appBottomNavBar(
        context: context,
        activeScreen: "dashboard",
      ),
    );
  }

  // ---------------- Architecture Card ----------------
  Widget _architectureCard({
    required BuildContext context,
    required int id,
    required String name,
    required String memory,
    required String bus,
    // required String role,
  }) {
    // bool isAdmin = role.toLowerCase() == "admin";
    bool isCardFavorited = _favoritedIds.contains(id);

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFF1F5F9), width: 2),
        boxShadow: const [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 2,
            offset: Offset(0, 2),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      height: 210,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(Icons.memory, size: 22, color: Color(0xFF1E3A8A)),
              ),
              const SizedBox(width: 10),

              // Text Metadata Fields
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600, color: Color(0xFF1E3A8A)),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Icon(Icons.storage, size: 16, color: Colors.grey),
                        const SizedBox(width: 6),
                        Text("Memory: $memory", style: const TextStyle(fontSize: 13, color: Colors.grey)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(Icons.cable, size: 16, color: Colors.grey),
                        const SizedBox(width: 6),
                        Text("Bus: $bus", style: const TextStyle(fontSize: 13, color: Colors.grey)),
                      ],
                    ),
                  ],
                ),
              ),

              // Action Controls Column
              // Column(
              //   mainAxisAlignment: MainAxisAlignment.start,
              //   children: [
              //     IconButton(
              //       padding: EdgeInsets.zero,
              //       constraints: const BoxConstraints(),
              //       icon: Icon(
              //         isCardFavorited ? Icons.favorite : Icons.favorite_border,
              //         color: isCardFavorited ? Colors.red : Colors.grey,
              //         size: 24,
              //       ),
              //       onPressed: () async {
              //         int currentUserId = await _getValidUserId();
              //         bool willBeFavorite = !isCardFavorited;
              //
              //         // Optimistic UI state adjustment
              //         setState(() {
              //           if (willBeFavorite) {
              //             _favoritedIds.add(id);
              //           } else {
              //             _favoritedIds.remove(id);
              //           }
              //           _applyFavoriteSorting();
              //         });
              //
              //         // Call backend API
              //         bool success = await api.toggleFavorite(
              //           userId: currentUserId,
              //           architectureId: id,
              //           isFavourite: willBeFavorite,
              //         );
              //
              //         // If database fails, toggle layout state back
              //         if (!success) {
              //           setState(() {
              //             if (willBeFavorite) {
              //               _favoritedIds.remove(id);
              //             } else {
              //               _favoritedIds.add(id);
              //             }
              //             _applyFavoriteSorting();
              //           });
              //           ScaffoldMessenger.of(context).showSnackBar(
              //             const SnackBar(content: Text("Sync failure. Could not update favorites database.")),
              //           );
              //         }
              //       },
              //     ),
              //     const SizedBox(height: 10),
              //
              //     if (isAdmin)
              //       IconButton(
              //         padding: EdgeInsets.zero,
              //         constraints: const BoxConstraints(),
              //         icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 24),
              //         onPressed: () async {
              //           print("DEBUG: Deleting architecture ID: $id");
              //           bool success = await api.deleteArchitecture(id);
              //           if (success) {
              //             _fetchArchitectures();
              //           } else {
              //             ScaffoldMessenger.of(context).showSnackBar(
              //               const SnackBar(content: Text("Failed to delete architecture.")),
              //             );
              //           }
              //         },
              //       ),
              //   ],
              // ),
            ],
          ),
          const Spacer(),

          // Buttons Row
          Row(
            children: [
              _blueButton("Use", () async {
                final prefs = await SharedPreferences.getInstance();
                await prefs.setInt('selected_arch_id', id);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => comparisonScreen(selectedArchId: id, selectedIndex: 3,)),
                );
              }),
              const SizedBox(width: 6),
              _blueButton("Update", () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => UpdateScreen(selectedArchId: id)),
                );
              }, isEnabled: true),
              const SizedBox(width: 6),
              _blueButton("Details", () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => DetailsScreen(selectedArchId: id)),
                );
              }),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------- Blue Button ----------------
  Widget _blueButton(String text, VoidCallback onPressed, {bool isEnabled = true}) {
    return Expanded(
      child: ElevatedButton(
        onPressed: isEnabled ? onPressed : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF1E3A8A),
          disabledBackgroundColor: Colors.grey.shade300,
          disabledForegroundColor: Colors.grey.shade600,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 10),
          textStyle: const TextStyle(fontSize: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        ),
        child: Text(text, style: const TextStyle(fontWeight: FontWeight.bold)),
      ),
    );
  }
}