// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/access/Ownable.sol";
import "./ConsentController.sol";
import "./PrivacyConsentManager.sol";

contract ParentalConsentManager is Ownable {
    PrivacyConsentManager private privacyConsentManager;
    ConsentController private consentController;

    // Enum to represent the consent status
    enum ConsentStatus {
        PENDING,  // Parental consent pending
        GIVEN,    // Parental consent given
        REVOKED   // Parental consent revoked
    }

    // Struct to track parental consent details
    struct ParentalConsent {
        ConsentStatus status; // Status of the parental consent
        address parentAddress; // Address of the parent or guardian
        uint256 timestamp; // Timestamp when consent was given or revoked
    }

    // Mapping to store parental consent for each minor's address
    mapping(address => ParentalConsent) private minorConsent;

    // Events
    event ParentalConsentGiven(address indexed minor, address indexed parent, uint256 timestamp);
    event ParentalConsentRevoked(address indexed minor, address indexed parent, uint256 timestamp);

    // Constructor to initialize the PrivacyConsentManager and ConsentController addresses
    constructor(address _privacyConsentManager, address _consentController) {
        require(_privacyConsentManager != address(0), "ParentalConsentManager: Invalid PrivacyConsentManager address");
        require(_consentController != address(0), "ParentalConsentManager: Invalid ConsentController address");

        privacyConsentManager = PrivacyConsentManager(_privacyConsentManager);
        consentController = ConsentController(_consentController);
    }

    // Function to give parental consent for a minor
    function giveParentalConsent(address minor) external {
        require(minor != address(0), "ParentalConsentManager: Invalid minor address");
        require(consentController.hasUserConsented(msg.sender), "ParentalConsentManager: Parent has not granted consent");

        // Check if the minor already has parental consent
        require(minorConsent[minor].status == ConsentStatus.PENDING, "ParentalConsentManager: Parental consent already given or revoked");

        // Give parental consent for the minor
        minorConsent[minor] = ParentalConsent({
            status: ConsentStatus.GIVEN,
            parentAddress: msg.sender,
            timestamp: block.timestamp
        });

        // Emit event for parental consent given
        emit ParentalConsentGiven(minor, msg.sender, block.timestamp);
    }

    // Function to revoke parental consent for a minor
    function revokeParentalConsent(address minor) external {
        require(minor != address(0), "ParentalConsentManager: Invalid minor address");
        require(minorConsent[minor].parentAddress == msg.sender, "ParentalConsentManager: Only the parent can revoke consent");

        // Check if parental consent has already been revoked
        require(minorConsent[minor].status == ConsentStatus.GIVEN, "ParentalConsentManager: No parental consent to revoke");

        // Revoke parental consent for the minor
        minorConsent[minor].status = ConsentStatus.REVOKED;

        // Emit event for parental consent revoked
        emit ParentalConsentRevoked(minor, msg.sender, block.timestamp);
    }

    // Function to check the status of parental consent for a minor
    function getParentalConsentStatus(address minor) external view returns (ConsentStatus, address, uint256) {
        ParentalConsent storage consentData = minorConsent[minor];
        return (consentData.status, consentData.parentAddress, consentData.timestamp);
    }

    // Function to check if a parent has given consent for a specific minor
    function hasGivenParentalConsent(address minor) external view returns (bool) {
        return minorConsent[minor].status == ConsentStatus.GIVEN;
    }
}
