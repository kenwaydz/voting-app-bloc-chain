const hre = require("hardhat");
const fs = require("fs");
const path = require("path");

async function main() {
  const [deployer] = await hre.ethers.getSigners();
  console.log("Deploying contracts with the account:", deployer.address);

  const Voting = await hre.ethers.getContractFactory("Voting");
  const electionName = "2026 General Election";
  const candidates = ["Alice", "Bob", "Charlie", "David"];

  const voting = await Voting.deploy(electionName, candidates);
  await voting.waitForDeployment();

  const contractAddress = await voting.getAddress();
  console.log("Voting contract deployed to:", contractAddress);

  // Export ABI and address for Flutter app
  const abiPath = path.join(__dirname, "../artifacts/contracts/Voting.sol/Voting.json");
  const flutterDir = path.join(__dirname, "../../mobile_app/lib/constants");

  if (!fs.existsSync(flutterDir)) {
    fs.mkdirSync(flutterDir, { recursive: true });
  }

  const contractData = JSON.parse(fs.readFileSync(abiPath, "utf8"));

  const constantsContent = `
class BlockchainConstants {
  static const String rpcUrl = "https://proceedings-sentence-amd-specs.trycloudflare.com"; // Ultra-stable Cloudflare Tunnel
  static const String contractAddress = "${contractAddress}";
  static const String abi = '${JSON.stringify(contractData.abi)}';

  static const List<Map<String, String>> testAccounts = [
    {
      'label': 'Account #1 (Deployer)',
      'address': '0xf39Fd6e51aad88F6F4ce6aB8827279cffFb92266',
      'privateKey': '0xac0974bec39a17e36ba4a6b4d238ff944bacb478cbed5efcae784d7bf4f2ff80'
    },
    {
      'label': 'Account #2',
      'address': '0x70997970C51812dc3A010C7d01b50e0d17dc79C8',
      'privateKey': '0x59c6995e998f97a5a0044966f0945389dc9e86dae88c7a8412f4603b6b78690d'
    },
    {
      'label': 'Account #3',
      'address': '0x3C44CdDdB6a900fa2b585dd299e03d12FA4293BC',
      'privateKey': '0x5de4111afa1a4b94908f83103eb1f1706367c2e68ca870fc3fb9a804cdab365a'
    },
    {
      'label': 'Account #4',
      'address': '0x90F79bf6EB2c4f870365E785982E1f101E93b906',
      'privateKey': '0x7c852118294e51e653712a81e05800f419141751be58f605c371e15141b007a6'
    },
  ];
}
`;

  fs.writeFileSync(path.join(flutterDir, "constants.dart"), constantsContent.trim());
  console.log("Blockchain constants exported to Flutter project.");
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
