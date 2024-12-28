// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/access/Ownable.sol";
import "./ConsentController.sol";
import "./PrivacyConsentManager.sol";

contract GroupConsentManager is Ownable {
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

    // Struct to store group consent information
    struct GroupConsent {
        mapping(address => bool) membersConsentGiven; // Tracks consent of group members
        ConsentPurpose purpose;
    }

    // Mapping to store consent information for each group
    mapping(uint256 => GroupConsent) private groupsConsent;

    // Mapping to keep track of the members in each group
    mapping(uint256 => address[]) private groupMembers;

    // Events
    event GroupConsentGranted(uint256 indexed groupId, ConsentPurpose purpose);
    event GroupConsentRevoked(uint256 indexed groupId, ConsentPurpose purpose);

    // Constructor to initialize the PrivacyConsentManager and ConsentController addresses
    constructor(address _privacyConsentManager, address _consentController) {
        require(_privacyConsentManager != address(0), "GroupConsentManager: Invalid PrivacyConsentManager address");
        require(_consentController != address(0), "GroupConsentManager: Invalid ConsentController address");

        privacyConsentManager = PrivacyConsentManager(_privacyConsentManager);
        consentController = ConsentController(_consentController);
    }

    // Function to create a new group and add members to the group
    function createGroup(uint256 groupId, address[] memory members, ConsentPurpose purpose) external onlyOwner {
        require(groupId > 0, "GroupConsentManager: Invalid group ID");
        require(members.length > 0, "GroupConsentManager: Group must have members");

        // Initialize the group consent structure
        groupsConsent[groupId].purpose = purpose;

        // Add members to the group
        groupMembers[groupId] = members;

        // Emit event for the creation of the group
        emit GroupConsentGranted(groupId, purpose);
    }

    // Function to grant consent for all members in a group
    function grantGroupConsent(uint256 groupId) external onlyOwner {
        GroupConsent storage groupConsent = groupsConsent[groupId];
        require(groupConsent.purpose != ConsentPurpose(0), "GroupConsentManager: Group does not exist");

        for (uint256 i = 0; i < groupMembers[groupId].length; i++) {
            address member = groupMembers[groupId][i];

            // Ensure the member has given general consent
            require(consentController.hasUserConsented(member), "GroupConsentManager: Member has not granted general consent");

            // Grant consent for the specific purpose
            groupConsent.membersConsentGiven[member] = true;
        }

        // Emit event for granting group consent
        emit GroupConsentGranted(groupId, groupConsent.purpose);
    }

    // Function to revoke consent for all members in a group
    function revokeGroupConsent(uint256 groupId) external onlyOwner {
        GroupConsent storage groupConsent = groupsConsent[groupId];
        require(groupConsent.purpose != ConsentPurpose(0), "GroupConsentManager: Group does not exist");

        for (uint256 i = 0; i < groupMembers[groupId].length; i++) {
            address member = groupMembers[groupId][i];

            // Revoke consent for the specific purpose
            groupConsent.membersConsentGiven[member] = false;
        }

        // Emit event for revoking group consent
        emit GroupConsentRevoked(groupId, groupConsent.purpose);
    }

    // Function to check if a user has consented to a group's purpose
    function hasGroupConsent(uint256 groupId, address user) external view returns (bool) {
        return groupsConsent[groupId].membersConsentGiven[user];
    }

    // Function to get all group members' consent status
    function getGroupConsentStatus(uint256 groupId) external view returns (address[] memory, bool[] memory) {
        address[] memory members = groupMembers[groupId];
        bool[] memory consentStatuses = new bool[](members.length);

        for (uint256 i = 0; i < members.length; i++) {
            consentStatuses[i] = groupsConsent[groupId].membersConsentGiven[members[i]];
        }

        return (members, consentStatuses);
    }

    // Function to check if a group exists
    function doesGroupExist(uint256 groupId) external view returns (bool) {
        return groupsConsent[groupId].purpose != ConsentPurpose(0);
    }
}

