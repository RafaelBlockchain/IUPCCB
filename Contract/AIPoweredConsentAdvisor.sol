// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";
import "@openzeppelin/contracts/cryptography/ECDSA.sol";

// Interface para el Oráculo (si se utiliza para tarifas dinámicas o servicios adicionales)
interface IPriceOracle {
    function getLatestPrice() external view returns (uint256);
}

// Interface para el servicio de notificaciones descentralizadas
interface INotificationService {
    function sendNotification(address user, string memory message) external;
}

// Función para interactuar con una API de AI para el asesoramiento sobre el consentimiento
interface IAIConsentAdvisor {
    function analyzeConsent(address user, string memory data) external returns (bool, string memory);
}

// Gestión del consentimiento en diversas jurisdicciones
interface IConsentManager {
    function setConsentForJurisdiction(address user, uint256 jurisdictionId, bool consent) external;
    function getConsentForJurisdiction(address user, uint256 jurisdictionId) external view returns (bool);
}

contract AIPoweredConsentAdvisor is Ownable, AccessControl, ReentrancyGuard {
    using ECDSA for bytes32;

    // Dirección de las cadenas soportadas
    address public ethereumAddress;
    address public polygonAddress;
    address public bscAddress;

    // Tarifa en BNB para el uso del contrato
    uint256 public feeInBNB;

    // Integración con oráculo para tarifas dinámicas (si es necesario)
    IPriceOracle public priceOracle;

    // Servicio de asesoramiento de consentimiento AI
    IAIConsentAdvisor public aiConsentAdvisor;

    // Servicio de notificaciones descentralizadas
    INotificationService public notificationService;

    // Servicio de gestión de consentimiento en diversas jurisdicciones
    IConsentManager public consentManager;

    // Mapeo de usuarios que han pagado la tarifa
    mapping(address => bool) public hasPaidFee;

    // Historial de consentimiento
    mapping(address => bool) public userConsentStatus;

    // Eventos
    event FeePaid(address indexed user, uint256 amount);
    event UserConsentUpdated(address indexed user, bool consent);
    event FeeRefunded(address indexed user, uint256 amount);
    event FeeUpdated(uint256 newFee);
    event UserActivityLogged(address indexed user, string activity);
    event NotificationSent(address indexed user, string message);
    event ConsentUpdatedForJurisdiction(address indexed user, uint256 jurisdictionId, bool consent);

    // Roles de acceso
    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");

    // Constructor
    constructor(
        address _ethereumAddress, 
        address _polygonAddress, 
        address _bscAddress, 
        address _oracleAddress,
        address _aiConsentAdvisorAddress,
        address _notificationServiceAddress,
        address _consentManagerAddress
    ) {
        ethereumAddress = _ethereumAddress;
        polygonAddress = _polygonAddress;
        bscAddress = _bscAddress;
        priceOracle = IPriceOracle(_oracleAddress);
        aiConsentAdvisor = IAIConsentAdvisor(_aiConsentAdvisorAddress);
        notificationService = INotificationService(_notificationServiceAddress);
        consentManager = IConsentManager(_consentManagerAddress);

        feeInBNB = 0.07 * 10**18; // 0.07 BNB (en wei)

        _setupRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _setupRole(ADMIN_ROLE, msg.sender);
    }

    // Modificador para permitir solo cadenas soportadas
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
        logUserActivity(msg.sender, "Paid fee for AI-powered consent advisor");

        // Enviar notificación al usuario
        notificationService.sendNotification(msg.sender, "Fee paid successfully for AI-powered consent advisor");

        emit FeePaid(msg.sender, msg.value);
    }

    // Función para actualizar la tarifa de acuerdo con el oráculo
    function updateFeeBasedOnOracle() external onlyOwner {
        uint256 oraclePrice = priceOracle.getLatestPrice();
        feeInBNB = oraclePrice;
        emit FeeUpdated(feeInBNB);
    }

    // Función para analizar el consentimiento del usuario utilizando AI
    function analyzeConsentWithAI(string memory userData) external feePaid returns (bool, string memory) {
        // Llamada al servicio AI para analizar el consentimiento
        (bool consentStatus, string memory advisoryMessage) = aiConsentAdvisor.analyzeConsent(msg.sender, userData);

        userConsentStatus[msg.sender] = consentStatus;

        // Log de actividad
        logUserActivity(msg.sender, "Analyzed consent with AI");

        // Enviar notificación al usuario
        notificationService.sendNotification(msg.sender, advisoryMessage);

        emit UserConsentUpdated(msg.sender, consentStatus);

        return (consentStatus, advisoryMessage);
    }

    // Función para registrar el consentimiento en diversas jurisdicciones
    function setConsentForJurisdiction(uint256 jurisdictionId, bool consent) external feePaid {
        consentManager.setConsentForJurisdiction(msg.sender, jurisdictionId, consent);
        emit ConsentUpdatedForJurisdiction(msg.sender, jurisdictionId, consent);
    }

    // Función para consultar el consentimiento de un usuario en una jurisdicción
    function getConsentForJurisdiction(address user, uint256 jurisdictionId) external view returns (bool) {
        return consentManager.getConsentForJurisdiction(user, jurisdictionId);
    }

    // Función para consultar la tarifa actual
    function getFee() external view returns (uint256) {
        return feeInBNB;
    }

    // Función para retirar las tarifas recaudadas
    function withdrawFees() external onlyOwner nonReentrant {
        payable(owner()).transfer(address(this).balance);
    }

    // Función para pagar tarifas con tokens ERC20 (si se desea permitir)
    function payFeeWithToken(IERC20 token) external {
        uint256 tokenAmount = feeInBNB;  // Ajustar según la conversión de tokens
        require(token.transferFrom(msg.sender, address(this), tokenAmount), "Token transfer failed");

        hasPaidFee[msg.sender] = true;
        logUserActivity(msg.sender, "Paid fee with ERC20 token");

        // Enviar notificación al usuario
        notificationService.sendNotification(msg.sender, "Fee paid with ERC20 token");

        emit FeePaid(msg.sender, tokenAmount);
    }

    // Función para registrar actividades de usuarios
    function logUserActivity(address user, string memory activity) internal {
        emit UserActivityLogged(user, activity);
    }

    // Función para verificar el historial de consentimiento de un usuario
    function getUserConsentStatus(address user) external view returns (bool) {
        return userConsentStatus[user];
    }

    // Función para verificar el historial de actividades de un usuario
    function getUserActivityHistory(address user) external view returns (string memory) {
        // Este ejemplo simplifica el registro de actividades; puedes personalizar según tu estructura
        return "User Activity Log (simplified)";
    }
}
