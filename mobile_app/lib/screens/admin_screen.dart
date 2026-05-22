import 'package:flutter/material.dart';
import '../services/blockchain_service.dart';

import 'login_screen.dart';

class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  final BlockchainService _blockchainService = BlockchainService();
  final TextEditingController _candidateController = TextEditingController();
  final TextEditingController _imageUrlController = TextEditingController();
  final TextEditingController _bioController = TextEditingController();
  final TextEditingController _manifestoController = TextEditingController();
  bool _isLoading = false;
  bool _isStarted = false;
  bool _isEnded = false;

  @override
  void initState() {
    super.initState();
    _refreshStatus();
  }

  @override
  void dispose() {

    _candidateController.dispose();
    _imageUrlController.dispose();
    _bioController.dispose();
    _manifestoController.dispose();
    super.dispose();
  }

  Future<void> _refreshStatus() async {
    setState(() => _isLoading = true);
    try {
      final started = await _blockchainService.isElectionStarted();
      final ended = await _blockchainService.isElectionEnded();
      setState(() {
        _isStarted = started;
        _isEnded = ended;
      });
    } catch (e) {
      print("Error refreshing status: $e");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _handleAction(Future<String> Function() action, String successMsg) async {
    setState(() => _isLoading = true);
    try {
      final txHash = await action();
      if (mounted) {
        _candidateController.clear();
        _imageUrlController.clear();
        _bioController.clear();
        _manifestoController.clear();
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text("Success"),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(successMsg),
                const SizedBox(height: 10),
                const Text("Transaction Hash:", style: TextStyle(fontWeight: FontWeight.bold)),
                SelectableText(txHash, style: const TextStyle(fontSize: 12, color: Colors.blueGrey)),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text("OK")),
            ],
          ),
        );
      }
      await _refreshStatus();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e"), backgroundColor: Colors.redAccent));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Admin Actions"),
        backgroundColor: Colors.blueGrey.shade900,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (context) => const LoginScreen()),
                (route) => false,
              );
            },
            tooltip: "Logout",
          ),
        ],
      ),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildStatusCard(),
                const SizedBox(height: 30),
                const Text("Candidate Management", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const Divider(),
                TextField(
                  controller: _candidateController,
                  decoration: const InputDecoration(
                    labelText: "Candidate Name",
                    hintText: "Enter name of new candidate",
                    prefixIcon: Icon(Icons.person_add),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _imageUrlController,
                  decoration: const InputDecoration(
                    labelText: "Image URL",
                    hintText: "Enter image URL for candidate",
                    prefixIcon: Icon(Icons.image),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _bioController,
                  decoration: const InputDecoration(
                    labelText: "Biography",
                    hintText: "Enter short bio of candidate",
                    prefixIcon: Icon(Icons.description),
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _manifestoController,
                  decoration: const InputDecoration(
                    labelText: "Manifesto",
                    hintText: "Enter candidate manifesto",
                    prefixIcon: Icon(Icons.article),
                  ),
                  maxLines: 2,
                ),
                const SizedBox(height: 15),
                ElevatedButton(
                  onPressed: _isStarted ? null : () => _handleAction(() => _blockchainService.addCandidate(
                    _candidateController.text,
                    _imageUrlController.text,
                    _bioController.text,
                    _manifestoController.text,
                  ), "Candidate added!"),
                  child: const Text("Add Candidate"),
                ),

                if (_isStarted) const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text("Cannot add candidates while election is active.", style: TextStyle(color: Colors.orange, fontSize: 12)),
                ),
                const SizedBox(height: 40),
                const Text("Election Control", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const Divider(),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.play_arrow),
                        label: const Text("Start Election"),
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                        onPressed: _isStarted ? null : () => _handleAction(() => _blockchainService.startElection(), "Election started!"),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.stop),
                        label: const Text("End Election"),
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white),
                        onPressed: (!_isStarted || _isEnded) ? null : () => _handleAction(() => _blockchainService.endElection(), "Election ended!"),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 15),
                OutlinedButton.icon(
                  icon: const Icon(Icons.refresh),
                  label: const Text("Reset Election"),
                  style: OutlinedButton.styleFrom(foregroundColor: Colors.deepOrange),
                  onPressed: () => _handleAction(() => _blockchainService.resetElection(), "Election data reset! Next election ID activated."),
                ),
              ],
            ),
          ),
    );
  }

  Widget _buildStatusCard() {
    return Card(
      elevation: 0,
      color: Colors.blueGrey.shade50,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15), side: BorderSide(color: Colors.blueGrey.shade100)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("Current Status", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                _buildStatusBadge(),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              _isEnded 
                ? "Election has concluded. Results are finalized." 
                : _isStarted 
                  ? "Voting is currently open to the public." 
                  : "Preparation phase. Admin can add candidates.",
              style: TextStyle(color: Colors.blueGrey.shade700, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge() {
    String text = "Not Started";
    Color color = Colors.grey;
    if (_isEnded) {
      text = "Ended";
      color = Colors.red;
    } else if (_isStarted) {
      text = "Active";
      color = Colors.green;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(20), border: Border.all(color: color)),
      child: Text(text, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 12)),
    );
  }
}
