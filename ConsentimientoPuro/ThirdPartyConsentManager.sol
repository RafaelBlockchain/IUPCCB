// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/access/Ownable.sol";
import "./ConsentController.sol";
import "./PrivacyConsentManager.sol";

contract ThirdPartyConsentManager is Ownable {
    PrivacyConsentManager private privacyConsentManager;
    ConsentController private consentController;

    // Enum to represent the consent status for third parties
    enum ConsentStatus {
        PENDING,  // Consent pending
        GIVEN,    // Consent given
        REVOKED   // Consent revoked
    }

    // Struct to track third-party consent details
    struct ThirdPartyConsent {
        ConsentStatus status;  // Status of the third-party consent
        address thirdParty;    // The third-party address requesting consent
        uint256 timestamp;     // Timestamp when consent was given or revoked
    }

    // Mapping to store third-party consent for each user's address
    mapping(address => mapping(address => ThirdPartyConsent)) private userThirdPartyConsent;

    // Events
    event ThirdPartyConsentGiven(address indexed user, address indexed thirdParty, uint256 timestamp);
    event ThirdPartyConsentRevoked(address indexed user, address indexed thirdParty, uint256 timestamp);

    // Constructor to initialize the PrivacyConsentManager and ConsentController addresses
    constructor(address _privacyConsentManager, address _consentController) {
        require(_privacyConsentManager != address(0), "ThirdPartyConsentManager: Invalid PrivacyConsentManager address");
        require(_consentController != address(0), "ThirdPartyConsentManager: Invalid ConsentController address");

        privacyConsentManager = PrivacyConsentManager(_privacyConsentManager);
        consentController = ConsentController(_consentController);
    }

    // Function to give third-party consent for a user's data
    function giveThirdPartyConsent(address user, address thirdParty) external {
        require(user != address(0), "ThirdPartyConsentManager: Invalid user address");
        require(thirdParty != address(0), "ThirdPartyConsentManager: Invalid third-party address");
        require(consentController.hasUserConsented(msg.sender), "ThirdPartyConsentManager: User has not granted consent");

        // Check if the user has already given consent to the third party
        require(userThirdPartyConsent[user][thirdParty].status == ConsentStatus.PENDING, "ThirdPartyConsentManager: Consent already given or revoked");

        // Give consent to the third party for the user's data
        userThirdPartyConsent[user][thirdParty] = ThirdPartyConsent({
            status: ConsentStatus.GIVEN,
            thirdParty: thirdParty,
            timestamp: block.timestamp
        });

        // Emit event for third-party consent given
        emit ThirdPartyConsentGiven(user, thirdParty, block.timestamp);
    }

    // Function to revoke third-party consent for a user's data
    function revokeThirdPartyConsent(address user, address thirdParty) external {
        require(user != address(0), "ThirdPartyConsentManager: Invalid user address");
        require(thirdParty != address(0), "ThirdPartyConsentManager: Invalid third-party address");

        // Check if the user has given consent to the third party
        require(userThirdPartyConsent[user][thirdParty].status == ConsentStatus.GIVEN, "ThirdPartyConsentManager: No consent to revoke");

        // Revoke third-party consent for the user's data
        userThirdPartyConsent[user][thirdParty].status = ConsentStatus.REVOKED;

        // Emit event for third-party consent revoked
        emit ThirdPartyConsentRevoked(user, thirdParty, block.timestamp);
    }

    // Function to check the status of third-party consent for a user
    function getThirdPartyConsentStatus(address user, address thirdParty) external view returns (ConsentStatus, uint256) {
        ThirdPartyConsent storage consentData = userThirdPartyConsent[user][thirdParty];
        return (consentData.status, consentData.timestamp);
    }

    // Function to check if a user has given consent to a third party
    function hasGivenThirdPartyConsent(address user, address thirdParty) external view returns (bool) {
        return userThirdPartyConsent[user][thirdParty].status == ConsentStatus.GIVEN;
    }

    // Function to get all third parties that have consent for a specific user
    function getUserThirdPartyConsents(address user) external view returns (address[] memory) {
        uint256 thirdPartyCount = 0;
        for (uint256 i = 0; i < 100; i++) { // Arbitrary loop limit for the sake of example
            if (userThirdPartyConsent[user][address(i)].status == ConsentStatus.GIVEN) {
                thirdPartyCount++;
            }
        }

        address[] memory thirdParties = new address[](thirdPartyCount);
        uint256 index = 0;
        for (uint256 i = 0; i < 100; i++) {
            if (userThirdPartyConsent[user][address(i)].status == ConsentStatus.GIVEN) {
                thirdParties[index] = address(i);
                index++;
            }
        }

        return thirdParties;
    }
}
