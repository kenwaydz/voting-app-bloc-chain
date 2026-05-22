// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

/**
 * @title Voting
 * @dev Implements a decentralized voting system with candidate registration and vote counting.
 */
contract Voting {
    struct Candidate {
        uint256 id;
        string name;
        uint256 voteCount;
        string imageUrl;
        string bio;
        string manifesto;
    }

    address public owner;
    bool public electionStarted;
    bool public electionEnded;
    uint256 public electionId;
    
    // Mapping of (electionId => voterAddress => hasVoted)
    mapping(uint256 => mapping(address => bool)) public hasVoted;
    Candidate[] public candidates;
    string public electionName;

    event Voted(address indexed voter, uint256 indexed candidateId, uint256 electionId);
    event CandidateAdded(uint256 id, string name);
    event ElectionStarted(uint256 electionId);
    event ElectionEnded(uint256 electionId);
    event ElectionReset(uint256 newElectionId);

    modifier onlyOwner() {
        require(msg.sender == owner, "Only owner can call this function.");
        _;
    }

    modifier electionActive() {
        require(electionStarted && !electionEnded, "Election is not active.");
        _;
    }

    constructor(string memory _electionName, string[] memory _candidateNames) {
        owner = msg.sender;
        electionName = _electionName;
        electionStarted = false;
        electionEnded = false;
        electionId = 1;
        for (uint256 i = 0; i < _candidateNames.length; i++) {
            _addCandidate(_candidateNames[i], "", "", "");
        }
    }

    function _addCandidate(
        string memory _name, 
        string memory _imageUrl, 
        string memory _bio, 
        string memory _manifesto
    ) internal {
        candidates.push(Candidate({
            id: candidates.length,
            name: _name,
            voteCount: 0,
            imageUrl: _imageUrl,
            bio: _bio,
            manifesto: _manifesto
        }));
        emit CandidateAdded(candidates.length - 1, _name);
    }

    function addCandidate(
        string memory _name,
        string memory _imageUrl,
        string memory _bio,
        string memory _manifesto
    ) public onlyOwner {
        _addCandidate(_name, _imageUrl, _bio, _manifesto);
    }

    function startElection() public onlyOwner {
        require(!electionStarted, "Election already started.");
        electionStarted = true;
        electionEnded = false;
        emit ElectionStarted(electionId);
    }

    function endElection() public onlyOwner {
        require(electionStarted, "Election not started.");
        require(!electionEnded, "Election already ended.");
        electionEnded = true;
        emit ElectionEnded(electionId);
    }

    function resetElection() public onlyOwner {
        electionStarted = false;
        electionEnded = false;
        electionId++;
        delete candidates;
        emit ElectionReset(electionId);
    }

    /**
     * @dev Allows an address to cast a vote for a candidate.
     * @param _candidateId The ID of the candidate being voted for.
     */
    function vote(uint256 _candidateId) public electionActive {
        require(!hasVoted[electionId][msg.sender], "You have already voted in this election.");
        require(_candidateId < candidates.length, "Invalid candidate ID.");

        hasVoted[electionId][msg.sender] = true;
        candidates[_candidateId].voteCount++;

        emit Voted(msg.sender, _candidateId, electionId);
    }

    /**
     * @dev Returns the total number of candidates.
     */
    function getCandidatesCount() public view returns (uint256) {
        return candidates.length;
    }

    /**
     * @dev Returns details of a specific candidate.
     * @param _index The index (ID) of the candidate.
     */
    function getCandidate(uint256 _index) public view returns (
        uint256 id, 
        string memory name, 
        uint256 voteCount,
        string memory imageUrl,
        string memory bio,
        string memory manifesto
    ) {
        require(_index < candidates.length, "Invalid candidate index.");
        Candidate memory c = candidates[_index];
        return (c.id, c.name, c.voteCount, c.imageUrl, c.bio, c.manifesto);
    }

    /**
     * @dev Simple function to check if an address has voted.
     */
    function checkVoterStatus(address _voter) public view returns (bool) {
        return hasVoted[electionId][_voter];
    }
}


