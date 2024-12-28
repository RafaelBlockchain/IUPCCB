// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import "@openzeppelin/contracts/access/AccessControl.sol";

interface IConsent {
    function registerConsent(address user, bytes32 consentType, string memory details) external;
    function revokeConsent(address user, bytes32 consentType) external;
    function getConsent(address user, bytes32 consentType) external view returns (bool);
}

contract ConsentHub is AccessControl {
    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");

    mapping(bytes32 => address) public consentContracts;

    event ConsentRegistered(address indexed user, bytes32 consentType, string details);
    event ConsentRevoked(address indexed user, bytes32 consentType);

    constructor() {
        _setupRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _setupRole(ADMIN_ROLE, msg.sender);
    }

    function setConsentContract(bytes32 consentType, address contractAddress) external onlyRole(ADMIN_ROLE) {
        consentContracts[consentType] = contractAddress;
    }

    function registerConsent(bytes32 consentType, string memory details) external {
        address contractAddress = consentContracts[consentType];
        require(contractAddress != address(0), "Consent type not supported");

        IConsent(contractAddress).registerConsent(msg.sender, consentType, details);
        emit ConsentRegistered(msg.sender, consentType, details);
    }

    function revokeConsent(bytes32 consentType) external {
        address contractAddress = consentContracts[consentType];
        require(contractAddress != address(0), "Consent type not supported");

        IConsent(contractAddress).revokeConsent(msg.sender, consentType);
        emit ConsentRevoked(msg.sender, consentType);
    }

    function getConsent(bytes32 consentType) external view returns (bool) {
        address contractAddress = consentContracts[consentType];
        require(contractAddress != address(0), "Consent type not supported");

        return IConsent(contractAddress).getConsent(msg.sender, consentType);
    }
}
