import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../models/candidate.dart';
import '../services/blockchain_service.dart';

class ResultsScreen extends StatefulWidget {
  const ResultsScreen({super.key});

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

class _ResultsScreenState extends State<ResultsScreen> {
  final BlockchainService _blockchainService = BlockchainService();
  List<Candidate> _candidates = [];
  bool _isLoading = true;
  int _totalVotes = 0;

  @override
  void initState() {
    super.initState();
    _loadResults();
  }

  Future<void> _loadResults() async {
    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final candidates = await _blockchainService.getCandidates();
      int total = 0;
      for (var c in candidates) {
        total += c.voteCount.toInt();
      }
      if (mounted) {
        setState(() {
          _candidates = candidates;
          _totalVotes = total;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error fetching results: $e")),
        );
        setState(() => _isLoading = false);
      }
    }
  }

  List<PieChartSectionData> _getSections() {
    final List<Color> colors = [
      Colors.blue, Colors.red, Colors.green, Colors.orange, 
      Colors.purple, Colors.teal, Colors.pink, Colors.indigo,
    ];

    return List.generate(_candidates.length, (i) {
      final candidate = _candidates[i];
      final double percentage = _totalVotes == 0 ? 0 : (candidate.voteCount.toInt() / _totalVotes * 100);
      
      return PieChartSectionData(
        color: colors[i % colors.length],
        value: candidate.voteCount.toDouble(),
        title: '${percentage.toStringAsFixed(1)}%',
        radius: 60,
        titleStyle: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    List<Candidate> leaders = [];
    if (_candidates.isNotEmpty && _totalVotes > 0) {
      BigInt maxVotes = _candidates.map((c) => c.voteCount).reduce((a, b) => a > b ? a : b);
      leaders = _candidates.where((c) => c.voteCount == maxVotes).toList();
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text("Election Results"),
        elevation: 0,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadResults,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  children: [
                    if (_totalVotes > 0) ...[
                      const Text(
                        "Vote Distribution",
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        height: 200,
                        child: PieChart(
                          PieChartData(
                            sections: _getSections(),
                            centerSpaceRadius: 40,
                            sectionsSpace: 2,
                          ),
                        ),
                      ),
                      const SizedBox(height: 30),
                    ],
                    if (leaders.isNotEmpty) _buildWinnerCard(leaders),
                    const SizedBox(height: 20),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        "Candidate Standings",
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(height: 10),
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: _candidates.length,
                      itemBuilder: (context, index) {
                        final candidate = _candidates[index];
                        final double percentage = _totalVotes == 0 ? 0 : (candidate.voteCount.toInt() / _totalVotes * 100);
                        return _buildCandidateResultTile(candidate, percentage, index);
                      },
                    ),
                  ],
                ),
              ),
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: _loadResults,
        child: const Icon(Icons.refresh),
      ),
    );
  }

  Widget _buildWinnerCard(List<Candidate> leaders) {
    final bool isTie = leaders.length > 1;
    final String leaderNames = leaders.map((c) => c.name).join(", ");
    
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isTie 
            ? [Colors.blueGrey.shade400, Colors.blueGrey.shade700]
            : [Colors.amber.shade400, Colors.orange.shade700],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: (isTie ? Colors.blueGrey : Colors.orange).withOpacity(0.3),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Icon(isTie ? Icons.balance : Icons.emoji_events, color: Colors.white, size: 50),
          const SizedBox(height: 10),
          Text(
            isTie ? "TIE BETWEEN" : "CURRENT LEADER",
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, letterSpacing: 2),
          ),
          const SizedBox(height: 5),
          Text(
            leaderNames,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white, 
              fontSize: isTie ? 22 : 28, 
              fontWeight: FontWeight.bold
            ),
          ),
          Text(
            "${leaders[0].voteCount} Votes",
            style: const TextStyle(color: Colors.white, fontSize: 18),
          ),
        ],
      ),
    );
  }


  Widget _buildCandidateResultTile(Candidate candidate, double percentage, int index) {
    final List<Color> colors = [
      Colors.blue, Colors.red, Colors.green, Colors.orange, 
      Colors.purple, Colors.teal, Colors.pink, Colors.indigo,
    ];

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  candidate.name,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                Text(
                  "${candidate.voteCount} Votes",
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: percentage / 100,
                minHeight: 10,
                backgroundColor: Colors.grey.shade200,
                color: colors[index % colors.length],
              ),
            ),
            const SizedBox(height: 5),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                "${percentage.toStringAsFixed(1)}%",
                style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

