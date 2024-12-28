// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/access/Ownable.sol";
import "./PrivacyConsentManager.sol";

contract ConsentController is Ownable {
    PrivacyConsentManager private privacyConsentManager;

    // Events
    event UserConsentUpdated(address indexed user, bool consentStatus, string details);
    event UserConsentRevoked(address indexed user);

    // Mapping to track if a user has given consent for a specific action
    mapping(address => bool) private userConsentStatus;

    constructor(address _privacyConsentManager) {
        require(_privacyConsentManager != address(0), "ConsentController: Invalid PrivacyConsentManager address");
        privacyConsentManager = PrivacyConsentManager(_privacyConsentManager);
    }

    // Function to grant consent for a user
    function grantConsent(address user, string calldata consentDetails) external onlyOwner {
        require(user != address(0), "ConsentController: Invalid user address");

        // Grant consent via PrivacyConsentManager
        privacyConsentManager.giveConsent(user, consentDetails);

        // Update user consent status
        userConsentStatus[user] = true;

        emit UserConsentUpdated(user, true, consentDetails);
    }

    // Function to revoke consent for a user
    function revokeConsent(address user) external onlyOwner {
        require(user != address(0), "ConsentController: Invalid user address");

        // Revoke consent via PrivacyConsentManager
        privacyConsentManager.revokeConsent(user);

        // Update user consent status
        userConsentStatus[user] = false;

        emit UserConsentRevoked(user);
    }

    // Function to check if a user has consented
    function hasUserConsented(address user) external view returns (bool) {
        return userConsentStatus[user];
    }

    // Function to get the consent details of a user
    function getUserConsentDetails(address user) external view returns (uint256 timestamp, string memory consentDetails) {
        return privacyConsentManager.getConsentDetails(user);
    }

    // Function to check if consent is valid for a user
    function isConsentValid(address user) external view returns (bool) {
        return privacyConsentManager.isConsentValid(user);
    }
}
