// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/structs/EnumerableSet.sol";

// Interface for managing roles and consent
interface IRoleBasedAccessManager {
    function hasRole(address account, bytes32 role) external view returns (bool);
}

// Interface for Privacy Consent Management
interface IPrivacyConsentManager {
    function getUserConsent(address user) external view returns (bool);
}

contract ConsentHub is Ownable {
    using EnumerableSet for EnumerableSet.AddressSet;

    // External contract references
    IRoleBasedAccessManager public roleManager;
    IPrivacyConsentManager public privacyConsentManager;

    // Consent data structure
    struct Consent {
        bool granted;
        uint256 timestamp;
    }

    // Mapping to store user consents
    mapping(address => Consent) public userConsents;

    // Set of users who have granted consent
    EnumerableSet.AddressSet private consentedUsers;

    // Events
    event ConsentGranted(address indexed user);
    event ConsentRevoked(address indexed user);
    event RoleManagerUpdated(address indexed newRoleManager);
    event PrivacyConsentManagerUpdated(address indexed newPrivacyConsentManager);

    // Constructor
    constructor(address _roleManager, address _privacyConsentManager) {
        roleManager = IRoleBasedAccessManager(_roleManager);
        privacyConsentManager = IPrivacyConsentManager(_privacyConsentManager);
    }

    // Modifier to check if user has consented
    modifier onlyWithConsent() {
        require(userConsents[msg.sender].granted, "ConsentHub: User has not granted consent");
        _;
    }

    // Function to grant consent for a user
    function grantConsent(address user) external onlyOwner {
        require(!userConsents[user].granted, "ConsentHub: Consent already granted");

        userConsents[user] = Consent({
            granted: true,
            timestamp: block.timestamp
        });

        consentedUsers.add(user);

        emit ConsentGranted(user);
    }

    // Function to revoke consent for a user
    function revokeConsent(address user) external onlyOwner {
        require(userConsents[user].granted, "ConsentHub: No consent to revoke");

        userConsents[user].granted = false;
        consentedUsers.remove(user);

        emit ConsentRevoked(user);
    }

    // Function to check if a user has granted consent
    function hasGrantedConsent(address user) external view returns (bool) {
        return userConsents[user].granted;
    }

    // Function to get the timestamp when consent was granted
    function getConsentTimestamp(address user) external view returns (uint256) {
        return userConsents[user].timestamp;
    }

    // Function to update the role manager contract address
    function updateRoleManager(address newRoleManager) external onlyOwner {
        roleManager = IRoleBasedAccessManager(newRoleManager);
        emit RoleManagerUpdated(newRoleManager);
    }

    // Function to update the privacy consent manager contract address
    function updatePrivacyConsentManager(address newPrivacyConsentManager) external onlyOwner {
        privacyConsentManager = IPrivacyConsentManager(newPrivacyConsentManager);
        emit PrivacyConsentManagerUpdated(newPrivacyConsentManager);
    }

    // Check if a user is allowed to access based on roles and consent
    function canAccess(address user, bytes32 role) external view returns (bool) {
        return roleManager.hasRole(user, role) && userConsents[user].granted;
    }

    // Function to get the list of all users who have granted consent
    function getConsentedUsers() external view returns (address[] memory) {
        return consentedUsers.values();
    }
}
