// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/security/Pausable.sol";

contract PrivacyConsentManager is AccessControl, Pausable {
    // Roles
    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");
    bytes32 public constant AUDITOR_ROLE = keccak256("AUDITOR_ROLE");

    // Consent structure
    struct Consent {
        bool granted;
        uint256 timestamp;
    }

    // Consent history
    struct ConsentHistory {
        address user;
        bool granted;
        uint256 timestamp;
    }

    mapping(address => Consent) private _userConsents;
    ConsentHistory[] private _consentHistories;

    // Multi-signature approvals for admin actions
    struct MultiSigApproval {
        uint256 approvalCount;
        mapping(address => bool) approvals;
        bool executed;
    }

    mapping(bytes32 => MultiSigApproval) private _multiSigRequests;
    uint256 public requiredApprovals;

    // Multi-chain fee configuration
    mapping(uint256 => uint256) public networkFees;

    // Reward system
    mapping(address => uint256) private _userRewards;
    uint256 public rewardThreshold;
    uint256 public rewardPercentage;

    // Events
    event ConsentUpdated(address indexed user, bool granted, uint256 timestamp);
    event ConsentAudited(address indexed user, bool granted, uint256 timestamp);
    event RewardIssued(address indexed user, uint256 amount);
    event MultiSigRequestCreated(bytes32 indexed requestId);
    event MultiSigRequestApproved(bytes32 indexed requestId, address approver);
    event MultiSigRequestExecuted(bytes32 indexed requestId);

    constructor(uint256 defaultFee, uint256 _requiredApprovals, uint256 _rewardThreshold, uint256 _rewardPercentage) {
        _setupRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _setupRole(ADMIN_ROLE, msg.sender);
        _setupRole(AUDITOR_ROLE, msg.sender);

        networkFees[1] = defaultFee; // Ethereum
        networkFees[137] = defaultFee; // Polygon
        networkFees[56] = defaultFee; // BSC

        requiredApprovals = _requiredApprovals;
        rewardThreshold = _rewardThreshold;
        rewardPercentage = _rewardPercentage;
    }

    // Update consent for a user
    function updateConsent(address user, bool granted) external whenNotPaused onlyRole(ADMIN_ROLE) {
        _userConsents[user] = Consent(granted, block.timestamp);
        _consentHistories.push(ConsentHistory(user, granted, block.timestamp));

        emit ConsentUpdated(user, granted, block.timestamp);
    }

    // View user consent
    function getConsent(address user) external view returns (bool, uint256) {
        Consent memory consent = _userConsents[user];
        return (consent.granted, consent.timestamp);
    }

    // View consent history
    function getConsentHistory() external view returns (ConsentHistory[] memory) {
        return _consentHistories;
    }

    // Perform audit of user consent
    function auditConsent(address user) external onlyRole(AUDITOR_ROLE) {
        Consent memory consent = _userConsents[user];
        emit ConsentAudited(user, consent.granted, consent.timestamp);
    }

    // Multi-signature request creation
    function createMultiSigRequest(bytes32 requestId) external onlyRole(ADMIN_ROLE) {
        require(!_multiSigRequests[requestId].executed, "Request already exists");
        _multiSigRequests[requestId].approvalCount = 0;

        emit MultiSigRequestCreated(requestId);
    }

    // Approve multi-signature request
    function approveMultiSigRequest(bytes32 requestId) external onlyRole(ADMIN_ROLE) {
        MultiSigApproval storage request = _multiSigRequests[requestId];
        require(!request.executed, "Request already executed");
        require(!request.approvals[msg.sender], "Already approved by this address");

        request.approvals[msg.sender] = true;
        request.approvalCount++;

        emit MultiSigRequestApproved(requestId, msg.sender);

        if (request.approvalCount >= requiredApprovals) {
            request.executed = true;
            emit MultiSigRequestExecuted(requestId);
        }
    }

    // Update network fees dynamically
    function updateNetworkFee(uint256 chainId, uint256 fee) external onlyRole(ADMIN_ROLE) {
        networkFees[chainId] = fee;
    }

    // Reward users based on their consent usage
    function issueRewards(address user) external onlyRole(ADMIN_ROLE) {
        uint256 reward = (networkFees[block.chainid] * rewardPercentage) / 100;
        if (reward > 0) {
            _userRewards[user] += reward;
            emit RewardIssued(user, reward);
        }
    }

    // Pause and unpause contract
    function pause() external onlyRole(DEFAULT_ADMIN_ROLE) {
        _pause();
    }

    function unpause() external onlyRole(DEFAULT_ADMIN_ROLE) {
        _unpause();
    }

    // Fallback function for receiving payments
    receive() external payable {}

    // Withdraw collected fees
    function withdrawFees(address payable recipient) external onlyRole(DEFAULT_ADMIN_ROLE) {
        recipient.transfer(address(this).balance);
    }
}
