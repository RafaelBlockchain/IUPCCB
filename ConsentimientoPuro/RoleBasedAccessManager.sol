// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/structs/EnumerableSet.sol";

contract RoleBasedAccessManager is Ownable {
    using EnumerableSet for EnumerableSet.AddressSet;

    // Define roles as constants (you can add more roles as needed)
    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");
    bytes32 public constant USER_ROLE = keccak256("USER_ROLE");
    bytes32 public constant MODERATOR_ROLE = keccak256("MODERATOR_ROLE");

    // Mapping to store roles for each address
    mapping(address => EnumerableSet.Bytes32Set) private userRoles;

    // Mapping to store the addresses for each role
    mapping(bytes32 => EnumerableSet.AddressSet) private roleMembers;

    // Events
    event RoleAssigned(address indexed user, bytes32 role);
    event RoleRevoked(address indexed user, bytes32 role);

    // Function to assign a role to a user
    function assignRole(address user, bytes32 role) external onlyOwner {
        require(user != address(0), "RoleBasedAccessManager: Invalid user address");
        require(!hasRole(user, role), "RoleBasedAccessManager: User already has this role");

        userRoles[user].add(role);
        roleMembers[role].add(user);

        emit RoleAssigned(user, role);
    }

    // Function to revoke a role from a user
    function revokeRole(address user, bytes32 role) external onlyOwner {
        require(user != address(0), "RoleBasedAccessManager: Invalid user address");
        require(hasRole(user, role), "RoleBasedAccessManager: User does not have this role");

        userRoles[user].remove(role);
        roleMembers[role].remove(user);

        emit RoleRevoked(user, role);
    }

    // Function to check if a user has a specific role
    function hasRole(address user, bytes32 role) public view returns (bool) {
        return userRoles[user].contains(role);
    }

    // Function to get the list of users with a specific role
    function getUsersByRole(bytes32 role) external view returns (address[] memory) {
        uint256 length = roleMembers[role].length();
        address[] memory users = new address[](length);

        for (uint256 i = 0; i < length; i++) {
            users[i] = roleMembers[role].at(i);
        }

        return users;
    }

    // Function to get the roles of a user
    function getRoles(address user) external view returns (bytes32[] memory) {
        uint256 length = userRoles[user].length();
        bytes32[] memory roles = new bytes32[](length);

        for (uint256 i = 0; i < length; i++) {
            roles[i] = userRoles[user].at(i);
        }

        return roles;
    }
}
