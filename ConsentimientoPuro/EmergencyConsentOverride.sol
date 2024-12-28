// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/access/Ownable.sol";
import "./ConsentController.sol";
import "./PrivacyConsentManager.sol";

contract EmergencyConsentOverride is Ownable {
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

    // Struct to track emergency overrides
    struct EmergencyOverride {
        bool active; // Whether the override is active
        ConsentPurpose purpose; // The specific purpose for the override
        uint256 timestamp; // Timestamp of the override action
    }

    // Mapping to store emergency overrides for each user
    mapping(address => EmergencyOverride) private emergencyOverrides;

    // Events
    event EmergencyOverrideActivated(address indexed user, ConsentPurpose purpose, uint256 timestamp);
    event EmergencyOverrideDeactivated(address indexed user, ConsentPurpose purpose, uint256 timestamp);

    // Constructor to initialize the PrivacyConsentManager and ConsentController addresses
    constructor(address _privacyConsentManager, address _consentController) {
        require(_privacyConsentManager != address(0), "EmergencyConsentOverride: Invalid PrivacyConsentManager address");
        require(_consentController != address(0), "EmergencyConsentOverride: Invalid ConsentController address");

        privacyConsentManager = PrivacyConsentManager(_privacyConsentManager);
        consentController = ConsentController(_consentController);
    }

    // Function to activate emergency override for a user
    function activateEmergencyOverride(address user, ConsentPurpose purpose) external onlyOwner {
        require(user != address(0), "EmergencyConsentOverride: Invalid user address");
        require(purpose != ConsentPurpose(0), "EmergencyConsentOverride: Invalid purpose");

        // Check if the user has consented in the first place
        require(consentController.hasUserConsented(user), "EmergencyConsentOverride: User has not granted general consent");

        // Activate the emergency override
        emergencyOverrides[user] = EmergencyOverride({
            active: true,
            purpose: purpose,
            timestamp: block.timestamp
        });

        // Emit event for emergency override activation
        emit EmergencyOverrideActivated(user, purpose, block.timestamp);
    }

    // Function to deactivate emergency override for a user
    function deactivateEmergencyOverride(address user) external onlyOwner {
        require(user != address(0), "EmergencyConsentOverride: Invalid user address");

        EmergencyOverride storage overrideData = emergencyOverrides[user];

        // Check if the emergency override is active
        require(overrideData.active, "EmergencyConsentOverride: No active override for user");

        // Deactivate the emergency override
        overrideData.active = false;

        // Emit event for emergency override deactivation
        emit EmergencyOverrideDeactivated(user, overrideData.purpose, block.timestamp);
    }

    // Function to check if emergency override is active for a user
    function isEmergencyOverrideActive(address user) external view returns (bool) {
        return emergencyOverrides[user].active;
    }

    // Function to get the details of an emergency override for a user
    function getEmergencyOverrideDetails(address user) external view returns (bool, ConsentPurpose, uint256) {
        EmergencyOverride storage overrideData = emergencyOverrides[user];
        return (overrideData.active, overrideData.purpose, overrideData.timestamp);
    }

    // Function to check if the user has an active emergency override for a specific purpose
    function hasEmergencyOverride(address user, ConsentPurpose purpose) external view returns (bool) {
        EmergencyOverride storage overrideData = emergencyOverrides[user];
        return overrideData.active && overrideData.purpose == purpose;
    }
}
