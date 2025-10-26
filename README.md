# ArtForge

A collaborative NFT platform built on the Stacks blockchain where artists can create base layers and collectors can forge unique NFTs by combining them with custom traits.

## Overview

ArtForge enables a new model of collaborative digital art creation. Artists create and lock base layer designs, which collectors can then use to "forge" unique NFTs by adding their own trait combinations. Each forged NFT is a one-of-a-kind piece that combines the artist's base layer with collector-selected traits, creating a new form of artist-collector collaboration.

## Features

- **Base Layer Creation**: Artists can create base layers with customizable forge prices
- **Layer Locking**: Artists lock their base layers to enable forging and ensure immutability
- **Trait System**: Community-driven trait creation for collaborative art
- **NFT Forging**: Collectors combine base layers with up to 10 traits to create unique NFTs
- **SIP-009 Compliance**: Full implementation of the Stacks NFT standard
- **Revenue Sharing**: Automatic payment distribution between artists and platform
- **Earnings Tracking**: Built-in tracking of artist earnings from forged NFTs
- **Flexible Pricing**: Artists set their own forge prices for base layers

## Technical Specifications

- **Blockchain**: Stacks
- **Language**: Clarity v3
- **Standard**: SIP-009 NFT Trait
- **Contract Version**: 1.0.0
- **Platform Fee**: 2.5% (250 basis points, adjustable up to 10%)

### Contract Architecture

The ArtForge contract consists of three primary data structures:

1. **Base Layers**: Artist-created foundation artwork
   - Artist address
   - Name and IPFS hash
   - Lock status
   - Forge price
   - Creation timestamp

2. **Traits**: Individual art elements that can be combined
   - Creator address
   - Name, IPFS hash, and trait type
   - Creation timestamp

3. **Forged NFTs**: Unique combinations of base layers and traits
   - Owner address
   - Base layer ID
   - List of trait IDs (up to 10)
   - Metadata URI
   - Forge timestamp

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) (v1.0.0 or higher)
- [Node.js](https://nodejs.org/) (v16 or higher)
- [Stacks wallet](https://www.hiro.so/wallet) for deployment

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd ArtForge
```

2. Navigate to the contract directory:
```bash
cd ArtForge_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify contract syntax:
```bash
clarinet check
```

5. Run tests (if available):
```bash
clarinet test
```

## Usage Examples

### For Artists

#### 1. Create a Base Layer

```clarity
(contract-call? .ArtForge create-base-layer
    "Cosmic Background #1"
    "QmX...abc123"
    u1000000)  ;; 1 STX forge price
```

**Parameters**:
- `name`: Base layer name (max 50 characters)
- `ipfs-hash`: IPFS hash of the artwork (max 100 characters)
- `forge-price`: Price in microSTX (u1000000 = 1 STX)

**Returns**: Base layer ID

#### 2. Update Forge Price (Before Locking)

```clarity
(contract-call? .ArtForge update-forge-price
    u1          ;; layer-id
    u2000000)   ;; new price: 2 STX
```

#### 3. Lock a Base Layer

Once locked, the base layer becomes immutable and available for forging:

```clarity
(contract-call? .ArtForge lock-base-layer u1)
```

### For Trait Creators

#### Create a Trait

```clarity
(contract-call? .ArtForge create-trait
    "Starry Eyes"
    "QmY...def456"
    "eyes")
```

**Parameters**:
- `name`: Trait name (max 50 characters)
- `ipfs-hash`: IPFS hash of the trait artwork
- `trait-type`: Category of trait (max 20 characters)

### For Collectors

#### Forge an NFT

Combine a locked base layer with traits to create a unique NFT:

```clarity
(contract-call? .ArtForge forge-nft
    u1                              ;; base-layer-id
    (list u1 u2 u3)                 ;; trait-ids (up to 10)
    "ipfs://QmZ...metadata.json")   ;; metadata-uri
```

**Requirements**:
- Base layer must be locked
- Sufficient STX to cover forge price
- Valid metadata URI

**Process**:
1. Payment is automatically split:
   - 97.5% to the base layer artist
   - 2.5% platform fee to contract owner
2. NFT is minted to the collector
3. Artist earnings are tracked

#### Transfer an NFT

```clarity
(contract-call? .ArtForge transfer
    u1                          ;; token-id
    tx-sender                   ;; sender
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM)  ;; recipient
```

### Read-Only Functions

#### Get Base Layer Information

```clarity
(contract-call? .ArtForge get-base-layer u1)
```

#### Get Trait Information

```clarity
(contract-call? .ArtForge get-trait u1)
```

#### Get Forged NFT Details

```clarity
(contract-call? .ArtForge get-forged-nft u1)
```

#### Check Artist Earnings

```clarity
(contract-call? .ArtForge get-artist-earnings 'ST1ARTIST...)
```

#### Get Platform Fee

```clarity
(contract-call? .ArtForge get-platform-fee)
```

Returns the current platform fee in basis points (default: u250 = 2.5%)

#### Check if Base Layer is Locked

```clarity
(contract-call? .ArtForge is-base-layer-locked u1)
```

#### Get Last Token/Layer/Trait IDs

```clarity
(contract-call? .ArtForge get-last-token-id)
(contract-call? .ArtForge get-last-base-layer-id)
(contract-call? .ArtForge get-last-trait-id)
```

## Deployment Guide

### Testnet Deployment

1. Configure your testnet settings in `settings/Testnet.toml`:
```toml
[network]
name = "testnet"
```

2. Deploy using Clarinet:
```bash
clarinet integrate
```

3. Or deploy manually:
```bash
clarinet deployments generate --testnet
clarinet deployments apply --testnet
```

### Mainnet Deployment

1. Review and update `settings/Mainnet.toml` configuration

2. Ensure you have sufficient STX for deployment fees

3. Generate deployment plan:
```bash
clarinet deployments generate --mainnet
```

4. Review the deployment plan carefully

5. Deploy to mainnet:
```bash
clarinet deployments apply --mainnet
```

6. Verify the contract deployment on a Stacks explorer

### Post-Deployment Steps

1. Record the deployed contract address
2. Update frontend configuration with contract address
3. Verify contract on Stacks explorer
4. Test critical functions on testnet before mainnet use
5. Consider setting up monitoring for contract events

## Contract Functions Documentation

### Public Functions

| Function | Parameters | Access | Description |
|----------|------------|--------|-------------|
| `create-base-layer` | name, ipfs-hash, forge-price | Any | Create a new base layer |
| `lock-base-layer` | layer-id | Artist only | Lock base layer for forging |
| `create-trait` | name, ipfs-hash, trait-type | Any | Create a new trait |
| `forge-nft` | base-layer-id, trait-ids, metadata-uri | Any | Forge new NFT from base + traits |
| `update-forge-price` | layer-id, new-price | Artist only | Update price before locking |
| `update-platform-fee` | new-fee | Owner only | Update platform fee (max 10%) |
| `transfer` | token-id, sender, recipient | Owner only | Transfer NFT ownership |

### Read-Only Functions

| Function | Parameters | Returns | Description |
|----------|------------|---------|-------------|
| `get-base-layer` | layer-id | Base layer data | Retrieve base layer details |
| `get-trait` | trait-id | Trait data | Retrieve trait details |
| `get-forged-nft` | token-id | NFT data | Retrieve forged NFT details |
| `get-artist-earnings` | artist | uint | Get total earnings for artist |
| `get-platform-fee` | - | uint | Get current platform fee |
| `get-last-token-id` | - | uint | Get last minted token ID |
| `get-last-base-layer-id` | - | uint | Get last base layer ID |
| `get-last-trait-id` | - | uint | Get last trait ID |
| `is-base-layer-locked` | layer-id | bool | Check if layer is locked |
| `get-token-uri` | token-id | string | Get NFT metadata URI (SIP-009) |
| `get-owner` | token-id | principal | Get NFT owner (SIP-009) |

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Action restricted to contract owner |
| u101 | err-not-found | Requested resource not found |
| u102 | err-already-exists | Resource already exists |
| u103 | err-unauthorized | Caller not authorized for action |
| u104 | err-invalid-params | Invalid function parameters |
| u105 | err-base-layer-locked | Base layer is locked/cannot be modified |
| u106 | err-nft-exists | NFT token already exists |

## Security Notes

### For Users

1. **Verify Base Layers**: Always verify base layer artwork and artist address before forging
2. **IPFS Content**: Ensure IPFS hashes point to legitimate artwork
3. **Pricing**: Check forge prices before attempting to forge NFTs
4. **Lock Status**: Only locked base layers can be used for forging
5. **Trait Verification**: Verify trait content matches expectations

### For Artists

1. **Lock Carefully**: Once a base layer is locked, it cannot be modified
2. **Pricing Strategy**: Set forge prices before locking; they cannot be changed after
3. **Artwork Backup**: Keep backups of original artwork files
4. **IPFS Pinning**: Ensure IPFS content is properly pinned for persistence
5. **Earnings**: Monitor your earnings using `get-artist-earnings`

### Smart Contract Security

1. **Immutability**: Base layers become immutable once locked
2. **Payment Safety**: Payments are atomic with NFT minting
3. **Ownership Verification**: Transfer function verifies sender ownership
4. **Fee Cap**: Platform fee capped at 10% maximum
5. **No Re-entrancy**: Contract uses safe Clarity patterns
6. **Input Validation**: All inputs validated for length and content

### Best Practices

1. **Test First**: Always test on devnet/testnet before mainnet
2. **Small Amounts**: Start with small forge prices to test functionality
3. **Metadata Standards**: Follow NFT metadata standards for compatibility
4. **Gas Awareness**: Consider transaction costs when setting forge prices
5. **Royalty Awareness**: Platform fee is 2.5% by default

### Known Limitations

1. Maximum of 10 traits per forged NFT
2. String length limits: names (50), IPFS hashes (100), trait types (20), metadata URIs (256)
3. Base layers cannot be unlocked once locked
4. Forge prices cannot be modified after locking
5. No built-in royalty system for secondary sales (relies on marketplace implementation)

## Development Workflow

1. **Create Base Layers**: Artists design and upload artwork to IPFS
2. **Set Pricing**: Determine appropriate forge price
3. **Lock Layer**: Make base layer available for forging
4. **Create Traits**: Community creates compatible traits
5. **Forge NFTs**: Collectors combine layers and traits
6. **Transfer**: Standard NFT transfer functionality

## Support and Resources

- **Clarity Documentation**: https://docs.stacks.co/clarity
- **SIP-009 Standard**: https://github.com/stacksgov/sips/blob/main/sips/sip-009/sip-009-nft-standard.md
- **Clarinet Guide**: https://github.com/hirosystems/clarinet
- **Stacks Explorer**: https://explorer.stacks.co/

## License

Please refer to the LICENSE file in the repository for licensing information.

## Contributing

Contributions are welcome. Please ensure:
- Code follows Clarity best practices
- All functions include appropriate error handling
- Tests are included for new features
- Documentation is updated accordingly

---

Built with Clarity on the Stacks blockchain.
