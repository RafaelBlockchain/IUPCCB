// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/security/Pausable.sol";
import "@openzeppelin/contracts/utils/Context.sol";

interface IDataValidator {
    function validateData(bytes32 dataHash) external view returns (bool);
}

contract ImmutableDataRegistry is AccessControl, Pausable {
    // Definir roles
    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");
    bytes32 public constant USER_ROLE = keccak256("USER_ROLE");
    bytes32 public constant SUPER_ADMIN_ROLE = keccak256("SUPER_ADMIN_ROLE");

    // Variables del contrato
    IERC20 public iupccbToken;
    IDataValidator public dataValidator;
    uint256 public registrationFee;
    uint256 public dynamicFee;
    mapping(address => bool) public isDataOwner;
    mapping(bytes32 => DataRecord) public dataRecords;
    
    struct DataRecord {
        bytes32 dataHash;
        uint256 timestamp;
        address owner;
        bool isValidated;
        bool isAvailable;
    }

    event DataRegistered(bytes32 indexed dataHash, address indexed owner, uint256 timestamp);
    event DataValidated(bytes32 indexed dataHash, bool valid);
    event DataAccessed(bytes32 indexed dataHash, address indexed user);
    event FeePaid(address indexed user, uint256 amount);

    constructor(address _tokenAddress, address _dataValidator, uint256 _registrationFee, uint256 _dynamicFee) {
        _setupRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _setupRole(SUPER_ADMIN_ROLE, msg.sender);
        
        iupccbToken = IERC20(_tokenAddress);
        dataValidator = IDataValidator(_dataValidator);
        registrationFee = _registrationFee;
        dynamicFee = _dynamicFee;
    }

    modifier onlyOwnerOrAdmin(bytes32 dataHash) {
        require(msg.sender == dataRecords[dataHash].owner || hasRole(ADMIN_ROLE, msg.sender), "Access denied");
        _;
    }

    function registerData(bytes32 dataHash) external whenNotPaused {
        uint256 fee = registrationFee + dynamicFee;
        require(iupccbToken.transferFrom(msg.sender, address(this), fee), "Fee payment failed");

        dataRecords[dataHash] = DataRecord({
            dataHash: dataHash,
            timestamp: block.timestamp,
            owner: msg.sender,
            isValidated: false,
            isAvailable: true
        });

        isDataOwner[msg.sender] = true;

        emit DataRegistered(dataHash, msg.sender, block.timestamp);
        emit FeePaid(msg.sender, fee);
    }

    function validateData(bytes32 dataHash) external whenNotPaused {
        require(dataRecords[dataHash].owner != address(0), "Data not found");
        require(!dataRecords[dataHash].isValidated, "Data already validated");

        bool isValid = dataValidator.validateData(dataHash);
        dataRecords[dataHash].isValidated = isValid;

        emit DataValidated(dataHash, isValid);
    }

    function accessData(bytes32 dataHash) external whenNotPaused {
        require(dataRecords[dataHash].owner != address(0), "Data not found");
        require(dataRecords[dataHash].isAvailable, "Data is not available");

        emit DataAccessed(dataHash, msg.sender);
    }

    function updateDynamicFee(uint256 _newFee) external onlyRole(SUPER_ADMIN_ROLE) {
        dynamicFee = _newFee;
    }

    function pause() external onlyRole(SUPER_ADMIN_ROLE) {
        _pause();
    }

    function unpause() external onlyRole(SUPER_ADMIN_ROLE) {
        _unpause();
    }

    function withdrawFees(address recipient) external onlyRole(SUPER_ADMIN_ROLE) {
        uint256 balance = address(this).balance;
        payable(recipient).transfer(balance);
    }

    function getDataRecord(bytes32 dataHash) external view returns (DataRecord memory) {
        return dataRecords[dataHash];
    }

    function getRegisteredData(address user) external view returns (bytes32[] memory) {
        // Este es un ejemplo, puede implementarse de forma eficiente dependiendo de las necesidades
        bytes32; // Solo un ejemplo de retorno
        uint256 count = 0;
        for (bytes32 key in dataRecords) {
            if (dataRecords[key].owner == user) {
                records[count++] = key;
            }
        }
        return records;
    }
}
