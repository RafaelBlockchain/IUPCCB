// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/security/Pausable.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/utils/Context.sol";
import "@openzeppelin/contracts/utils/math/SafeMath.sol";

interface IDataValidator {
    function validateData(address user, string memory dataHash) external returns (bool);
}

contract DataGovernanceHub is AccessControl, Pausable {
    using SafeMath for uint256;

    // Roles
    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");
    bytes32 public constant USER_ROLE = keccak256("USER_ROLE");
    bytes32 public constant SUPER_ADMIN_ROLE = keccak256("SUPER_ADMIN_ROLE");

    // Fee for usage
    uint256 public constant USAGE_FEE = 0.07 ether; // 0.07 BNB for usage (adjustable based on chain)
    uint256 public feeThreshold = 100 * 10**18; // Amount of tokens for fee discounts
    uint256 public discountPercentage = 10; // Discount in percentage

    // External Validator
    IDataValidator public dataValidator;

    // Event declarations
    event DataRegistered(address indexed user, string dataHash);
    event DataValidationFailed(address indexed user, string dataHash);
    event FeePaid(address indexed user, uint256 amount);
    event RecoveryRequest(address indexed user, uint256 timestamp);
    event RoleAssigned(address indexed user, bytes32 role);
    event RoleRevoked(address indexed user, bytes32 role);

    // Modifier to check fee payment
    modifier checkFeePayment() {
        uint256 fee = USAGE_FEE;
        if (IERC20(address(this)).balanceOf(msg.sender) >= feeThreshold) {
            fee = fee.sub(fee.mul(discountPercentage).div(100)); // Apply discount if threshold is met
        }
        require(msg.value >= fee, "Insufficient fee for operation");
        emit FeePaid(msg.sender, fee);
        _;
    }

    constructor(address _dataValidator) {
        _setupRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _setupRole(SUPER_ADMIN_ROLE, msg.sender);
        dataValidator = IDataValidator(_dataValidator);
    }

    // Function to register data with validation
    function registerData(string memory dataHash) external checkFeePayment whenNotPaused {
        bool isValid = dataValidator.validateData(msg.sender, dataHash);
        if (isValid) {
            emit DataRegistered(msg.sender, dataHash);
        } else {
            emit DataValidationFailed(msg.sender, dataHash);
            revert("Data validation failed.");
        }
    }

    // Function to pause the contract
    function pause() external onlyRole(SUPER_ADMIN_ROLE) {
        _pause();
    }

    // Function to unpause the contract
    function unpause() external onlyRole(SUPER_ADMIN_ROLE) {
        _unpause();
    }

    // Role management (assigning and revoking roles)
    function assignRole(address user, bytes32 role) external onlyRole(ADMIN_ROLE) whenNotPaused {
        _grantRole(role, user);
        emit RoleAssigned(user, role);
    }

    function revokeRole(address user, bytes32 role) external onlyRole(ADMIN_ROLE) whenNotPaused {
        _revokeRole(role, user);
        emit RoleRevoked(user, role);
    }

    // Request access recovery (multi-signature or governance-based)
    function requestAccessRecovery() external whenNotPaused {
        emit RecoveryRequest(msg.sender, block.timestamp);
        // Placeholder for multi-signature or governance recovery logic
    }

    // Function to handle incoming native tokens (e.g., BNB on BSC)
    receive() external payable {}

    // Function to withdraw collected fees (for the admin)
    function withdrawFees(address payable recipient) external onlyRole(SUPER_ADMIN_ROLE) {
        uint256 balance = address(this).balance;
        recipient.transfer(balance);
    }

    // Function to set the fee threshold for discounts (only super admins)
    function setFeeThreshold(uint256 newThreshold) external onlyRole(SUPER_ADMIN_ROLE) {
        feeThreshold = newThreshold;
    }

    // Function to set the discount percentage (only super admins)
    function setDiscountPercentage(uint256 newDiscountPercentage) external onlyRole(SUPER_ADMIN_ROLE) {
        discountPercentage = newDiscountPercentage;
    }

    // Function to set a new data validator address (only super admins)
    function setDataValidator(address newValidator) external onlyRole(SUPER_ADMIN_ROLE) {
        dataValidator = IDataValidator(newValidator);
    }

    // View function to get the current validator address
    function getDataValidator() external view returns (address) {
        return address(dataValidator);
    }

    // Emergency function to recover access
    function emergencyRecovery(address user) external onlyRole(SUPER_ADMIN_ROLE) {
        // Placeholder for emergency recovery logic (can be more complex, like multi-signature)
        _revokeRole(USER_ROLE, user);
        _grantRole(USER_ROLE, user);
    }
}
