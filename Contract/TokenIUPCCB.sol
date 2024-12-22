// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/math/SafeMath.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/security/Pausable.sol";
import "@openzeppelin/contracts/utils/Address.sol";

contract TokenIUPCCB is ERC20, Ownable, Pausable {
    using SafeMath for uint256;
    using Address for address;

    uint256 public constant MAX_SUPPLY = 210000000 * 10 ** 18; // 210,000,000 tokens
    uint256 public constant MONTHLY_ALLOCATION = 1000000 * 10 ** 18; // 1,000,000 tokens per month
    uint256 public constant TOTAL_MONTHS = 210; // 210 months
    uint256 public totalMinted = 0; // Total minted tokens
    uint256 public lastMintTime; // Timestamp of the last minting time
    address public creator;

    uint256 public dynamicFeeRate = 3.8; // Fee rate in percentage
    address public feeRecipient;

    event MonthlyTokensMinted(address indexed creator, uint256 amount, uint256 time);
    event FeeUpdated(uint256 newFeeRate);

    constructor(string memory name, string memory symbol, address _feeRecipient) ERC20(name, symbol) {
        creator = msg.sender;
        feeRecipient = _feeRecipient;
        lastMintTime = block.timestamp; // Set the current block timestamp as the start time
        _mint(creator, MONTHLY_ALLOCATION); // Mint the first 1,000,000 tokens immediately
        totalMinted = MONTHLY_ALLOCATION;
    }

    modifier onlyCreator() {
        require(msg.sender == creator, "Only the creator can mint tokens");
        _;
    }

    modifier canMintMonthly() {
        uint256 monthsElapsed = (block.timestamp - lastMintTime) / 30 days;
        require(monthsElapsed > 0 && monthsElapsed <= TOTAL_MONTHS, "Minting period has ended or not started");
        _;
    }

    // Set dynamic fee
    function setDynamicFee(uint256 newFeeRate) external onlyOwner {
        dynamicFeeRate = newFeeRate;
        emit FeeUpdated(newFeeRate);
    }

    function mintMonthlyTokens() external onlyCreator canMintMonthly {
        uint256 monthsElapsed = (block.timestamp - lastMintTime) / 30 days;
        require(monthsElapsed <= TOTAL_MONTHS, "Minting period ended");

        uint256 amountToMint = monthsElapsed * MONTHLY_ALLOCATION - totalMinted;
        require(amountToMint > 0, "No tokens to mint this month");

        totalMinted += amountToMint;
        _mint(creator, amountToMint);
        lastMintTime = block.timestamp; // Reset last mint time

        emit MonthlyTokensMinted(creator, amountToMint, block.timestamp);
    }

    // Override mint function to ensure no more tokens are minted after the max supply
    function mint(address to, uint256 amount) public override onlyOwner {
        require(totalSupply() + amount <= MAX_SUPPLY, "Exceeds max supply");
        _mint(to, amount);
    }

    // Optionally, we can add a function to view how many months are left
    function monthsLeft() external view returns (uint256) {
        uint256 monthsElapsed = (block.timestamp - lastMintTime) / 30 days;
        if (monthsElapsed >= TOTAL_MONTHS) {
            return 0;
        }
        return TOTAL_MONTHS - monthsElapsed;
    }

    // Ensure no one can mint tokens after the max supply is reached
    function _mint(address account, uint256 amount) internal override {
        require(totalSupply() + amount <= MAX_SUPPLY, "Exceeds max supply");
        super._mint(account, amount);
    }

    // Transfer tokens with fee
    function transfer(address recipient, uint256 amount) public override returns (bool) {
        uint256 fee = calculateFee(amount);
        uint256 amountAfterFee = amount.sub(fee);

        // Transfer the fee to the fee recipient
        _transfer(_msgSender(), feeRecipient, fee);

        // Transfer the remaining amount to the recipient
        return super.transfer(recipient, amountAfterFee);
    }

    // Calculate fee based on the dynamic rate
    function calculateFee(uint256 amount) internal view returns (uint256) {
        return amount.mul(dynamicFeeRate).div(100);
    }

    // Pause contract in emergency
    function pause() external onlyOwner {
        _pause();
    }

    // Unpause contract after emergency
    function unpause() external onlyOwner {
        _unpause();
    }
}
