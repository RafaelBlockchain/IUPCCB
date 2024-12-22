// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/security/Pausable.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";

contract PrivacyManager is AccessControl, Pausable {
    // Roles
    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");
    bytes32 public constant USER_ROLE = keccak256("USER_ROLE");
    bytes32 public constant SUPER_ADMIN_ROLE = keccak256("SUPER_ADMIN_ROLE");

    // Fee in BNB (0.07 BNB)
    uint256 public feeInBNB = 0.07 ether;

    // Token to handle payments (e.g., IUPCCB or ERC20 tokens)
    IERC20 public iupccbToken;

    // Event declaration
    event ConsentGranted(address indexed user, string dataType, uint256 timestamp);
    event ConsentRevoked(address indexed user, string dataType, uint256 timestamp);
    event FeePaid(address indexed user, uint256 amount);
    event ConsentUpdated(address indexed user, string dataType, uint256 timestamp);

    // Struct to store privacy consent data
    struct PrivacyData {
        bool consentGranted;
        uint256 timestamp;
        uint256 expiration; // Expiration timestamp for consent
    }

    // Mapping to store user consent for different data types
    mapping(address => mapping(string => PrivacyData)) public privacyConsents;

    // History of consent changes
    mapping(address => mapping(string => uint256[])) public consentHistory;

    // Constructor to set the token for payment and initial roles
    constructor(address tokenAddress) {
        _setupRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _setupRole(SUPER_ADMIN_ROLE, msg.sender);
        iupccbToken = IERC20(tokenAddress);
    }

    // Function to grant consent for a specific data type
    function grantConsent(string memory dataType) external whenNotPaused {
        require(iupccbToken.balanceOf(msg.sender) >= feeInBNB, "Insufficient token balance for fee");

        // Transfer fee for consent grant
        require(iupccbToken.transferFrom(msg.sender, address(this), feeInBNB), "Fee payment failed");

        // Grant consent with no expiration (could be updated)
        privacyConsents[msg.sender][dataType] = PrivacyData({
            consentGranted: true,
            timestamp: block.timestamp,
            expiration: 0 // No expiration by default
        });

        // Store consent history
        consentHistory[msg.sender][dataType].push(block.timestamp);

        emit ConsentGranted(msg.sender, dataType, block.timestamp);
        emit FeePaid(msg.sender, feeInBNB);
    }

    // Function to revoke consent for a specific data type
    function revokeConsent(string memory dataType) external whenNotPaused {
        privacyConsents[msg.sender][dataType] = PrivacyData({
            consentGranted: false,
            timestamp: block.timestamp,
            expiration: 0
        });

        // Store consent history
        consentHistory[msg.sender][dataType].push(block.timestamp);

        emit ConsentRevoked(msg.sender, dataType, block.timestamp);
    }

    // Function to update consent with expiration
    function updateConsent(string memory dataType, uint256 expirationTime) external whenNotPaused {
        require(privacyConsents[msg.sender][dataType].consentGranted, "Consent not granted");

        privacyConsents[msg.sender][dataType].expiration = block.timestamp + expirationTime;

        // Store consent history
        consentHistory[msg.sender][dataType].push(block.timestamp);

        emit ConsentUpdated(msg.sender, dataType, block.timestamp);
    }

    // View function to check if a user has granted consent for a specific data type
    function checkConsent(address user, string memory dataType) external view returns (bool, uint256) {
        PrivacyData memory data = privacyConsents[user][dataType];
        return (data.consentGranted, data.expiration);
    }

    // View function to get the consent history for a user and data type
    function getConsentHistory(address user, string memory dataType) external view returns (uint256[] memory) {
        return consentHistory[user][dataType];
    }

    // Pause and unpause contract functions (Only for Super Admin)
    function pause() external onlyRole(SUPER_ADMIN_ROLE) {
        _pause();
    }

    function unpause() external onlyRole(SUPER_ADMIN_ROLE) {
        _unpause();
    }

    // Fallback function to accept ETH in case of direct payment (optional)
    receive() external payable {
        // Logic to handle ETH payments if necessary
    }

    // Withdraw collected fees to the admin
    function withdrawFees(address recipient) external onlyRole(SUPER_ADMIN_ROLE) {
        uint256 balance = address(this).balance;
        payable(recipient).transfer(balance);
    }

    // Withdraw token fees to the admin
    function withdrawTokenFees(address recipient) external onlyRole(SUPER_ADMIN_ROLE) {
        uint256 balance = iupccbToken.balanceOf(address(this));
        require(iupccbToken.transfer(recipient, balance), "Token transfer failed");
    }
}
