// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

interface IOracle {
    function getPrice() external view returns (uint256);
}

interface IGovernance {
    function proposeChange(string memory proposal) external;
    function voteOnProposal(uint256 proposalId, bool vote) external;
}

contract MultiChainFeeManager {
    address public owner;
    uint256 public feeRate; // 3.8% fee
    address public oracle;
    address public governance;

    mapping(address => uint256) public feesPaid;
    mapping(address => bool) public isAuthorized;

    event FeePaid(address indexed user, uint256 amount);
    event FeeRateChanged(uint256 newFeeRate);
    event TransactionFailed(address indexed user, string reason);
    event Refund(address indexed user, uint256 amount);
    event ProposalCreated(uint256 proposalId, string proposal);
    event VoteCasted(uint256 proposalId, address indexed voter, bool vote);

    modifier onlyOwner() {
        require(msg.sender == owner, "Not the owner");
        _;
    }

    modifier onlyAuthorized() {
        require(isAuthorized[msg.sender], "Not authorized");
        _;
    }

    constructor(address _oracle, address _governance) {
        owner = msg.sender;
        feeRate = 380; // 3.8%
        oracle = _oracle;
        governance = _governance;
    }

    function setFeeRate(uint256 newFeeRate) external onlyOwner {
        feeRate = newFeeRate;
        emit FeeRateChanged(newFeeRate);
    }

    function payFee(address user) external payable onlyAuthorized {
        uint256 feeAmount = msg.value * feeRate / 10000; // 3.8% fee
        feesPaid[user] += feeAmount;
        emit FeePaid(user, feeAmount);
    }

    function requestPriceFromOracle() external view returns (uint256) {
        return IOracle(oracle).getPrice();
    }

    function createProposal(string memory proposal) external onlyOwner {
        uint256 proposalId = IGovernance(governance).proposeChange(proposal);
        emit ProposalCreated(proposalId, proposal);
    }

    function voteOnProposal(uint256 proposalId, bool vote) external onlyAuthorized {
        IGovernance(governance).voteOnProposal(proposalId, vote);
        emit VoteCasted(proposalId, msg.sender, vote);
    }

    function refund(address user, uint256 amount) external onlyOwner {
        require(feesPaid[user] >= amount, "Insufficient fee paid");
        payable(user).transfer(amount);
        feesPaid[user] -= amount;
        emit Refund(user, amount);
    }

    function reportTransactionFailure(address user, string memory reason) external onlyAuthorized {
        emit TransactionFailed(user, reason);
    }

    function verifyCompliance(address user) external view returns (bool) {
        // Simulate a regulatory check
        return true;
    }

    function logActivity(address user, string memory activity) external onlyAuthorized {
        // Log activity for auditing purposes
    }

    function authorizeUser(address user) external onlyOwner {
        isAuthorized[user] = true;
    }

    function revokeAuthorization(address user) external onlyOwner {
        isAuthorized[user] = false;
    }

    receive() external payable {}
}
