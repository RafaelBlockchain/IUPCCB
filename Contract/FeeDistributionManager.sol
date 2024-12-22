// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/utils/math/SafeMath.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@chainlink/contracts/src/v0.8/interfaces/AggregatorV3Interface.sol";

contract FeeDistributionManager is AccessControl {
    using SafeMath for uint256;

    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");
    bytes32 public constant AUDITOR_ROLE = keccak256("AUDITOR_ROLE");

    address public feeReceiver;
    uint256 public feePercentage;
    AggregatorV3Interface internal priceFeed;

    // Event logs
    event FeeDistributed(address indexed receiver, uint256 amount);
    event FeeAdjusted(uint256 oldFee, uint256 newFee);
    event PaymentSent(address indexed recipient, uint256 amount);

    constructor(address _feeReceiver, uint256 _initialFee, address _priceFeed) {
        _setupRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _setupRole(ADMIN_ROLE, msg.sender);
        feeReceiver = _feeReceiver;
        feePercentage = _initialFee;
        priceFeed = AggregatorV3Interface(_priceFeed);
    }

    modifier onlyAdmin() {
        require(hasRole(ADMIN_ROLE, msg.sender), "Only admin can call this");
        _;
    }

    modifier onlyAuditor() {
        require(hasRole(AUDITOR_ROLE, msg.sender), "Only auditor can call this");
        _;
    }

    // Function to adjust fee dynamically based on market data (oracles)
    function adjustFee() public {
        // Example: Fetching the latest price from the oracle (just a placeholder)
        (
            ,int price,,,
        ) = priceFeed.latestRoundData();
        
        // Example logic to adjust the fee based on some condition (here, using price data)
        if (price > 2000 * 10 ** 8) {
            uint256 oldFee = feePercentage;
            feePercentage = 380; // 3.8% fee (just an example of how to adjust dynamically)
            emit FeeAdjusted(oldFee, feePercentage);
        }
    }

    // Function to distribute the collected fee to the receiver
    function distributeFee(address tokenAddress) public onlyAdmin {
        uint256 balance = IERC20(tokenAddress).balanceOf(address(this));
        uint256 feeAmount = balance.mul(feePercentage).div(10000); // feePercentage out of 10000

        require(feeAmount > 0, "No fee available to distribute");

        IERC20(tokenAddress).transfer(feeReceiver, feeAmount);

        emit FeeDistributed(feeReceiver, feeAmount);
    }

    // Function to withdraw tokens
    function withdrawTokens(address tokenAddress, uint256 amount) public onlyAdmin {
        IERC20(tokenAddress).transfer(msg.sender, amount);
    }

    // Auditor can view fee distribution history or data
    function viewFeeDistribution() public onlyAuditor view returns (address, uint256) {
        return (feeReceiver, feePercentage);
    }

    // Function to send payment to recipients automatically
    function sendPayment(address recipient, uint256 amount) public onlyAdmin {
        require(amount > 0, "Amount must be greater than 0");
        payable(recipient).transfer(amount);
        emit PaymentSent(recipient, amount);
    }

    // Allow the contract to receive ether
    receive() external payable {}

    // Function to change the fee receiver address (only by admin)
    function changeFeeReceiver(address newReceiver) public onlyAdmin {
        feeReceiver = newReceiver;
    }

    // Fallback function to handle unexpected calls
    fallback() external payable {
        revert("Function not available");
    }
}
