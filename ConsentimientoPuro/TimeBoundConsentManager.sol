// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/access/Ownable.sol";
import "./ConsentController.sol";
import "./PrivacyConsentManager.sol";

contract TimeBoundConsentManager is Ownable {
    PrivacyConsentManager private privacyConsentManager;
    ConsentController private consentController;

    // Struct to track time-bound consent information
    struct TimeBoundConsent {
        uint256 startTime;
        uint256 endTime;
        bool consentGiven;
    }

    // Mapping to track time-bound consent for users
    mapping(address => TimeBoundConsent) private timeBoundConsents;

    // Events
    event TimeBoundConsentGranted(address indexed user, uint256 startTime, uint256 endTime);
    event TimeBoundConsentRevoked(address indexed user);

    // Constructor to initialize the addresses of PrivacyConsentManager and ConsentController
    constructor(address _privacyConsentManager, address _consentController) {
        require(_privacyConsentManager != address(0), "TimeBoundConsentManager: Invalid PrivacyConsentManager address");
        require(_consentController != address(0), "TimeBoundConsentManager: Invalid ConsentController address");

        privacyConsentManager = PrivacyConsentManager(_privacyConsentManager);
        consentController = ConsentController(_consentController);
    }

    // Function to grant time-bound consent to a user
    function grantTimeBoundConsent(address user, uint256 duration) external onlyOwner {
        require(user != address(0), "TimeBoundConsentManager: Invalid user address");
        require(duration > 0, "TimeBoundConsentManager: Duration must be greater than 0");

        // Ensure the user has granted general consent through the ConsentController
        require(consentController.hasUserConsented(user), "TimeBoundConsentManager: User has not granted general consent");

        // Calculate the end time based on the duration
        uint256 endTime = block.timestamp + duration;

        // Grant time-bound consent
        timeBoundConsents[user] = TimeBoundConsent({
            startTime: block.timestamp,
            endTime: endTime,
            consentGiven: true
        });

        // Emit event for granting consent
        emit TimeBoundConsentGranted(user, block.timestamp, endTime);
    }

    // Function to revoke time-bound consent from a user
    function revokeTimeBoundConsent(address user) external onlyOwner {
        require(user != address(0), "TimeBoundConsentManager: Invalid user address");

        // Revoke the consent
        delete timeBoundConsents[user];

        // Emit event for revoking consent
        emit TimeBoundConsentRevoked(user);
    }

    // Function to check if time-bound consent is granted for a user
    function hasTimeBoundConsent(address user) external view returns (bool) {
        return timeBoundConsents[user].consentGiven;
    }

    // Function to check if time-bound consent is still valid for a user
    function isTimeBoundConsentValid(address user) external view returns (bool) {
        TimeBoundConsent memory consent = timeBoundConsents[user];
        return consent.consentedGiven && block.timestamp <= consent.endTime;
    }

    // Function to get the expiration time of a user's time-bound consent
    function getTimeBoundConsentExpiration(address user) external view returns (uint256) {
        return timeBoundConsents[user].endTime;
    }

    // Optional: Function to track and record the time-bound consent history for auditing
    function getTimeBoundConsentHistory(address user) external view returns (uint256 startTime, uint256 endTime, bool consentGiven) {
        TimeBoundConsent memory consent = timeBoundConsents[user];
        return (consent.startTime, consent.endTime, consent.consentedGiven);
    }
}
