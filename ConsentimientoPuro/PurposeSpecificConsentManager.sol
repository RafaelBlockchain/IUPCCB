// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/access/Ownable.sol";
import "./ConsentController.sol";
import "./PrivacyConsentManager.sol";

contract PurposeSpecificConsentManager is Ownable {
    PrivacyConsentManager private privacyConsentManager;
    ConsentController private consentController;

    // Enum to represent different purposes for consent
    enum ConsentPurpose {
        MARKETING,
        DATA_ANALYTICS,
        RESEARCH,
        THIRD_PARTY_SHARING,
        OTHER
    }

    // Struct to store purpose-specific consent information
    struct PurposeSpecificConsent {
        mapping(ConsentPurpose => bool) consentGiven;
    }

    // Mapping to track consent for users for specific purposes
    mapping(address => PurposeSpecificConsent) private purposeSpecificConsents;

    // Events
    event PurposeSpecificConsentGranted(address indexed user, ConsentPurpose purpose);
    event PurposeSpecificConsentRevoked(address indexed user, ConsentPurpose purpose);

    // Constructor to initialize the PrivacyConsentManager and ConsentController addresses
    constructor(address _privacyConsentManager, address _consentController) {
        require(_privacyConsentManager != address(0), "PurposeSpecificConsentManager: Invalid PrivacyConsentManager address");
        require(_consentController != address(0), "PurposeSpecificConsentManager: Invalid ConsentController address");

        privacyConsentManager = PrivacyConsentManager(_privacyConsentManager);
        consentController = ConsentController(_consentController);
    }

    // Function to grant consent for a specific purpose
    function grantPurposeSpecificConsent(address user, ConsentPurpose purpose) external onlyOwner {
        require(user != address(0), "PurposeSpecificConsentManager: Invalid user address");
        require(consentController.hasUserConsented(user), "PurposeSpecificConsentManager: User has not granted general consent");

        // Grant consent for the specific purpose
        purposeSpecificConsents[user].consentGiven[purpose] = true;

        // Emit event for granting consent
        emit PurposeSpecificConsentGranted(user, purpose);
    }

    // Function to revoke consent for a specific purpose
    function revokePurposeSpecificConsent(address user, ConsentPurpose purpose) external onlyOwner {
        require(user != address(0), "PurposeSpecificConsentManager: Invalid user address");

        // Revoke consent for the specific purpose
        purposeSpecificConsents[user].consentGiven[purpose] = false;

        // Emit event for revoking consent
        emit PurposeSpecificConsentRevoked(user, purpose);
    }

    // Function to check if consent has been granted for a specific purpose
    function hasPurposeSpecificConsent(address user, ConsentPurpose purpose) external view returns (bool) {
        return purposeSpecificConsents[user].consentGiven[purpose];
    }

    // Function to get all consent statuses for a specific user
    function getAllPurposeSpecificConsents(address user) external view returns (bool[5] memory) {
        bool[5] memory consents;
        for (uint i = 0; i < 5; i++) {
            consents[i] = purposeSpecificConsents[user].consentGiven[ConsentPurpose(i)];
        }
        return consents;
    }

    // Function to check if the user has consented to a particular purpose
    function checkUserConsentForPurpose(address user, ConsentPurpose purpose) external view returns (bool) {
        return purposeSpecificConsents[user].consentGiven[purpose];
    }
}
