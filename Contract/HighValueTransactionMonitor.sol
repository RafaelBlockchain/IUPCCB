// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

interface ITokenBridge {
    function bridge(address token, uint256 amount, address recipient) external;
}

contract HighValueTransactionMonitor {
    address public admin;
    uint256 public threshold;
    address public feeCollector;
    ITokenBridge public tokenBridge;
    
    event HighValueTransaction(address indexed sender, address indexed receiver, uint256 amount, string chain);
    event FeeCollected(address indexed collector, uint256 feeAmount);
    event ThresholdUpdated(uint256 newThreshold);
    
    modifier onlyAdmin() {
        require(msg.sender == admin, "Not an admin");
        _;
    }

    constructor(address _admin, address _feeCollector, address _tokenBridge) {
        admin = _admin;
        feeCollector = _feeCollector;
        tokenBridge = ITokenBridge(_tokenBridge);
        threshold = 1000 ether; // Default threshold set to 1000 ETH
    }

    // Receives Ether payments
    receive() external payable {}

    // Monitor transactions above the threshold
    function monitorTransaction(address receiver, uint256 amount) public payable {
        require(amount > 0, "Amount must be greater than 0");
        string memory chain = "Ethereum";  // Default chain (can be dynamic based on the network)

        if (msg.value >= threshold) {
            emit HighValueTransaction(msg.sender, receiver, amount, chain);
        }

        uint256 fee = calculateFee(amount);
        require(msg.value >= fee, "Insufficient fee");
        (bool sent, ) = feeCollector.call{value: fee}("");
        require(sent, "Failed to send fee");

        emit FeeCollected(feeCollector, fee);
    }

    // Calculates the transaction fee (3.8% for ETH transactions)
    function calculateFee(uint256 amount) public pure returns (uint256) {
        return (amount * 38) / 1000; // 3.8% fee
    }

    // Allows the admin to withdraw funds
    function withdraw(address payable recipient, uint256 amount) external onlyAdmin {
        require(address(this).balance >= amount, "Insufficient balance");
        (bool success, ) = recipient.call{value: amount}("");
        require(success, "Withdrawal failed");
    }

    // Update the threshold dynamically
    function updateThreshold(uint256 newThreshold) external onlyAdmin {
        threshold = newThreshold;
        emit ThresholdUpdated(newThreshold);
    }

    // Add support for other tokens (ERC-20, BEP-20)
    function monitorTokenTransaction(address token, address receiver, uint256 amount) external {
        require(amount > 0, "Amount must be greater than 0");

        if (amount >= threshold) {
            emit HighValueTransaction(msg.sender, receiver, amount, "Token");
        }

        uint256 fee = calculateFee(amount);
        require(IERC20(token).transferFrom(msg.sender, feeCollector, fee), "Fee transfer failed");

        emit FeeCollected(feeCollector, fee);
    }

    // Utility to interact with other blockchains (for multi-chain infrastructure)
    function bridgeTokens(address token, uint256 amount, address recipient) external onlyAdmin {
        tokenBridge.bridge(token, amount, recipient);
    }

    // Get the contract's current balance (Ether or token)
    function getBalance() external view returns (uint256) {
        return address(this).balance;
    }
}

interface IERC20 {
    function transferFrom(address sender, address recipient, uint256 amount) external returns (bool);
}
