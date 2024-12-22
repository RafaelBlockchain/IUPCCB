// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";
import "@openzeppelin/contracts/utils/structs/EnumerableSet.sol";

contract StakeholderAccessControl is Ownable, ReentrancyGuard {
    using EnumerableSet for EnumerableSet.AddressSet;

    // Multi-chain support (Ethereum, Polygon, BSC)
    enum Chain { Ethereum, Polygon, BSC }
    Chain public currentChain;

    // Fee configuration
    uint256 public constant USAGE_FEE = 0.07 ether;
    address public feeRecipient;

    // Stakeholder data
    EnumerableSet.AddressSet private stakeholders;
    mapping(address => uint256) public stakeholderAccessExpiry;
    mapping(address => string) public stakeholderRoles;

    // Audit log
    event AuditLog(address indexed user, string action, uint256 timestamp);

    // Events
    event StakeholderAdded(address indexed stakeholder);
    event StakeholderRemoved(address indexed stakeholder);
    event AccessGranted(address indexed stakeholder, uint256 expiry);
    event FeeUpdated(address indexed recipient, uint256 newFee);
    event ChainUpdated(Chain newChain);

    // Modifiers
    modifier onlyStakeholder() {
        require(stakeholders.contains(msg.sender), "Not a stakeholder");
        _;
    }

    modifier hasPaidFee() {
        require(msg.value >= USAGE_FEE, "Insufficient fee");
        _;
    }

    modifier rateLimited() {
        // Example rate-limiting logic can go here
        _;
    }

    constructor(Chain _chain) {
        currentChain = _chain;
        feeRecipient = owner(); // Default fee recipient is contract owner
    }

    // Add a stakeholder with optional expiry and role
    function addStakeholder(address _stakeholder, uint256 _expiry, string memory _role) external onlyOwner {
        require(_stakeholder != address(0), "Invalid address");
        require(stakeholders.add(_stakeholder), "Already a stakeholder");
        stakeholderAccessExpiry[_stakeholder] = _expiry;
        stakeholderRoles[_stakeholder] = _role;
        emit StakeholderAdded(_stakeholder);
        emit AuditLog(msg.sender, "Add Stakeholder", block.timestamp);
    }

    // Remove a stakeholder
    function removeStakeholder(address _stakeholder) external onlyOwner {
        require(stakeholders.remove(_stakeholder), "Not a stakeholder");
        delete stakeholderAccessExpiry[_stakeholder];
        delete stakeholderRoles[_stakeholder];
        emit StakeholderRemoved(_stakeholder);
        emit AuditLog(msg.sender, "Remove Stakeholder", block.timestamp);
    }

    // Grant access temporarily to a stakeholder
    function grantTemporaryAccess(address _stakeholder, uint256 _expiry) external onlyOwner {
        require(_stakeholder != address(0), "Invalid address");
        stakeholderAccessExpiry[_stakeholder] = _expiry;
        emit AccessGranted(_stakeholder, _expiry);
        emit AuditLog(msg.sender, "Grant Temporary Access", block.timestamp);
    }

    // Update fee recipient
    function updateFeeRecipient(address _newRecipient) external onlyOwner {
        require(_newRecipient != address(0), "Invalid address");
        feeRecipient = _newRecipient;
        emit FeeUpdated(_newRecipient, USAGE_FEE);
        emit AuditLog(msg.sender, "Update Fee Recipient", block.timestamp);
    }

    // Use the contract (pay the fee and rate-limiting checks)
    function useContract() external payable onlyStakeholder hasPaidFee rateLimited nonReentrant {
        require(block.timestamp <= stakeholderAccessExpiry[msg.sender], "Access expired");

        // Transfer the fee
        (bool success, ) = feeRecipient.call{value: msg.value}("");
        require(success, "Fee transfer failed");

        // Emit usage log
        emit AuditLog(msg.sender, "Use Contract", block.timestamp);

        // Logic for contract usage goes here
    }

    // Get all stakeholders
    function getAllStakeholders() external view returns (address[] memory) {
        return stakeholders.values();
    }

    // Check if an address is a stakeholder
    function isStakeholder(address _stakeholder) external view returns (bool) {
        return stakeholders.contains(_stakeholder);
    }

    // Update chain context
    function updateChain(Chain _newChain) external onlyOwner {
        currentChain = _newChain;
        emit ChainUpdated(_newChain);
        emit AuditLog(msg.sender, "Update Chain", block.timestamp);
    }

    // Role-based permissions check
    function hasRole(address _stakeholder, string memory _role) public view returns (bool) {
        return keccak256(abi.encodePacked(stakeholderRoles[_stakeholder])) == keccak256(abi.encodePacked(_role));
    }

    // Extend access dynamically
    function extendAccess(address _stakeholder, uint256 _additionalTime) external onlyOwner {
        require(stakeholders.contains(_stakeholder), "Not a stakeholder");
        stakeholderAccessExpiry[_stakeholder] += _additionalTime;
        emit AuditLog(msg.sender, "Extend Access", block.timestamp);
    }

    // Penalty mechanism: Remove stakeholder temporarily
    function penalizeStakeholder(address _stakeholder, uint256 _suspensionTime) external onlyOwner {
        require(stakeholders.contains(_stakeholder), "Not a stakeholder");
        stakeholderAccessExpiry[_stakeholder] = block.timestamp + _suspensionTime;
        emit AuditLog(msg.sender, "Penalize Stakeholder", block.timestamp);
    }

    // Enable payments in tokens (placeholder for actual token integration)
    function payWithToken(address token, uint256 amount) external {
        // Token transfer logic goes here
        emit AuditLog(msg.sender, "Pay With Token", block.timestamp);
    }

    // Fallback function
    receive() external payable {
        revert("Direct transfers not allowed");
    }
}
