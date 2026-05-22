import 'package:http/http.dart';
import 'package:web3dart/web3dart.dart';
import '../models/candidate.dart';
import '../constants/constants.dart';

class TunnelClient extends BaseClient {
  final Client _inner = Client();

  @override
  Future<StreamedResponse> send(BaseRequest request) {
    // This header bypasses the localtunnel landing page
    request.headers['bypass-tunnel-reminder'] = 'true';
    return _inner.send(request);
  }
}

class BlockchainService {
  // Singleton pattern
  static final BlockchainService _instance = BlockchainService._internal();
  factory BlockchainService() => _instance;

  late Web3Client _client;
  late DeployedContract _contract;
  late EthereumAddress _contractAddress;
  String? _currentPrivateKey;

  BlockchainService._internal() {
    _client = Web3Client(BlockchainConstants.rpcUrl, TunnelClient());
    _initializeContract();
  }

  void switchAccount(String privateKey) {
    _currentPrivateKey = privateKey;
  }

  void _initializeContract() {
    _contractAddress = EthereumAddress.fromHex(BlockchainConstants.contractAddress);
    _contract = DeployedContract(
      ContractAbi.fromJson(BlockchainConstants.abi, 'Voting'),
      _contractAddress,
    );
  }

  Future<List<Candidate>> getCandidates() async {
    try {
      final candidatesCountFunction = _contract.function('getCandidatesCount');
      final response = await _client.call(
        contract: _contract,
        function: candidatesCountFunction,
        params: [],
      );

      int count = (response[0] as BigInt).toInt();
      List<Candidate> candidates = [];

      final getCandidateFunction = _contract.function('getCandidate');

      for (int i = 0; i < count; i++) {
        final candidateData = await _client.call(
          contract: _contract,
          function: getCandidateFunction,
          params: [BigInt.from(i)],
        );
        candidates.add(Candidate.fromList(candidateData));
      }

      return candidates;
    } catch (e) {
      print("Error in getCandidates: $e");
      rethrow;
    }
  }

  Future<String> vote(int candidateId) async {
    if (_currentPrivateKey == null) throw "Not logged in";
    final credentials = EthPrivateKey.fromHex(_currentPrivateKey!);
    final voteFunction = _contract.function('vote');

    try {
      final response = await _client.sendTransaction(
        credentials,
        Transaction.callContract(
          contract: _contract,
          function: voteFunction,
          parameters: [BigInt.from(candidateId)],
        ),
        chainId: 31337, // Hardhat local chain ID
      );
      return response;
    } catch (e) {
      rethrow;
    }
  }

  Future<bool> hasVoted(String address) async {
    final checkVoterStatusFunction = _contract.function('checkVoterStatus');
    final response = await _client.call(
      contract: _contract,
      function: checkVoterStatusFunction,
      params: [EthereumAddress.fromHex(address)],
    );
    return response[0] as bool;
  }

  // Admin Actions
  Future<String> addCandidate(String name, String imageUrl, String bio, String manifesto) async {
    if (_currentPrivateKey == null) throw "Not logged in";
    final credentials = EthPrivateKey.fromHex(_currentPrivateKey!);
    final function = _contract.function('addCandidate');
    return await _client.sendTransaction(
      credentials,
      Transaction.callContract(
        contract: _contract,
        function: function,
        parameters: [name, imageUrl, bio, manifesto],
      ),
      chainId: 31337,
    );
  }


  Future<String> startElection() async {
    if (_currentPrivateKey == null) throw "Not logged in";
    final credentials = EthPrivateKey.fromHex(_currentPrivateKey!);
    final function = _contract.function('startElection');
    return await _client.sendTransaction(
      credentials,
      Transaction.callContract(
        contract: _contract,
        function: function,
        parameters: [],
      ),
      chainId: 31337,
    );
  }

  Future<String> endElection() async {
    if (_currentPrivateKey == null) throw "Not logged in";
    final credentials = EthPrivateKey.fromHex(_currentPrivateKey!);
    final function = _contract.function('endElection');
    return await _client.sendTransaction(
      credentials,
      Transaction.callContract(
        contract: _contract,
        function: function,
        parameters: [],
      ),
      chainId: 31337,
    );
  }

  Future<String> resetElection() async {
    if (_currentPrivateKey == null) throw "Not logged in";
    final credentials = EthPrivateKey.fromHex(_currentPrivateKey!);
    final function = _contract.function('resetElection');
    return await _client.sendTransaction(
      credentials,
      Transaction.callContract(
        contract: _contract,
        function: function,
        parameters: [],
      ),
      chainId: 31337,
    );
  }

  // Status Checks
  Future<bool> isElectionStarted() async {
    final function = _contract.function('electionStarted');
    final response = await _client.call(contract: _contract, function: function, params: []);
    return response[0] as bool;
  }

  Future<bool> isElectionEnded() async {
    final function = _contract.function('electionEnded');
    final response = await _client.call(contract: _contract, function: function, params: []);
    return response[0] as bool;
  }

  Future<String> getOwner() async {
    final function = _contract.function('owner');
    final response = await _client.call(contract: _contract, function: function, params: []);
    return (response[0] as EthereumAddress).hex;
  }

  String getOwnAddress() {
    if (_currentPrivateKey == null) return "0x";
    final credentials = EthPrivateKey.fromHex(_currentPrivateKey!);
    return credentials.address.hex;
  }
}


