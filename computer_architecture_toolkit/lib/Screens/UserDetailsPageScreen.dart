import 'package:flutter/material.dart';
import '../Services/ApiService.dart';
import '../models/user.dart'; // Ensure your User model has UserID, Email, and Role

class UserDetailsPage extends StatefulWidget {
  const UserDetailsPage({super.key});

  @override
  State<UserDetailsPage> createState() => _UserDetailsPageState();
}

class _UserDetailsPageState extends State<UserDetailsPage> {
  final ApiService _apiService = ApiService();

  List<dynamic> _users = [];
  bool _isLoading = true;
  int? _actionLoadingId; // Tracks which user is currently being updated/deleted

  @override
  void initState() {
    super.initState();
    _fetchUsers();
  }

  // ================= FETCH USERS =================
  Future<void> _fetchUsers() async {
    setState(() => _isLoading = true);
    try {
      // Assuming your ApiService has a method getAllUsers
      final data = await _apiService.getAllUsers();
      setState(() {
        _users = data is List ? data : [];
      });
    } catch (e) {
      _showAlert("Error", e.toString().replaceAll("Exception: ", ""));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // ================= CHANGE USER ROLE =================
  void _handleChangeRole(Map<String, dynamic> user) {
    final userId = user['UserID'];
    final currentRole = user['Role']?.toString().toLowerCase() ?? "user";
    final bool isAdmin = currentRole == "admin";
    final String newRole = isAdmin ? "User" : "Admin";

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Change Role"),
        content: Text("Are you sure you want to make ${user['Email']} $newRole?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              _processRoleChange(userId, isAdmin, newRole);
            },
            child: Text("Make $newRole"),
          ),
        ],
      ),
    );
  }

  Future<void> _processRoleChange(int userId, bool isAdmin, String newRole) async {
    setState(() => _actionLoadingId = userId);
    try {
      if (isAdmin) {
        await _apiService.makeUser(userId);
      } else {
        await _apiService.makeAdmin(userId);
      }

      setState(() {
        final index = _users.indexWhere((u) => u['UserID'] == userId);
        if (index != -1) _users[index]['Role'] = newRole;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("User is now $newRole")),
      );
    } catch (e) {
      _showAlert("Error", "Failed to change role");
    } finally {
      setState(() => _actionLoadingId = null);
    }
  }

  // ================= DELETE USER =================
  void _handleDeleteUser(Map<String, dynamic> user) {
    final userId = user['UserID'];

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Delete User", style: TextStyle(color: Colors.red)),
        content: Text("Are you sure you want to delete ${user['Email']}?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              _processDeletion(userId);
            },
            child: const Text("Delete", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  Future<void> _processDeletion(int userId) async {
    setState(() => _actionLoadingId = userId);
    try {
      await _apiService.deleteUser(userId);
      setState(() {
        _users.removeWhere((u) => u['UserID'] == userId);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("User deleted successfully")),
      );
    } catch (e) {
      _showAlert("Error", "Failed to delete user");
    } finally {
      setState(() => _actionLoadingId = null);
    }
  }

  void _showAlert(String title, String message) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("OK")),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F6FA),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15),
          child: Column(
            children: [
              // Header Row
              Container(
                height: 60,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back, color: Color(0xFF1E40AF)),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const Text(
                      "Registered Users",
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: Color(0xFF111827)),
                    ),
                    IconButton(
                      icon: const Icon(Icons.refresh, color: Color(0xFF1E40AF)),
                      onPressed: _fetchUsers,
                    ),
                  ],
                ),
              ),

              // Content
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator(color: Color(0xFF1E40AF)))
                    : _users.isEmpty
                    ? const Center(child: Text("No registered users found", style: TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.w600)))
                    : ListView.builder(
                  itemCount: _users.length,
                  padding: const EdgeInsets.only(bottom: 25),
                  itemBuilder: (context, index) => _buildUserCard(_users[index]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUserCard(Map<String, dynamic> user) {
    final bool isAdmin = user['Role']?.toString().toLowerCase() == "admin";
    final bool isActionLoading = _actionLoadingId == user['UserID'];

    return Container(
      margin: const EdgeInsets.only(bottom: 13),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 5, offset: const Offset(0, 3)),
        ],
      ),
      child: Column(
        children: [
          // Top Row: Icon + Email + Badge
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(color: Color(0xFF1E40AF), shape: BoxShape.circle),
                child: Icon(
                  isAdmin ? Icons.shield_outlined : Icons.person_outline,
                  color: Colors.white,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      user['Email'] ?? "-",
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Color(0xFF111827)),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                      decoration: BoxDecoration(
                        color: isAdmin ? const Color(0xFFDCFCE7) : const Color(0xFFE0E7FF),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        user['Role'] ?? "User",
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: isAdmin ? const Color(0xFF15803D) : const Color(0xFF1E40AF),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Button Row
          Row(
            children: [
              // Change Role Button
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: isActionLoading ? null : () => _handleChangeRole(user),
                  icon: isActionLoading
                      ? const SizedBox.shrink()
                      : Icon(isAdmin ? Icons.person_outline : Icons.shield_outlined, size: 16, color: Colors.white),
                  label: isActionLoading
                      ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : Text(isAdmin ? "Make User" : "Make Admin", style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Colors.white)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isAdmin ? const Color(0xFF64748B) : const Color(0xFF1E40AF),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    elevation: 0,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              // Delete Button
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: isActionLoading ? null : () => _handleDeleteUser(user),
                  icon: isActionLoading
                      ? const SizedBox.shrink()
                      : const Icon(Icons.delete_outline, size: 16, color: Colors.white),
                  label: isActionLoading
                      ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text("Delete", style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: Colors.white)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFDC2626),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    elevation: 0,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}