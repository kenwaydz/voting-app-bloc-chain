import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/candidate.dart';
import '../services/blockchain_service.dart';
import '../providers/theme_provider.dart';
import 'results_screen.dart';
import 'admin_screen.dart';
import 'login_screen.dart';


class CandidateListScreen extends ConsumerStatefulWidget {
  const CandidateListScreen({super.key});

  @override
  ConsumerState<CandidateListScreen> createState() => _CandidateListScreenState();
}

class _CandidateListScreenState extends ConsumerState<CandidateListScreen> {
  final BlockchainService _blockchainService = BlockchainService();
  List<Candidate> _candidates = [];
  bool _isLoading = true;
  bool _isStarted = false;
  bool _isEnded = false;
  bool _hasVoted = false;
  bool _isOwner = false;
  String _voterAddress = "";

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      _voterAddress = _blockchainService.getOwnAddress();
      final candidates = await _blockchainService.getCandidates();
      final hasVotedResult = await _blockchainService.hasVoted(_voterAddress);
      final started = await _blockchainService.isElectionStarted();
      final ended = await _blockchainService.isElectionEnded();
      final owner = await _blockchainService.getOwner();

      if (mounted) {
        setState(() {
          _candidates = candidates;
          _hasVoted = hasVotedResult;
          _isStarted = started;
          _isEnded = ended;
          _isOwner = _voterAddress.toLowerCase() == owner.toLowerCase();
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error fetching data: $e")),
        );
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _vote(int candidateId) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final txHash = await _blockchainService.vote(candidateId);
      if (mounted) {
        Navigator.pop(context); // Close loading dialog
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text("Vote Confirmed"),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Your vote has been cast successfully!"),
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
      _loadData();
    } catch (e) {
      if (mounted) {
        Navigator.pop(context); // Close loading dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Voting failed: $e"), backgroundColor: Colors.redAccent),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text("Voting Center"),
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(
              themeMode == ThemeMode.dark ? Icons.wb_sunny : Icons.nightlight_round,
            ),
            onPressed: () {
              ref.read(themeProvider.notifier).state = 
                themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
            },
            tooltip: "Toggle Theme",
          ),
          if (_isOwner)
            IconButton(
              icon: const Icon(Icons.admin_panel_settings),
              onPressed: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const AdminScreen()),
                );
                _loadData();
              },
              tooltip: "Admin Panel",
            ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
          ),
          IconButton(
            icon: const Icon(Icons.bar_chart),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ResultsScreen()),
              );
            },
            tooltip: "Results",
          ),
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
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildStatusHeader(),
                  const SizedBox(height: 10),
                  _buildWalletAddress(),
                  const SizedBox(height: 20),
                  const Text("Candidates", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const Divider(),
                  Expanded(
                    child: _candidates.isEmpty 
                      ? const Center(child: Text("No candidates registered yet."))
                      : ListView.builder(
                        itemCount: _candidates.length,
                        itemBuilder: (context, index) {
                          final candidate = _candidates[index];
                          return Card(
                            margin: const EdgeInsets.only(bottom: 16),
                            elevation: 5,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: InkWell(
                              onTap: () => _showCandidateProfile(candidate),
                              borderRadius: BorderRadius.circular(20),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (candidate.imageUrl.isNotEmpty)
                                    ClipRRect(
                                      borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                                      child: Image.network(
                                        candidate.imageUrl,
                                        height: 150,
                                        fit: BoxFit.cover,
                                        errorBuilder: (context, error, stackTrace) => Container(
                                          height: 150,
                                          color: Colors.blueGrey.shade100,
                                          child: const Icon(Icons.person, size: 60, color: Colors.white),
                                        ),
                                      ),
                                    )
                                  else
                                    Container(
                                      height: 150,
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [Colors.blue.shade900, Colors.blue.shade400],
                                        ),
                                        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                                      ),
                                      child: const Icon(Icons.person, size: 60, color: Colors.white),
                                    ),
                                  Padding(
                                    padding: const EdgeInsets.all(16),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            Expanded(
                                              child: Text(
                                                candidate.name,
                                                style: const TextStyle(
                                                  fontSize: 22,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                            Text(
                                              "ID: ${candidate.id}",
                                              style: TextStyle(color: Colors.blueGrey.shade400, fontSize: 12),
                                            ),
                                          ],
                                        ),
                                        if (candidate.bio.isNotEmpty) ...[
                                          const SizedBox(height: 8),
                                          Text(
                                            candidate.bio,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(color: Colors.blueGrey.shade700),
                                          ),
                                        ],
                                        const SizedBox(height: 16),
                                        Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: [
                                            TextButton(
                                              onPressed: () => _showCandidateProfile(candidate),
                                              child: const Text("View Profile"),
                                            ),
                                            ElevatedButton(
                                              onPressed: (!_isStarted || _isEnded || _hasVoted)
                                                  ? null
                                                  : () => _vote(candidate.id),
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor: Colors.blue.shade900,
                                                foregroundColor: Colors.white,
                                                padding: const EdgeInsets.symmetric(
                                                  horizontal: 30,
                                                  vertical: 10,
                                                ),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius: BorderRadius.circular(10),
                                                ),
                                              ),
                                              child: Text(_hasVoted ? "Voted" : "Vote"),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildStatusHeader() {
    String status = "Election is not active.";
    Color color = Colors.orange;
    if (_isEnded) {
      status = "Election has ended. Results are finalized.";
      color = Colors.red;
    } else if (_isStarted) {
      status = "Election is live! Cast your vote.";
      color = Colors.green;
    }

    if (_hasVoted) {
      status = "You have already cast your vote.";
      color = Colors.blue;
    }

    return Container(
      padding: const EdgeInsets.all(12),
      width: double.infinity,
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(12), border: Border.all(color: color)),
      child: Row(
        children: [
          Icon(Icons.info_outline, color: color),
          const SizedBox(width: 10),
          Expanded(child: Text(status, style: TextStyle(color: color, fontWeight: FontWeight.bold))),
        ],
      ),
    );
  }

  Widget _buildWalletAddress() {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        children: [
          const Icon(Icons.wallet, color: Colors.blue, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              "Address: ${_voterAddress.substring(0, 8)}...${_voterAddress.substring(_voterAddress.length - 4)}",
              style: const TextStyle(fontFamily: 'monospace', fontSize: 13, color: Colors.blueGrey),
            ),
          ),
          if (_isOwner) Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(color: Colors.blueGrey, borderRadius: BorderRadius.circular(5)),
            child: const Text("ADMIN", style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _showCandidateProfile(Candidate candidate) {

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        maxChildSize: 0.9,
        minChildSize: 0.5,
        expand: false,
        builder: (context, scrollController) => SingleChildScrollView(
          controller: scrollController,
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Row(
                children: [
                  CircleAvatar(
                    radius: 35,
                    backgroundColor: Colors.blue.shade900,
                    backgroundImage: candidate.imageUrl.isNotEmpty ? NetworkImage(candidate.imageUrl) : null,
                    child: candidate.imageUrl.isEmpty ? const Icon(Icons.person, color: Colors.white, size: 35) : null,
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          candidate.name,
                          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                        ),
                        Text("Candidate ID: ${candidate.id}", style: TextStyle(color: Colors.blueGrey.shade400)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 30),
              const Text("Biography", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              Text(
                candidate.bio.isNotEmpty ? candidate.bio : "No biography provided.",
                style: const TextStyle(fontSize: 16, height: 1.5),
              ),
              const SizedBox(height: 30),
              const Text("Manifesto", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              Text(
                candidate.manifesto.isNotEmpty ? candidate.manifesto : "No manifesto provided.",
                style: const TextStyle(fontSize: 16, height: 1.5),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}


