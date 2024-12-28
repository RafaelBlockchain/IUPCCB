// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/access/Ownable.sol";
import "./ConsentController.sol";
import "./PrivacyConsentManager.sol";

contract AnonymizedDataConsentManager is Ownable {
    PrivacyConsentManager private privacyConsentManager;
    ConsentController private consentController;

    // Enum to represent different purposes for anonymized data usage
    enum AnonymizedDataPurpose {
        ANALYTICS,
        RESEARCH,
        TRAINING_AI,
        MARKETING,
        OTHER
    }

    // Struct to track anonymized data consent status for users
    struct AnonymizedConsent {
        bool hasConsented; // Whether the user has consented to anonymized data usage
        AnonymizedDataPurpose purpose; // Purpose for which anonymized data can be used
        uint256 timestamp; // Timestamp when consent was given
    }

    // Mapping to store anonymized data consent for each user
    mapping(address => AnonymizedConsent) private userConsent;

    // Events
    event AnonymizedDataConsentGiven(address indexed user, AnonymizedDataPurpose purpose, uint256 timestamp);
    event AnonymizedDataConsentRevoked(address indexed user, AnonymizedDataPurpose purpose, uint256 timestamp);

    // Constructor to initialize the PrivacyConsentManager and ConsentController addresses
    constructor(address _privacyConsentManager, address _consentController) {
        require(_privacyConsentManager != address(0), "AnonymizedDataConsentManager: Invalid PrivacyConsentManager address");
        require(_consentController != address(0), "AnonymizedDataConsentManager: Invalid ConsentController address");

        privacyConsentManager = PrivacyConsentManager(_privacyConsentManager);
        consentController = ConsentController(_consentController);
    }

    // Function to give consent for anonymized data usage
    function giveAnonymizedDataConsent(AnonymizedDataPurpose purpose) external {
        require(purpose != AnonymizedDataPurpose.OTHER, "AnonymizedDataConsentManager: Invalid purpose");
        require(consentController.hasUserConsented(msg.sender), "AnonymizedDataConsentManager: User has not granted general consent");

        // Grant consent for anonymized data usage
        userConsent[msg.sender] = AnonymizedConsent({
            hasConsented: true,
            purpose: purpose,
            timestamp: block.timestamp
        });

        // Emit event for consent given
        emit AnonymizedDataConsentGiven(msg.sender, purpose, block.timestamp);
    }

    // Function to revoke consent for anonymized data usage
    function revokeAnonymizedDataConsent() external {
        require(userConsent[msg.sender].hasConsented, "AnonymizedDataConsentManager: No consent to revoke");

        AnonymizedConsent storage consentData = userConsent[msg.sender];
        AnonymizedDataPurpose purpose = consentData.purpose;

        // Revoke consent
        consentData.hasConsented = false;

        // Emit event for consent revoked
        emit AnonymizedDataConsentRevoked(msg.sender, purpose, block.timestamp);
    }

    // Function to check if a user has given consent for anonymized data usage
    function hasGivenAnonymizedDataConsent(address user) external view returns (bool) {
        return userConsent[user].hasConsented;
    }

    // Function to get the details of the anonymized data consent for a user
    function getAnonymizedConsentDetails(address user) external view returns (bool, AnonymizedDataPurpose, uint256) {
        AnonymizedConsent storage consentData = userConsent[user];
        return (consentData.hasConsented, consentData.purpose, consentData.timestamp);
    }

    // Function to check if a user has consented to a specific purpose for anonymized data usage
    function hasGivenConsentForPurpose(address user, AnonymizedDataPurpose purpose) external view returns (bool) {
        AnonymizedConsent storage consentData = userConsent[user];
        return consentData.hasConsented && consentData.purpose == purpose;
    }
}
