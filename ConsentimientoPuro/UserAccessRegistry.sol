// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

contract UserAccessRegistry {
    
    address public owner;
    uint256 public constant ACCESS_FEE = 0.07 ether; // Fee for each access-related operation

    struct User {
        address userAddress;
        string role;
        bool isRegistered;
    }

    mapping(address => User) private users;
    
    event UserRegistered(address indexed user, string role);
    event UserRemoved(address indexed user);
    event RoleUpdated(address indexed user, string newRole);

    modifier onlyOwner() {
        require(msg.sender == owner, "Only the owner can execute this function.");
        _;
    }

    modifier feePaid() {
        require(msg.value == ACCESS_FEE, "Insufficient fee provided.");
        _;
    }

    constructor() {
        owner = msg.sender;
    }

    // Register a new user
    function registerUser(address _userAddress, string memory _role) external payable feePaid {
        require(!users[_userAddress].isRegistered, "User is already registered.");
        
        users[_userAddress] = User({
            userAddress: _userAddress,
            role: _role,
            isRegistered: true
        });
        
        emit UserRegistered(_userAddress, _role);
    }

    // Remove a registered user
    function removeUser(address _userAddress) external payable feePaid {
        require(users[_userAddress].isRegistered, "User is not registered.");

        delete users[_userAddress];

        emit UserRemoved(_userAddress);
    }

    // Update the role of a user
    function updateRole(address _userAddress, string memory _newRole) external payable feePaid {
        require(users[_userAddress].isRegistered, "User is not registered.");

        users[_userAddress].role = _newRole;

        emit RoleUpdated(_userAddress, _newRole);
    }

    // Check if a user is registered
    function isUserRegistered(address _userAddress) external view returns (bool) {
        return users[_userAddress].isRegistered;
    }

    // Get the role of a user
    function getUserRole(address _userAddress) external view returns (string memory) {
        require(users[_userAddress].isRegistered, "User is not registered.");
        return users[_userAddress].role;
    }

    // Withdraw funds from the contract
    function withdrawFunds() external onlyOwner {
        payable(owner).transfer(address(this).balance);
    }

    // Fallback function to accept ETH
    receive() external payable {}
}
