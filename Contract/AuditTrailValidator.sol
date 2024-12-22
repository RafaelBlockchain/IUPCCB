// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/security/Pausable.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@chainlink/contracts/src/v0.8/interfaces/AggregatorV3Interface.sol"; // Oráculo de Chainlink

contract AuditTrailValidator is AccessControl, Pausable {
    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");
    bytes32 public constant AUDITOR_ROLE = keccak256("AUDITOR_ROLE");
    bytes32 public constant USER_ROLE = keccak256("USER_ROLE");

    uint256 public fee; // Tarifa por validar una auditoría en BNB
    uint256 public reward; // Recompensa por registrar auditoría
    address public feeRecipient; // Dirección que recibirá las tarifas
    AggregatorV3Interface internal priceFeed; // Oráculo de Chainlink para obtener el precio de BNB en USD

    struct Audit {
        address user;
        uint256 timestamp;
        string data;
        bool validated;
    }

    // Mapeo de auditorías por ID
    mapping(uint256 => Audit) public audits;
    uint256 public auditCount;

    // Historial de auditorías
    struct AuditHistory {
        uint256 auditId;
        address user;
        string action;
        uint256 timestamp;
    }

    AuditHistory[] public auditHistory;

    IERC20 public token; // Token ERC20 para el pago de tarifas
    mapping(address => uint256) public userPaidFees;

    event AuditRegistered(uint256 indexed auditId, address indexed user, string data);
    event AuditValidated(uint256 indexed auditId, address indexed auditor, bool success);
    event FeePaid(address indexed user, uint256 feeAmount);
    event Recovered(address indexed user, uint256 timestamp);

    constructor(
        address _tokenAddress,
        uint256 _fee,
        uint256 _reward,
        address _feeRecipient,
        address _priceFeedAddress
    ) {
        _setupRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _setupRole(ADMIN_ROLE, msg.sender);
        _setupRole(AUDITOR_ROLE, msg.sender);
        
        token = IERC20(_tokenAddress);
        fee = _fee;
        reward = _reward;
        feeRecipient = _feeRecipient;
        priceFeed = AggregatorV3Interface(_priceFeedAddress);
    }

    modifier onlyRoleOrAdmin(bytes32 role) {
        require(
            hasRole(role, msg.sender) || hasRole(DEFAULT_ADMIN_ROLE, msg.sender),
            "Access denied"
        );
        _;
    }

    // Función para registrar una auditoría
    function registerAudit(string memory _data) external whenNotPaused {
        require(token.balanceOf(msg.sender) >= fee, "Insufficient fee to register audit");
        require(token.transferFrom(msg.sender, feeRecipient, fee), "Fee payment failed");

        auditCount++;
        audits[auditCount] = Audit(msg.sender, block.timestamp, _data, false);

        auditHistory.push(AuditHistory(auditCount, msg.sender, "Registered", block.timestamp));

        emit AuditRegistered(auditCount, msg.sender, _data);
        emit FeePaid(msg.sender, fee);
    }

    // Función para validar la auditoría
    function validateAudit(uint256 _auditId) external onlyRole(AUDITOR_ROLE) whenNotPaused {
        Audit storage audit = audits[_auditId];
        require(audit.user != address(0), "Audit does not exist");
        require(!audit.validated, "Audit already validated");

        audit.validated = true;
        auditHistory.push(AuditHistory(_auditId, msg.sender, "Validated", block.timestamp));

        // Recompensar al auditor
        require(token.transfer(msg.sender, reward), "Reward payment failed");

        emit AuditValidated(_auditId, msg.sender, true);
    }

    // Función para revisar auditorías
    function reviewAudit(uint256 _auditId, string memory _action) external onlyRole(AUDITOR_ROLE) whenNotPaused {
        Audit storage audit = audits[_auditId];
        require(audit.user != address(0), "Audit does not exist");

        auditHistory.push(AuditHistory(_auditId, msg.sender, _action, block.timestamp));
    }

    // Función para ver el historial de auditorías
    function getAuditHistory() external view returns (AuditHistory[] memory) {
        return auditHistory;
    }

    // Función para consultar el precio actual de BNB en USD a través de un oráculo
    function getBNBPrice() public view returns (int) {
        (
            , 
            int price,
            ,
            ,
            
        ) = priceFeed.latestRoundData();
        return price;
    }

    // Función para pausar el contrato
    function pause() external onlyRole(ADMIN_ROLE) {
        _pause();
    }

    // Función para reanudar el contrato
    function unpause() external onlyRole(ADMIN_ROLE) {
        _unpause();
    }

    // Función para retirar las tarifas pagadas
    function withdrawFees(address recipient) external onlyRole(ADMIN_ROLE) {
        uint256 balance = address(this).balance;
        payable(recipient).transfer(balance);
    }

    // Función de fallback para recibir BNB
    receive() external payable {}

    // Función para recuperar el acceso de un usuario (por ejemplo, mediante una solicitud de recuperación)
    function requestRecovery() external whenNotPaused {
        emit Recovered(msg.sender, block.timestamp);
    }

    // Función para cambiar la tarifa de validación de auditoría
    function setFee(uint256 newFee) external onlyRole(ADMIN_ROLE) {
        fee = newFee;
    }

    // Función para cambiar la recompensa por registrar auditorías
    function setReward(uint256 newReward) external onlyRole(ADMIN_ROLE) {
        reward = newReward;
    }

    // Función para cambiar la dirección de recepción de tarifas
    function setFeeRecipient(address newFeeRecipient) external onlyRole(ADMIN_ROLE) {
        feeRecipient = newFeeRecipient;
    }
}

