// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/security/Pausable.sol";
import "@openzeppelin/contracts/utils/Counters.sol";

contract ConsentController is AccessControl, Pausable {
    using Counters for Counters.Counter;

    // Roles
    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");
    bytes32 public constant AUDITOR_ROLE = keccak256("AUDITOR_ROLE");

    // Consent structure
    struct Consent {
        address user;
        string purpose;
        string dataCategory;
        bool granted;
        uint256 timestamp;
    }

    // Mapping of user consent records
    mapping(address => Consent[]) private userConsents;

    // Consent ID tracker
    Counters.Counter private consentCounter;

    // Fee for registering consent
    uint256 public consentFee = 0.07 ether;

    // Events
    event ConsentGranted(
        address indexed user,
        uint256 indexed consentId,
        string purpose,
        string dataCategory,
        uint256 timestamp
    );
    event ConsentRevoked(
        address indexed user,
        uint256 indexed consentId,
        string purpose,
        string dataCategory,
        uint256 timestamp
    );

    constructor() {
        _setupRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _setupRole(ADMIN_ROLE, msg.sender);
    }

    /**
     * @dev Grants consent for a specific purpose and data category.
     */
    function grantConsent(string memory purpose, string memory dataCategory) external payable whenNotPaused {
        require(msg.value >= consentFee, "Insufficient fee provided");

        userConsents[msg.sender].push(Consent({
            user: msg.sender,
            purpose: purpose,
            dataCategory: dataCategory,
            granted: true,
            timestamp: block.timestamp
        }));

        uint256 consentId = consentCounter.current();
        consentCounter.increment();

        emit ConsentGranted(msg.sender, consentId, purpose, dataCategory, block.timestamp);
    }

    /**
     * @dev Revokes a previously granted consent for a specific purpose and data category.
     */
    function revokeConsent(string memory purpose, string memory dataCategory) external whenNotPaused {
        Consent[] storage consents = userConsents[msg.sender];
        bool found = false;

        for (uint256 i = 0; i < consents.length; i++) {
            if (
                keccak256(abi.encodePacked(consents[i].purpose)) == keccak256(abi.encodePacked(purpose)) &&
                keccak256(abi.encodePacked(consents[i].dataCategory)) == keccak256(abi.encodePacked(dataCategory)) &&
                consents[i].granted
            ) {
                consents[i].granted = false;
                found = true;

                emit ConsentRevoked(msg.sender, i, purpose, dataCategory, block.timestamp);
                break;
            }
        }

        require(found, "Consent not found or already revoked");
    }

    /**
     * @dev Retrieves the full consent history of a specific user.
     */
    function getConsentHistory(address user) external view onlyRole(AUDITOR_ROLE) returns (Consent[] memory) {
        return userConsents[user];
    }

    /**
     * @dev Allows the admin to update the consent fee.
     */
    function updateConsentFee(uint256 newFee) external onlyRole(ADMIN_ROLE) {
        consentFee = newFee;
    }

    /**
     * @dev Withdraws collected fees to a specified address.
     */
    function withdrawFees(address payable recipient) external onlyRole(ADMIN_ROLE) {
        uint256 balance = address(this).balance;
        recipient.transfer(balance);
    }

    /**
     * @dev Pauses all operations in the contract.
     */
    function pause() external onlyRole(ADMIN_ROLE) {
        _pause();
    }

    /**
     * @dev Resumes all operations in the contract.
     */
    function unpause() external onlyRole(ADMIN_ROLE) {
        _unpause();
    }

    /**
     * @dev Fallback to receive funds.
     */
    receive() external payable {}
}

