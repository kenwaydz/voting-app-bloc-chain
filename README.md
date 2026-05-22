# Decentralized Voting System (Flutter + Blockchain)

A complete mobile application for a decentralized voting system.

## Project Structure
- `blockchain/`: Hardhat environment with Solidity smart contracts.
- `mobile_app/`: Flutter mobile application.

## Prerequisites
- Flutter SDK
- Node.js & npm

## Setup & Running Instructions

### 1. Smart Contract (Blockchain)
Navigate to the `blockchain/` directory:
```bash
cd blockchain
npm install
```

Start the local Ethereum node (in a separate terminal):
```bash
npx hardhat node
```

Deploy the contract to the local node:
```bash
npx hardhat run scripts/deploy.js --network localhost
```
*Note: This will automatically update `mobile_app/lib/constants/constants.dart` with the new contract address and ABI.*

### 2. Flutter Mobile App
Navigate to the `mobile_app/` directory:
```bash
cd mobile_app
flutter pub get
```

Run the application:
```bash
flutter run
```

### Important Notes
- **Local RPC**: The app is configured to connect to `http://10.0.2.2:8545` (standard for Android Emulator to access the host machine).
- **Private Key**: A sample private key from Hardhat's default accounts is pre-configured in `BlockchainService` for demonstration purposes.
- **Vote Once**: The blockchain enforces that each address can only vote once.
