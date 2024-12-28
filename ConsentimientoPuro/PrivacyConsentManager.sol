// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/security/Pausable.sol";
import "@openzeppelin/contracts/utils/Counters.sol";

contract PrivacyConsentManager is AccessControl, Pausable {
    using Counters for Counters.Counter;

    // Roles
    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");
    bytes32 public constant AUDITOR_ROLE = keccak256("AUDITOR_ROLE");

    // Consent structure
    struct Consent {
        address user;
        string dataType;
        bool granted;
        uint256 timestamp;
    }

    // Consent records
    mapping(address => Consent[]) private userConsents;

    // Fee for registering consent
    uint256 public consentFee = 0.07 ether;

    // Counters for tracking
    Counters.Counter private totalConsents;

    // Events
    event ConsentRegistered(address indexed user, string dataType, bool granted, uint256 timestamp);
    event ConsentRevoked(address indexed user, string dataType, uint256 timestamp);

    constructor() {
        _setupRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _setupRole(ADMIN_ROLE, msg.sender);
    }

    // Register consent
    function registerConsent(string memory dataType, bool granted) external payable whenNotPaused {
        require(msg.value >= consentFee, "Insufficient fee provided");

        userConsents[msg.sender].push(Consent({
            user: msg.sender,
            dataType: dataType,
            granted: granted,
            timestamp: block.timestamp
        }));

        totalConsents.increment();

        emit ConsentRegistered(msg.sender, dataType, granted, block.timestamp);
    }

    // Revoke consent
    function revokeConsent(string memory dataType) external whenNotPaused {
        Consent[] storage consents = userConsents[msg.sender];
        bool found = false;

        for (uint256 i = 0; i < consents.length; i++) {
            if (keccak256(abi.encodePacked(consents[i].dataType)) == keccak256(abi.encodePacked(dataType)) && consents[i].granted) {
                consents[i].granted = false;
                found = true;
                emit ConsentRevoked(msg.sender, dataType, block.timestamp);
                break;
            }
        }

        require(found, "Consent not found or already revoked");
    }

    // Get user consent history
    function getConsentHistory(address user) external view onlyRole(AUDITOR_ROLE) returns (Consent[] memory) {
        return userConsents[user];
    }

    // Pause contract
    function pause() external onlyRole(ADMIN_ROLE) {
        _pause();
    }

    // Unpause contract
    function unpause() external onlyRole(ADMIN_ROLE) {
        _unpause();
    }

    // Withdraw collected fees
    function withdrawFees(address payable recipient) external onlyRole(ADMIN_ROLE) {
        uint256 balance = address(this).balance;
        recipient.transfer(balance);
    }

    // Fallback to receive BNB
    receive() external payable {}
}
