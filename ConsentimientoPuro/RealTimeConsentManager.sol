// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/access/Ownable.sol";
import "./ConsentController.sol";
import "./PrivacyConsentManager.sol";

contract RealTimeConsentManager is Ownable {
    PrivacyConsentManager private privacyConsentManager;
    ConsentController private consentController;

    // Mapping to track real-time consent status of users
    mapping(address => bool) private realTimeConsentStatus;

    // Events
    event RealTimeConsentGranted(address indexed user);
    event RealTimeConsentRevoked(address indexed user);

    // Constructor to initialize the addresses of the PrivacyConsentManager and ConsentController
    constructor(address _privacyConsentManager, address _consentController) {
        require(_privacyConsentManager != address(0), "RealTimeConsentManager: Invalid PrivacyConsentManager address");
        require(_consentController != address(0), "RealTimeConsentManager: Invalid ConsentController address");

        privacyConsentManager = PrivacyConsentManager(_privacyConsentManager);
        consentController = ConsentController(_consentController);
    }

    // Function to grant real-time consent to a user
    function grantRealTimeConsent(address user) external onlyOwner {
        require(user != address(0), "RealTimeConsentManager: Invalid user address");

        // Ensure the user has given general consent through the ConsentController
        require(consentController.hasUserConsented(user), "RealTimeConsentManager: User has not granted general consent");

        // Grant real-time consent by updating the status
        realTimeConsentStatus[user] = true;

        // Emit event for granting consent
        emit RealTimeConsentGranted(user);
    }

    // Function to revoke real-time consent from a user
    function revokeRealTimeConsent(address user) external onlyOwner {
        require(user != address(0), "RealTimeConsentManager: Invalid user address");

        // Revoke real-time consent by updating the status
        realTimeConsentStatus[user] = false;

        // Emit event for revoking consent
        emit RealTimeConsentRevoked(user);
    }

    // Function to check if real-time consent is granted for a user
    function hasRealTimeConsent(address user) external view returns (bool) {
        return realTimeConsentStatus[user];
    }

    // Function to validate if real-time consent is still valid for a user
    function isRealTimeConsentValid(address user) external view returns (bool) {
        // You could add extra logic here to expire consent or check additional conditions
        return realTimeConsentStatus[user] && consentController.isConsentValid(user);
    }

    // Optional: Function to track and record the real-time consent history for auditing
    // This can be useful for tracking consent status changes over time
    function getRealTimeConsentHistory(address user) external view returns (bool) {
        return realTimeConsentStatus[user];
    }
}

