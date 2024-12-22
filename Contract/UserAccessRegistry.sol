// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/security/Pausable.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";

contract UserAccessRegistry is AccessControl, Pausable {
    // Roles
    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");
    bytes32 public constant USER_ROLE = keccak256("USER_ROLE");
    bytes32 public constant SUPER_ADMIN_ROLE = keccak256("SUPER_ADMIN_ROLE");

    // Structs for user data
    struct UserRole {
        bytes32 role;
        uint256 expiration; // Timestamp for role expiration
    }

    struct UserHistory {
        address user;
        bytes32 role;
        uint256 timestamp;
        string action;
    }

    mapping(address => UserRole) private _userRoles;
    UserHistory[] private _roleChanges;

    IERC20 public iupccbToken;
    uint256 public registrationFee;
    uint256 public discountThreshold;
    uint256 public discountPercentage;

    // The fee in BNB
    uint256 public constant FEE_BNB = 0.07 ether;

    event RoleAssigned(address indexed user, bytes32 role, uint256 expiration);
    event RoleRevoked(address indexed user, bytes32 role);
    event RoleUpdated(address indexed user, bytes32 role, uint256 expiration);
    event FeePaid(address indexed user, uint256 amount);
    event RecoveryRequest(address indexed user, uint256 timestamp);

    constructor(address tokenAddress, uint256 _registrationFee, uint256 _discountThreshold, uint256 _discountPercentage) {
        _setupRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _setupRole(SUPER_ADMIN_ROLE, msg.sender);

        iupccbToken = IERC20(tokenAddress);
        registrationFee = _registrationFee;
        discountThreshold = _discountThreshold;
        discountPercentage = _discountPercentage;
    }

    // Assign roles with expiration
    function assignRole(address user, bytes32 role, uint256 duration) external onlyRole(ADMIN_ROLE) whenNotPaused {
        require(duration > 0, "Duration must be greater than zero");
        uint256 expiration = block.timestamp + duration;
        _userRoles[user] = UserRole(role, expiration);
        _roleChanges.push(UserHistory(user, role, block.timestamp, "Assigned"));

        emit RoleAssigned(user, role, expiration);
    }

    // Revoke roles
    function revokeRole(address user) external onlyRole(ADMIN_ROLE) whenNotPaused {
        bytes32 currentRole = _userRoles[user].role;
        delete _userRoles[user];
        _roleChanges.push(UserHistory(user, currentRole, block.timestamp, "Revoked"));

        emit RoleRevoked(user, currentRole);
    }

    // Update roles with new expiration
    function updateRole(address user, uint256 newDuration) external onlyRole(ADMIN_ROLE) whenNotPaused {
        require(newDuration > 0, "Duration must be greater than zero");
        require(_userRoles[user].role != 0, "Role not assigned");

        uint256 newExpiration = block.timestamp + newDuration;
        _userRoles[user].expiration = newExpiration;
        _roleChanges.push(UserHistory(user, _userRoles[user].role, block.timestamp, "Updated"));

        emit RoleUpdated(user, _userRoles[user].role, newExpiration);
    }

    // Pay registration fee in IUPCCB token
    function payRegistrationFee() external payable whenNotPaused {
        uint256 fee = registrationFee;
        if (iupccbToken.balanceOf(msg.sender) >= discountThreshold) {
            fee = (fee * (100 - discountPercentage)) / 100;
        }

        // Deduct registration fee
        require(iupccbToken.transferFrom(msg.sender, address(this), fee), "Fee payment failed");

        // Deduct BNB fee
        require(msg.value >= FEE_BNB, "Insufficient BNB fee for registration");

        emit FeePaid(msg.sender, fee);
    }

    // View role and expiration
    function getUserRole(address user) external view returns (bytes32, uint256) {
        UserRole memory role = _userRoles[user];
        return (role.role, role.expiration);
    }

    // View role history
    function getRoleHistory() external view returns (UserHistory[] memory) {
        return _roleChanges;
    }

    // Recover access through multi-signature approval (Placeholder)
    function requestAccessRecovery() external whenNotPaused {
        emit RecoveryRequest(msg.sender, block.timestamp);
        // Logic for decentralized recovery to be added
    }

    // Pause and unpause the contract
    function pause() external onlyRole(SUPER_ADMIN_ROLE) {
        _pause();
    }

    function unpause() external onlyRole(SUPER_ADMIN_ROLE) {
        _unpause();
    }

    // Fallback for receiving native tokens
    receive() external payable {}

    // Withdraw collected fees
    function withdrawFees(address recipient) external onlyRole(SUPER_ADMIN_ROLE) {
        uint256 balance = address(this).balance;
        payable(recipient).transfer(balance);
    }
}
