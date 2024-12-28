// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/structs/EnumerableSet.sol";

contract PrivacyConsentManager is Ownable {
    using EnumerableSet for EnumerableSet.AddressSet;

    // Struct to represent a user's consent details
    struct Consent {
        bool isConsented;       // Whether the user has given consent
        uint256 consentTimestamp; // Timestamp of when the consent was given
        string consentDetails;   // Optional: extra details about the consent (could be a URI or description)
    }

    // Mapping to store consents for each user
    mapping(address => Consent) private userConsents;

    // Events
    event ConsentGiven(address indexed user, uint256 timestamp, string consentDetails);
    event ConsentRevoked(address indexed user, uint256 timestamp);

    // Function to give consent for privacy-related actions
    function giveConsent(address user, string calldata consentDetails) external onlyOwner {
        require(user != address(0), "PrivacyConsentManager: Invalid user address");
        require(!userConsents[user].isConsented, "PrivacyConsentManager: User already consented");

        userConsents[user] = Consent({
            isConsented: true,
            consentTimestamp: block.timestamp,
            consentDetails: consentDetails
        });

        emit ConsentGiven(user, block.timestamp, consentDetails);
    }

    // Function to revoke consent
    function revokeConsent(address user) external onlyOwner {
        require(user != address(0), "PrivacyConsentManager: Invalid user address");
        require(userConsents[user].isConsented, "PrivacyConsentManager: No consent to revoke");

        userConsents[user].isConsented = false;
        userConsents[user].consentTimestamp = 0;
        userConsents[user].consentDetails = "";

        emit ConsentRevoked(user, block.timestamp);
    }

    // Function to check if a user has given consent
    function hasConsent(address user) external view returns (bool) {
        return userConsents[user].isConsented;
    }

    // Function to get the details of a user's consent
    function getConsentDetails(address user) external view returns (uint256 timestamp, string memory consentDetails) {
        require(userConsents[user].isConsented, "PrivacyConsentManager: No consent given by the user");

        Consent memory consent = userConsents[user];
        return (consent.consentTimestamp, consent.consentDetails);
    }

    // Function to get the timestamp of when the consent was given
    function getConsentTimestamp(address user) external view returns (uint256) {
        require(userConsents[user].isConsented, "PrivacyConsentManager: No consent given by the user");
        return userConsents[user].consentTimestamp;
    }

    // Function to check if consent is valid for a user
    function isConsentValid(address user) external view returns (bool) {
        return userConsents[user].isConsented;
    }
}
