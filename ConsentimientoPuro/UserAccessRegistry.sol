// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/structs/EnumerableSet.sol";

// Interface for Role-based Access Manager
interface IRoleBasedAccessManager {
    function assignRole(address account, bytes32 role) external;
    function revokeRole(address account, bytes32 role) external;
    function hasRole(address account, bytes32 role) external view returns (bool);
}

contract UserAccessRegistry is Ownable {
    using EnumerableSet for EnumerableSet.AddressSet;

    // External contract reference
    IRoleBasedAccessManager public roleManager;

    // Mapping to store users
    mapping(address => bool) public registeredUsers;

    // Set of registered users
    EnumerableSet.AddressSet private userList;

    // Events
    event UserRegistered(address indexed user);
    event UserDeregistered(address indexed user);
    event RoleAssigned(address indexed user, bytes32 role);
    event RoleRevoked(address indexed user, bytes32 role);
    event RoleManagerUpdated(address indexed newRoleManager);

    // Constructor
    constructor(address _roleManager) {
        roleManager = IRoleBasedAccessManager(_roleManager);
    }

    // Function to register a new user
    function registerUser(address user) external onlyOwner {
        require(!registeredUsers[user], "UserAccessRegistry: User already registered");

        registeredUsers[user] = true;
        userList.add(user);

        emit UserRegistered(user);
    }

    // Function to deregister a user
    function deregisterUser(address user) external onlyOwner {
        require(registeredUsers[user], "UserAccessRegistry: User not registered");

        registeredUsers[user] = false;
        userList.remove(user);

        emit UserDeregistered(user);
    }

    // Function to check if a user is registered
    function isUserRegistered(address user) external view returns (bool) {
        return registeredUsers[user];
    }

    // Function to assign a role to a user
    function assignRole(address user, bytes32 role) external onlyOwner {
        require(registeredUsers[user], "UserAccessRegistry: User not registered");

        roleManager.assignRole(user, role);
        emit RoleAssigned(user, role);
    }

    // Function to revoke a role from a user
    function revokeRole(address user, bytes32 role) external onlyOwner {
        require(registeredUsers[user], "UserAccessRegistry: User not registered");

        roleManager.revokeRole(user, role);
        emit RoleRevoked(user, role);
    }

    // Function to check if a user has a specific role
    function hasRole(address user, bytes32 role) external view returns (bool) {
        return roleManager.hasRole(user, role);
    }

    // Function to update the Role Manager contract address
    function updateRoleManager(address newRoleManager) external onlyOwner {
        roleManager = IRoleBasedAccessManager(newRoleManager);
        emit RoleManagerUpdated(newRoleManager);
    }

    // Function to get the list of all registered users
    function getRegisteredUsers() external view returns (address[] memory) {
        return userList.values();
    }
}
