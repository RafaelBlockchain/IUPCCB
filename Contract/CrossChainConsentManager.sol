// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";
import "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";
import "@openzeppelin/contracts/utils/Counters.sol";
import "@openzeppelin/contracts/token/ERC721/IERC721.sol";

contract CrossChainConsentManager is AccessControl, ReentrancyGuard {
    using Counters for Counters.Counter;

    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");
    uint256 public constant FEE = 0.038 ether; // 3.8% fee for cross-chain consent management

    struct Consent {
        address user;
        string consentHash; // Encrypted consent details
        uint256 expiration;
        bool active;
    }

    mapping(uint256 => Consent) public consents;
    Counters.Counter private consentCounter;

    event ConsentCreated(uint256 indexed consentId, address indexed user, string consentHash, uint256 expiration);
    event ConsentRevoked(uint256 indexed consentId, address indexed user);
    event ConsentSynced(uint256 indexed consentId, string targetChain);

    constructor() {
        _setupRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _setupRole(ADMIN_ROLE, msg.sender);
    }

    // --- Functionality 1: Create Consent ---
    function createConsent(string memory consentHash, uint256 expiration) external payable nonReentrant {
        require(msg.value >= FEE, "Insufficient fee");
        require(expiration > block.timestamp, "Expiration must be in the future");

        consentCounter.increment();
        uint256 consentId = consentCounter.current();

        consents[consentId] = Consent({
            user: msg.sender,
            consentHash: consentHash,
            expiration: expiration,
            active: true
        });

        emit ConsentCreated(consentId, msg.sender, consentHash, expiration);
    }

    // --- Functionality 2: Revoke Consent ---
    function revokeConsent(uint256 consentId) external nonReentrant {
        Consent storage consent = consents[consentId];
        require(consent.user == msg.sender, "Not consent owner");
        require(consent.active, "Consent already revoked");

        consent.active = false;

        emit ConsentRevoked(consentId, msg.sender);
    }

    // --- Functionality 3: Sync Consent Cross-Chain ---
    function syncConsent(uint256 consentId, string memory targetChain) external onlyRole(ADMIN_ROLE) nonReentrant {
        Consent storage consent = consents[consentId];
        require(consent.active, "Consent is not active");

        // Logic to interact with oracles or relayers for cross-chain communication
        // Placeholder: emit event to signify sync
        emit ConsentSynced(consentId, targetChain);
    }

    // --- Functionality 4: Link Consent to DID ---
    mapping(address => string) public userDIDs;

    function linkDID(string memory did) external {
        userDIDs[msg.sender] = did;
    }

    // --- Functionality 5: Consent Expiration Check ---
    function isConsentValid(uint256 consentId) public view returns (bool) {
        Consent storage consent = consents[consentId];
        return consent.active && consent.expiration > block.timestamp;
    }

    // --- Functionality 6: Link Consent to NFT ---
    function linkConsentToNFT(uint256 consentId, address nftAddress, uint256 tokenId) external {
        Consent storage consent = consents[consentId];
        require(consent.user == msg.sender, "Not consent owner");
        require(IERC721(nftAddress).ownerOf(tokenId) == msg.sender, "Not NFT owner");

        // Placeholder logic for linking NFT (off-chain indexing recommended)
        emit ConsentCreated(consentId, msg.sender, consent.consentHash, consent.expiration);
    }

    // --- Functionality 7: Withdraw Fees ---
    function withdrawFees(address payable recipient) external onlyRole(ADMIN_ROLE) {
        recipient.transfer(address(this).balance);
    }

    // --- Functionality 8: Storage Off-Chain ---
    function storeDataOffChain(uint256 consentId, string memory ipfsHash) external onlyRole(ADMIN_ROLE) {
        Consent storage consent = consents[consentId];
        require(consent.active, "Consent is not active");

        // Logic to link consent data to IPFS or similar
        // Placeholder: emit event
        emit ConsentSynced(consentId, ipfsHash);
    }
}
