// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/cryptography/ECDSA.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";

// Interface para el Oráculo
interface IPriceOracle {
    function getLatestPrice() external view returns (uint256);
}

contract DelegationConsentManager is Ownable, AccessControl, ReentrancyGuard {
    using ECDSA for bytes32;

    // Direcciones de las cadenas soportadas
    address public ethereumAddress;
    address public polygonAddress;
    address public bscAddress;

    // Fee en BNB para el uso del contrato (ajustable con oráculo)
    uint256 public feeInBNB;
    IPriceOracle public priceOracle;

    // Mapeo para usuarios que han pagado la tarifa
    mapping(address => bool) public hasPaidFee;

    // Tiempos de pago para control de reembolsos
    mapping(address => uint256) public paymentTimestamps;

    // Limites de delegación
    mapping(address => uint256) public delegationLimits;

    // Estado de delegación
    mapping(address => bool) public isDelegationActive;

    // Roles
    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");

    // Eventos
    event FeePaid(address indexed user, uint256 amount);
    event FeeRefunded(address indexed user, uint256 amount);
    event FeeUpdated(uint256 newFee);
    event DelegationCompleted(address indexed user);
    event DelegationExpired(address indexed user);
    event RewardGranted(address indexed user, uint256 rewardAmount);
    event PenaltyApplied(address indexed user, uint256 penaltyAmount);
    event MultiSigActionRequired(address indexed user, bytes data);

    // Variables de firma múltiple
    address[] public multisigOwners;
    uint256 public requiredSignatures;

    constructor(address _ethereumAddress, address _polygonAddress, address _bscAddress, address _oracleAddress, address[] memory _multisigOwners, uint256 _requiredSignatures) {
        ethereumAddress = _ethereumAddress;
        polygonAddress = _polygonAddress;
        bscAddress = _bscAddress;
        priceOracle = IPriceOracle(_oracleAddress);

        feeInBNB = 0.07 * 10**18; // 0.07 BNB (en wei)

        // Configuración de firma múltiple
        multisigOwners = _multisigOwners;
        requiredSignatures = _requiredSignatures;

        _setupRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _setupRole(ADMIN_ROLE, msg.sender);
    }

    // Modificador para solo permitir cadenas soportadas
    modifier onlySupportedChains() {
        require(
            block.chainid == 1 || block.chainid == 137 || block.chainid == 56,
            "Unsupported chain"
        );
        _;
    }

    // Modificador para asegurar que la tarifa haya sido pagada
    modifier feePaid() {
        require(hasPaidFee[msg.sender], "Fee not paid");
        _;
    }

    // Función para pagar la tarifa
    function payFee() external payable onlySupportedChains {
        require(msg.value == feeInBNB, "Incorrect fee amount");

        hasPaidFee[msg.sender] = true;
        paymentTimestamps[msg.sender] = block.timestamp;

        emit FeePaid(msg.sender, msg.value);
    }

    // Función para obtener la tarifa actual
    function getFee() external view returns (uint256) {
        return feeInBNB;
    }

    // Función para actualizar la tarifa usando el oráculo
    function updateFeeBasedOnOracle() external onlyOwner {
        uint256 oraclePrice = priceOracle.getLatestPrice();
        feeInBNB = oraclePrice;
        emit FeeUpdated(feeInBNB);
    }

    // Función para realizar la delegación
    function performDelegationConsentAction() external feePaid {
        require(delegationLimits[msg.sender] > 0, "Delegation limit exceeded");
        require(!isDelegationActive[msg.sender], "Delegation already active");

        // Lógica de delegación aquí

        isDelegationActive[msg.sender] = true;
        delegationLimits[msg.sender]--;

        emit DelegationCompleted(msg.sender);
    }

    // Función para hacer una acción de firma múltiple
    function executeMultiSigAction(bytes calldata data) external {
        require(isOwner(msg.sender), "Not an owner");
        bytes32 actionHash = keccak256(data);

        // Registrar las firmas de los propietarios
        // Lógica de firma múltiple para que se puedan obtener las firmas necesarias
        emit MultiSigActionRequired(msg.sender, data);
    }

    // Función para comprobar si una dirección es un propietario de la multisig
    function isOwner(address account) public view returns (bool) {
        for (uint i = 0; i < multisigOwners.length; i++) {
            if (multisigOwners[i] == account) {
                return true;
            }
        }
        return false;
    }

    // Función para controlar la penalización por inactividad
    function applyPenaltyIfInactive(address user) external onlyOwner {
        require(block.timestamp - paymentTimestamps[user] > 1 days, "User has not been inactive long enough");
        uint256 penaltyAmount = feeInBNB / 2; // Ejemplo de penalización (50%)
        payable(owner()).transfer(penaltyAmount);

        emit PenaltyApplied(user, penaltyAmount);
    }

    // Función para otorgar recompensas
    function grantReward(address user) external onlyOwner {
        uint256 rewardAmount = feeInBNB / 10; // Ejemplo de recompensa (10%)
        payable(user).transfer(rewardAmount);

        emit RewardGranted(user, rewardAmount);
    }

    // Función para controlar la expiración de la delegación
    function expireDelegation(address user) external onlyOwner {
        require(isDelegationActive[user], "Delegation not active");

        isDelegationActive[user] = false;

        emit DelegationExpired(user);
    }

    // Función para cambiar los límites de delegación
    function setDelegationLimit(address user, uint256 limit) external onlyOwner {
        delegationLimits[user] = limit;
    }

    // Función para verificar la firma del consentimiento delegado
    function verifyConsent(address user, bytes memory signature) public view returns (bool) {
        bytes32 hash = keccak256(abi.encodePacked(user, "delegation consent"));
        address signer = hash.toEthSignedMessageHash().recover(signature);
        return signer == user;
    }

    // Función para retirar las tarifas recaudadas (solo propietario)
    function withdrawFees() external onlyOwner nonReentrant {
        payable(owner()).transfer(address(this).balance);
    }

    // Función para permitir pagos en tokens ERC20
    function payFeeWithToken(IERC20 token) external {
        uint256 tokenAmount = feeInBNB;  // Ajustar según la conversión
        require(token.transferFrom(msg.sender, address(this), tokenAmount), "Token transfer failed");

        hasPaidFee[msg.sender] = true;
        paymentTimestamps[msg.sender] = block.timestamp;

        emit FeePaid(msg.sender, tokenAmount);
    }
}
