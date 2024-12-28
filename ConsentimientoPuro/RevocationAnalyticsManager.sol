// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/access/Ownable.sol";
import "./ConsentController.sol";
import "./ThirdPartyConsentManager.sol";

contract RevocationAnalyticsManager is Ownable {
    ThirdPartyConsentManager private thirdPartyConsentManager;
    ConsentController private consentController;

    // Struct to store revocation analytics
    struct RevocationAnalytics {
        uint256 revocationCount;        // Total number of revocations for the user
        uint256 lastRevocationTimestamp; // Timestamp of the last revocation
        address lastRevokedBy;          // Address that triggered the revocation (could be the user or admin)
        string reason;                  // Reason for revocation (optional)
    }

    // Mapping to store revocation analytics for each user
    mapping(address => RevocationAnalytics) private revocationAnalytics;

    // Events
    event RevocationOccurred(address indexed user, address indexed thirdParty, uint256 timestamp, string reason);

    // Constructor to initialize the ThirdPartyConsentManager and ConsentController addresses
    constructor(address _thirdPartyConsentManager, address _consentController) {
        require(_thirdPartyConsentManager != address(0), "RevocationAnalyticsManager: Invalid ThirdPartyConsentManager address");
        require(_consentController != address(0), "RevocationAnalyticsManager: Invalid ConsentController address");

        thirdPartyConsentManager = ThirdPartyConsentManager(_thirdPartyConsentManager);
        consentController = ConsentController(_consentController);
    }

    // Function to record revocation event and update analytics
    function recordRevocation(address user, address thirdParty, string memory reason) external {
        require(user != address(0), "RevocationAnalyticsManager: Invalid user address");
        require(thirdParty != address(0), "RevocationAnalyticsManager: Invalid third-party address");
        require(consentController.hasUserConsented(user), "RevocationAnalyticsManager: User has not granted consent");

        // Check if the user has already given consent to the third party
        require(thirdPartyConsentManager.hasGivenThirdPartyConsent(user, thirdParty), "RevocationAnalyticsManager: No consent found for revocation");

        // Update revocation analytics
        RevocationAnalytics storage analytics = revocationAnalytics[user];
        analytics.revocationCount++;
        analytics.lastRevocationTimestamp = block.timestamp;
        analytics.lastRevokedBy = msg.sender; // Who triggered the revocation (could be the user or an admin)
        analytics.reason = reason;

        // Revoke the third-party consent
        thirdPartyConsentManager.revokeThirdPartyConsent(user, thirdParty);

        // Emit event for revocation
        emit RevocationOccurred(user, thirdParty, block.timestamp, reason);
    }

    // Function to get revocation analytics for a user
    function getRevocationAnalytics(address user) external view returns (uint256 revocationCount, uint256 lastRevocationTimestamp, address lastRevokedBy, string memory reason) {
        RevocationAnalytics storage analytics = revocationAnalytics[user];
        return (analytics.revocationCount, analytics.lastRevocationTimestamp, analytics.lastRevokedBy, analytics.reason);
    }

    // Function to check if a user has any revocations
    function hasRevocations(address user) external view returns (bool) {
        return revocationAnalytics[user].revocationCount > 0;
    }

    // Function to reset revocation analytics (for administrative purposes)
    function resetRevocationAnalytics(address user) external onlyOwner {
        delete revocationAnalytics[user];
    }
}
