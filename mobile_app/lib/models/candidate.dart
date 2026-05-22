class Candidate {
  final int id;
  final String name;
  final BigInt voteCount;
  final String imageUrl;
  final String bio;
  final String manifesto;

  Candidate({
    required this.id,
    required this.name,
    required this.voteCount,
    required this.imageUrl,
    required this.bio,
    required this.manifesto,
  });

  factory Candidate.fromList(List<dynamic> list) {
    return Candidate(
      id: (list[0] as BigInt).toInt(),
      name: list[1] as String,
      voteCount: list[2] as BigInt,
      imageUrl: list[3] as String,
      bio: list[4] as String,
      manifesto: list[5] as String,
    );
  }
}

