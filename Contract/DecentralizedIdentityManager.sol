// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/security/Pausable.sol";
import "@openzeppelin/contracts/utils/cryptography/ECDSA.sol";

contract DecentralizedIdentityManager is AccessControl, Pausable {
    using ECDSA for bytes32;

    // Roles
    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");
    bytes32 public constant VALIDATOR_ROLE = keccak256("VALIDATOR_ROLE");

    // DID Struct
    struct Identity {
        string name;
        string did; // Decentralized Identifier
        string metadataHash; // IPFS/Arweave link
        bool verified;
    }

    // User Identities
    mapping(address => Identity) private identities;
    mapping(address => address[]) private linkedAccounts;

    // Events
    event IdentityRegistered(address indexed user, string did, string metadataHash);
    event IdentityUpdated(address indexed user, string did, string metadataHash);
    event IdentityVerified(address indexed user);
    event AccountLinked(address indexed primary, address indexed linked);
    event FeePaid(address indexed user, uint256 amount);

    // Fee
    uint256 public constant REGISTRATION_FEE = 0.07 ether; // 0.07 BNB

    constructor() {
        _setupRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _setupRole(ADMIN_ROLE, msg.sender);
    }

    // Register Identity
    function registerIdentity(string memory name, string memory did, string memory metadataHash) external payable whenNotPaused {
        require(msg.value == REGISTRATION_FEE, "Incorrect fee");
        require(bytes(identities[msg.sender].did).length == 0, "Identity already registered");

        identities[msg.sender] = Identity({
            name: name,
            did: did,
            metadataHash: metadataHash,
            verified: false
        });

        emit IdentityRegistered(msg.sender, did, metadataHash);
        emit FeePaid(msg.sender, msg.value);
    }

    // Update Identity
    function updateIdentity(string memory name, string memory metadataHash) external whenNotPaused {
        require(bytes(identities[msg.sender].did).length > 0, "Identity not registered");

        identities[msg.sender].name = name;
        identities[msg.sender].metadataHash = metadataHash;

        emit IdentityUpdated(msg.sender, identities[msg.sender].did, metadataHash);
    }

    // Verify Identity
    function verifyIdentity(address user) external onlyRole(VALIDATOR_ROLE) whenNotPaused {
        require(bytes(identities[user].did).length > 0, "Identity not registered");
        require(!identities[user].verified, "Already verified");

        identities[user].verified = true;

        emit IdentityVerified(user);
    }

    // Link Account
    function linkAccount(address accountToLink) external whenNotPaused {
        require(accountToLink != address(0), "Invalid address");
        require(accountToLink != msg.sender, "Cannot link to self");
        require(bytes(identities[msg.sender].did).length > 0, "Identity not registered");

        linkedAccounts[msg.sender].push(accountToLink);

        emit AccountLinked(msg.sender, accountToLink);
    }

    // Get Identity
    function getIdentity(address user) external view returns (Identity memory) {
        return identities[user];
    }

    // Get Linked Accounts
    function getLinkedAccounts(address user) external view returns (address[] memory) {
        return linkedAccounts[user];
    }

    // Withdraw Fees
    function withdrawFees(address recipient) external onlyRole(ADMIN_ROLE) {
        require(recipient != address(0), "Invalid recipient");

        uint256 balance = address(this).balance;
        require(balance > 0, "No funds to withdraw");

        payable(recipient).transfer(balance);
    }

    // Pause/Unpause
    function pause() external onlyRole(ADMIN_ROLE) {
        _pause();
    }

    function unpause() external onlyRole(ADMIN_ROLE) {
        _unpause();
    }

    // Fallback to accept payments
    receive() external payable {}
}
