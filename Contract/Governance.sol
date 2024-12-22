// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/utils/math/SafeMath.sol";
import "@openzeppelin/contracts/security/Pausable.sol";

contract Governance is AccessControl, Pausable {
    using SafeMath for uint256;

    bytes32 public constant CHAIRPERSON_ROLE = keccak256("CHAIRPERSON_ROLE");
    bytes32 public constant VOTER_ROLE = keccak256("VOTER_ROLE");
    
    uint256 public proposalCount;
    uint256 public votingFee; // Fee in BNB for proposal creation
    uint256 public rewardAmount; // Incentive for voters

    uint256 public dynamicFeeRate = 3.8; // Fee rate in percentage for transaction
    address public feeRecipient; // Fee recipient address

    struct Proposal {
        string description;
        uint256 startTime;
        uint256 endTime;
        uint256 yesVotes;
        uint256 noVotes;
        address proposer;
        bool executed;
    }

    mapping(uint256 => Proposal) public proposals;
    mapping(uint256 => mapping(address => bool)) public hasVoted;

    IERC20 public token; // Governance token

    event ProposalCreated(uint256 indexed proposalId, address indexed proposer, string description);
    event Voted(uint256 indexed proposalId, address indexed voter, bool vote);
    event ProposalExecuted(uint256 indexed proposalId, bool successful);
    event FeeUpdated(uint256 newFeeRate);

    constructor(address _tokenAddress, uint256 _votingFee, uint256 _rewardAmount, address _feeRecipient) {
        require(_tokenAddress != address(0), "Invalid token address");
        token = IERC20(_tokenAddress);
        _setupRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _setupRole(CHAIRPERSON_ROLE, msg.sender);
        votingFee = _votingFee;
        rewardAmount = _rewardAmount;
        feeRecipient = _feeRecipient;
    }

    modifier onlyRoleOrAdmin(bytes32 role) {
        require(
            hasRole(role, msg.sender) || hasRole(DEFAULT_ADMIN_ROLE, msg.sender),
            "Access denied"
        );
        _;
    }

    // Create proposal with a fee
    function createProposal(string memory _description, uint256 _duration) external payable onlyRole(CHAIRPERSON_ROLE) {
        require(msg.value >= votingFee, "Insufficient fee for proposal creation");
        require(_duration > 0, "Duration must be greater than zero");

        proposalCount++;
        uint256 proposalId = proposalCount;

        proposals[proposalId] = Proposal({
            description: _description,
            startTime: block.timestamp,
            endTime: block.timestamp + _duration,
            yesVotes: 0,
            noVotes: 0,
            proposer: msg.sender,
            executed: false
        });

        emit ProposalCreated(proposalId, msg.sender, _description);
    }

    // Voting function with fee deduction
    function vote(uint256 _proposalId, bool _vote) external onlyRole(VOTER_ROLE) {
        Proposal storage proposal = proposals[_proposalId];

        require(block.timestamp >= proposal.startTime, "Voting not started");
        require(block.timestamp <= proposal.endTime, "Voting ended");
        require(!hasVoted[_proposalId][msg.sender], "Already voted");

        // Deduct fee from voter for voting
        uint256 fee = calculateFee(rewardAmount);
        uint256 rewardAfterFee = rewardAmount.sub(fee);

        // Transfer fee to feeRecipient
        require(token.transfer(feeRecipient, fee), "Fee transfer failed");
        
        hasVoted[_proposalId][msg.sender] = true;

        if (_vote) {
            proposal.yesVotes++;
        } else {
            proposal.noVotes++;
        }

        // Reward voter after fee
        require(token.transfer(msg.sender, rewardAfterFee), "Reward transfer failed");

        emit Voted(_proposalId, msg.sender, _vote);
    }

    // Execute proposal after voting ends
    function executeProposal(uint256 _proposalId) external onlyRoleOrAdmin(CHAIRPERSON_ROLE) {
        Proposal storage proposal = proposals[_proposalId];

        require(block.timestamp > proposal.endTime, "Voting not ended");
        require(!proposal.executed, "Proposal already executed");

        proposal.executed = true;

        bool successful = proposal.yesVotes > proposal.noVotes;

        emit ProposalExecuted(_proposalId, successful);
    }

    // Set the fee for proposal creation
    function setVotingFee(uint256 _newFee) external onlyRole(DEFAULT_ADMIN_ROLE) {
        votingFee = _newFee;
    }

    // Set the reward amount for voters
    function setRewardAmount(uint256 _newReward) external onlyRole(DEFAULT_ADMIN_ROLE) {
        rewardAmount = _newReward;
    }

    // Add a new voter
    function addVoter(address _voter) external onlyRole(DEFAULT_ADMIN_ROLE) {
        grantRole(VOTER_ROLE, _voter);
    }

    // Remove an existing voter
    function removeVoter(address _voter) external onlyRole(DEFAULT_ADMIN_ROLE) {
        revokeRole(VOTER_ROLE, _voter);
    }

    // Withdraw collected fees (BNB)
    function withdrawFees(address payable _to) external onlyRole(DEFAULT_ADMIN_ROLE) {
        require(_to != address(0), "Invalid address");
        _to.transfer(address(this).balance);
    }

    // Set dynamic fee rate for transaction
    function setDynamicFee(uint256 newFeeRate) external onlyRole(DEFAULT_ADMIN_ROLE) {
        dynamicFeeRate = newFeeRate;
        emit FeeUpdated(newFeeRate);
    }

    // Calculate fee based on dynamic fee rate
    function calculateFee(uint256 amount) internal view returns (uint256) {
        return amount.mul(dynamicFeeRate).div(100);
    }

    // Pause contract in emergency
    function pause() external onlyRole(DEFAULT_ADMIN_ROLE) {
        _pause();
    }

    // Unpause contract after emergency
    function unpause() external onlyRole(DEFAULT_ADMIN_ROLE) {
        _unpause();
    }
}
