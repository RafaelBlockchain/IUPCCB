// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/security/Pausable.sol";
import "@openzeppelin/contracts/utils/math/SafeMath.sol";
import "@openzeppelin/contracts/utils/Address.sol";

contract TokenManager is Ownable, Pausable {
    using SafeMath for uint256;
    using Address for address;

    IERC20 public token;
    uint256 public dynamicFeeRate; // Fee rate (3.8% = 380 / 10000)
    uint256 public stakeRewardRate;
    uint256 public stakingPeriod;
    
    mapping(address => uint256) public stakes;
    mapping(address => uint256) public claimableRewards;

    // Events
    event TokensTransferred(address indexed from, address indexed to, uint256 amount);
    event TokensStaked(address indexed user, uint256 amount);
    event TokensUnstaked(address indexed user, uint256 amount);
    event RewardClaimed(address indexed user, uint256 amount);
    event DynamicFeeUpdated(uint256 newFeeRate);
    event StakingRewardRateUpdated(uint256 newRewardRate);
    event StakingPeriodUpdated(uint256 newStakingPeriod);

    // Constructor
    constructor(address tokenAddress) {
        token = IERC20(tokenAddress);
        dynamicFeeRate = 380; // 3.8% (380/10000)
    }

    // Set dynamic fee
    function setDynamicFee(uint256 newFeeRate) external onlyOwner {
        require(newFeeRate <= 1000, "Fee cannot exceed 10%");
        dynamicFeeRate = newFeeRate;
        emit DynamicFeeUpdated(newFeeRate);
    }

    // Pause contract in emergency
    function pause() external onlyOwner {
        _pause();
    }

    // Unpause contract after emergency
    function unpause() external onlyOwner {
        _unpause();
    }

    // Transfer tokens with dynamic fee
    function transferTokens(address to, uint256 amount) external whenNotPaused {
        uint256 fee = calculateFee(amount);
        uint256 amountAfterFee = amount.sub(fee);

        token.transferFrom(msg.sender, to, amountAfterFee);
        token.transferFrom(msg.sender, owner(), fee);
        
        emit TokensTransferred(msg.sender, to, amountAfterFee);
    }

    // Calculate fee based on dynamic rate
    function calculateFee(uint256 amount) internal view returns (uint256) {
        return amount.mul(dynamicFeeRate).div(10000);
    }

    // Stake tokens to earn rewards
    function stakeTokens(uint256 amount) external whenNotPaused {
        require(amount > 0, "Amount must be greater than 0");
        
        token.transferFrom(msg.sender, address(this), amount);
        stakes[msg.sender] = stakes[msg.sender].add(amount);
        
        emit TokensStaked(msg.sender, amount);
    }

    // Unstake tokens
    function unstakeTokens(uint256 amount) external whenNotPaused {
        require(stakes[msg.sender] >= amount, "Insufficient staked balance");
        
        stakes[msg.sender] = stakes[msg.sender].sub(amount);
        token.transfer(msg.sender, amount);
        
        emit TokensUnstaked(msg.sender, amount);
    }

    // Claim staking rewards
    function claimRewards() external whenNotPaused {
        uint256 reward = calculateStakingReward(msg.sender);
        require(reward > 0, "No rewards to claim");
        
        claimableRewards[msg.sender] = claimableRewards[msg.sender].add(reward);
        stakes[msg.sender] = stakes[msg.sender].add(reward); // Add rewards to staked balance

        emit RewardClaimed(msg.sender, reward);
    }

    // Calculate staking rewards for the user
    function calculateStakingReward(address user) internal view returns (uint256) {
        uint256 stakedAmount = stakes[user];
        uint256 reward = stakedAmount.mul(stakeRewardRate).div(100);
        return reward;
    }

    // Update staking reward rate
    function setStakingRewardRate(uint256 newRewardRate) external onlyOwner {
        stakeRewardRate = newRewardRate;
        emit StakingRewardRateUpdated(newRewardRate);
    }

    // Update staking period
    function setStakingPeriod(uint256 newStakingPeriod) external onlyOwner {
        stakingPeriod = newStakingPeriod;
        emit StakingPeriodUpdated(newStakingPeriod);
    }

    // Whitelist address for certain operations (if required)
    mapping(address => bool) public isWhitelisted;

    modifier onlyWhitelisted() {
        require(isWhitelisted[msg.sender], "Not whitelisted");
        _;
    }

    function addToWhitelist(address account) external onlyOwner {
        isWhitelisted[account] = true;
    }

    function removeFromWhitelist(address account) external onlyOwner {
        isWhitelisted[account] = false;
    }

    // Reflection mechanism (optional, if applicable)
    function reflect(address to, uint256 amount) internal {
        uint256 fee = calculateFee(amount);
        uint256 amountAfterFee = amount.sub(fee);

        token.transferFrom(msg.sender, to, amountAfterFee);
        token.transferFrom(msg.sender, owner(), fee);

        emit TokensTransferred(msg.sender, to, amountAfterFee);
    }

    // Report generation (for auditing)
    function generateReport(address account) external view returns (string memory) {
        uint256 balance = token.balanceOf(account);
        uint256 stakedBalance = stakes[account];
        uint256 rewards = claimableRewards[account];
        
        return string(abi.encodePacked(
            "Account: ", account,
            "\nBalance: ", uint2str(balance),
            "\nStaked: ", uint2str(stakedBalance),
            "\nRewards: ", uint2str(rewards)
        ));
    }

    // Helper function to convert uint to string (for report)
    function uint2str(uint256 _i) internal pure returns (string memory _uintAsString) {
        if (_i == 0) {
            return "0";
        }
        uint256 j = _i;
        uint256 len;
        while (j != 0) {
            len++;
            j /= 10;
        }
        bytes memory bstr = new bytes(len);
        uint256 k = len;
        j = _i;
        while (j != 0) {
            bstr[--k] = bytes1(uint8(48 + j % 10));
            j /= 10;
        }
        return string(bstr);
    }
}
