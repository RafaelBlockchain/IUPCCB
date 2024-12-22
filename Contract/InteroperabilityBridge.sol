// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

interface IBridge {
    function bridgeTransfer(address to, uint256 amount) external returns (bool);
}

interface IOracle {
    function getNetworkGasPrice(Network network) external view returns (uint256);
}

interface IERC20 {
    function transferFrom(address sender, address recipient, uint256 amount) external returns (bool);
    function approve(address spender, uint256 amount) external returns (bool);
}

contract ReentrancyGuard {
    bool private locked;
    
    modifier nonReentrant() {
        require(!locked, "ReentrancyGuard: reentrant call");
        locked = true;
        _;
        locked = false;
    }
}

contract InteroperabilityBridge is ReentrancyGuard {
    address public owner;
    uint256 public feePercentage = 380;  // 3.8% fee (scaled by 10000)
    address public feeRecipient;
    address public multisig;
    IOracle public oracle;

    enum Network { Ethereum, Polygon, BSC }
    Network public currentNetwork;

    mapping(Network => address) public bridgeContracts;
    mapping(Network => uint256) public networkGasPrices;
    mapping(address => bool) public validTokenContracts;

    event BridgeTransferInitiated(
        address indexed from,
        address indexed to,
        uint256 amount,
        Network fromNetwork,
        Network toNetwork,
        uint256 feeCharged
    );

    event FeeUpdated(uint256 newFeePercentage);
    event FeeRecipientUpdated(address newFeeRecipient);
    event MultisigUpdated(address newMultisig);
    event OracleUpdated(address newOracle);
    event TokenContractUpdated(address tokenAddress, bool valid);

    modifier onlyOwner() {
        require(msg.sender == owner, "Only owner can perform this action");
        _;
    }

    modifier onlyMultisig() {
        require(msg.sender == multisig, "Only multisig can perform this action");
        _;
    }

    modifier validAmount(uint256 amount) {
        require(amount > 0, "Amount must be greater than 0");
        _;
    }

    modifier onlyValidNetwork(Network network) {
        require(bridgeContracts[network] != address(0), "Bridge contract not set for target network");
        _;
    }

    modifier onlyValidToken(address token) {
        require(validTokenContracts[token], "Invalid token contract");
        _;
    }

    modifier onlyValidAddress(address addr) {
        require(addr != address(0), "Invalid address");
        _;
    }

    constructor(address _feeRecipient, address _multisig, address _oracle) {
        owner = msg.sender;
        feeRecipient = _feeRecipient;
        multisig = _multisig;
        oracle = IOracle(_oracle);
    }

    function setBridgeContract(Network network, address bridgeContract) external onlyOwner {
        bridgeContracts[network] = bridgeContract;
    }

    function setFeeRecipient(address _feeRecipient) external onlyOwner onlyValidAddress(_feeRecipient) {
        feeRecipient = _feeRecipient;
        emit FeeRecipientUpdated(_feeRecipient);
    }

    function setMultisig(address _multisig) external onlyOwner onlyValidAddress(_multisig) {
        multisig = _multisig;
        emit MultisigUpdated(_multisig);
    }

    function setFeePercentage(uint256 newFee) external onlyOwner {
        require(newFee <= 1000, "Fee cannot exceed 10%");  // Restricting max fee to 10%
        feePercentage = newFee;
        emit FeeUpdated(newFee);
    }

    function setOracle(address _oracle) external onlyOwner onlyValidAddress(_oracle) {
        oracle = IOracle(_oracle);
        emit OracleUpdated(_oracle);
    }

    function setCurrentNetwork(Network network) external onlyOwner {
        currentNetwork = network;
    }

    function addValidTokenContract(address token) external onlyOwner onlyValidAddress(token) {
        validTokenContracts[token] = true;
        emit TokenContractUpdated(token, true);
    }

    function removeValidTokenContract(address token) external onlyOwner onlyValidAddress(token) {
        validTokenContracts[token] = false;
        emit TokenContractUpdated(token, false);
    }

    function transferAcrossChains(Network toNetwork, uint256 amount) 
        external 
        payable 
        validAmount(amount) 
        onlyValidNetwork(toNetwork) 
    {
        address bridgeContract = bridgeContracts[toNetwork];

        uint256 fee = (amount * feePercentage) / 10000;
        uint256 amountAfterFee = amount - fee;

        // Transfer fee to the fee recipient
        payable(feeRecipient).transfer(fee);

        // Dynamically adjust fee based on gas price of the destination network
        uint256 gasPrice = oracle.getNetworkGasPrice(toNetwork);
        require(gasPrice > 0, "Gas price not available for the network");

        uint256 adjustedFee = (fee * gasPrice) / 100;
        uint256 finalAmountAfterFee = amount - adjustedFee;

        // Attempt to bridge the tokens (retries on failure)
        bool success = false;
        uint256 retries = 3;
        while (!success && retries > 0) {
            success = IBridge(bridgeContract).bridgeTransfer(msg.sender, finalAmountAfterFee);
            retries--;
        }
        
        require(success, "Bridge transfer failed after multiple retries");

        emit BridgeTransferInitiated(msg.sender, msg.sender, amount, currentNetwork, toNetwork, fee);
    }

    function revertTransaction(address user, uint256 amount) external onlyMultisig {
        payable(user).transfer(amount);
    }

    function emergencyWithdraw() external onlyMultisig {
        uint256 balance = address(this).balance;
        payable(owner).transfer(balance);
    }

    function generateReport() external view returns (uint256 feeCharged) {
        return feePercentage;  // Placeholder for report generation
    }

    function voteOnFeeChange(uint256 newFee) external onlyMultisig {
        require(newFee <= 1000, "Fee cannot exceed 10%");  // Limit to 10%
        setFeePercentage(newFee);
    }

    // Function to handle token transfer (ERC-20 or ERC-721)
    function transferTokenAcrossChainsWithToken(
        Network toNetwork, 
        address tokenAddress, 
        uint256 amount, 
        uint256 tokenId // For NFTs
    ) external validAmount(amount) onlyValidNetwork(toNetwork) onlyValidToken(tokenAddress) {
        address bridgeContract = bridgeContracts[toNetwork];
        uint256 fee = (amount * feePercentage) / 10000;
        uint256 amountAfterFee = amount - fee;

        // Transfer fee to the fee recipient
        payable(feeRecipient).transfer(fee);

        if (tokenId > 0) {
            // ERC-721 (NFT) transfer
            IERC721(tokenAddress).safeTransferFrom(msg.sender, bridgeContract, tokenId);
        } else {
            // ERC-20 transfer
            IERC20(tokenAddress).transferFrom(msg.sender, bridgeContract, amountAfterFee);
        }

        // Emit event
        emit BridgeTransferInitiated(msg.sender, msg.sender, amount, currentNetwork, toNetwork, fee);
    }
}

interface IERC721 {
    function safeTransferFrom(address from, address to, uint256 tokenId) external;
}
