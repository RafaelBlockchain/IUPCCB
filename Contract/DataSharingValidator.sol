// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";
import "@openzeppelin/contracts/cryptography/ECDSA.sol";

// Interface para el Oráculo (para ajustar tarifas dinámicamente)
interface IPriceOracle {
    function getLatestPrice() external view returns (uint256);
}

// Interface para IPFS (por ejemplo, almacenar datos de validación)
interface IIPFSStorage {
    function storeData(string memory dataHash) external returns (string memory);
}

// Interface para Puentes de Interoperabilidad
interface IBridge {
    function bridgeData(address fromChain, address toChain, string memory data) external returns (bool);
}

// Interface para el servicio de notificaciones descentralizadas
interface INotificationService {
    function sendNotification(address user, string memory message) external;
}

contract DataSharingValidator is Ownable, AccessControl, ReentrancyGuard {
    using ECDSA for bytes32;

    // Dirección de las cadenas soportadas
    address public ethereumAddress;
    address public polygonAddress;
    address public bscAddress;

    // Tarifa en BNB para el uso del contrato (ajustable con oráculo)
    uint256 public feeInBNB;
    IPriceOracle public priceOracle;

    // Integración con IPFS
    IIPFSStorage public ipfsStorage;

    // Integración con Puentes (para interoperabilidad entre cadenas)
    IBridge public bridge;

    // Servicio de notificaciones descentralizadas
    INotificationService public notificationService;

    // Mapeo para usuarios que han pagado la tarifa
    mapping(address => bool) public hasPaidFee;

    // Limites de delegación o uso de servicio
    mapping(address => uint256) public serviceUsageLimit;

    // Estado de validación de datos
    mapping(address => bool) public dataSharingValidated;

    // Registro de actividad (Audit Trail)
    mapping(address => string[]) public userActivities;

    // Consentimiento multilateral
    mapping(address => mapping(address => bool)) public userConsentForThirdParty;

    // Roles de acceso
    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");

    // Eventos
    event FeePaid(address indexed user, uint256 amount);
    event DataSharingValidated(address indexed user, string ipfsHash);
    event FeeRefunded(address indexed user, uint256 amount);
    event FeeUpdated(uint256 newFee);
    event UserActivityLogged(address indexed user, string activity);
    event UserConsentUpdated(address indexed user, address indexed thirdParty, bool consent);
    event DataBridged(address indexed user, address fromChain, address toChain, string data);
    event NotificationSent(address indexed user, string message);

    // Constructor
    constructor(
        address _ethereumAddress, 
        address _polygonAddress, 
        address _bscAddress, 
        address _oracleAddress,
        address _ipfsStorageAddress,
        address _bridgeAddress,
        address _notificationServiceAddress
    ) {
        ethereumAddress = _ethereumAddress;
        polygonAddress = _polygonAddress;
        bscAddress = _bscAddress;
        priceOracle = IPriceOracle(_oracleAddress);
        ipfsStorage = IIPFSStorage(_ipfsStorageAddress);
        bridge = IBridge(_bridgeAddress);
        notificationService = INotificationService(_notificationServiceAddress);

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
        logUserActivity(msg.sender, "Paid fee");

        // Enviar notificación al usuario
        notificationService.sendNotification(msg.sender, "Fee paid successfully");

        emit FeePaid(msg.sender, msg.value);
    }

    // Función para actualizar la tarifa de acuerdo con el oráculo
    function updateFeeBasedOnOracle() external onlyOwner {
        uint256 oraclePrice = priceOracle.getLatestPrice();
        feeInBNB = oraclePrice;
        emit FeeUpdated(feeInBNB);
    }

    // Función para validar el uso de datos (Data Sharing)
    function validateDataSharing(string memory dataHash) external feePaid {
        require(serviceUsageLimit[msg.sender] > 0, "Service usage limit exceeded");
        require(!dataSharingValidated[msg.sender], "Data already validated");

        // Almacenar datos en IPFS (simulación)
        string memory ipfsHash = ipfsStorage.storeData(dataHash);

        // Lógica de validación de datos
        dataSharingValidated[msg.sender] = true;
        serviceUsageLimit[msg.sender]--;

        emit DataSharingValidated(msg.sender, ipfsHash);
        logUserActivity(msg.sender, "Validated data sharing");

        // Enviar notificación al usuario
        notificationService.sendNotification(msg.sender, "Data sharing validated");
    }

    // Función para consultar la tarifa actual
    function getFee() external view returns (uint256) {
        return feeInBNB;
    }

    // Función para cambiar los límites de uso del servicio
    function setServiceUsageLimit(address user, uint256 limit) external onlyOwner {
        serviceUsageLimit[user] = limit;
    }

    // Función para retirar las tarifas recaudadas
    function withdrawFees() external onlyOwner nonReentrant {
        payable(owner()).transfer(address(this).balance);
    }

    // Función para pagar tarifas con tokens ERC20
    function payFeeWithToken(IERC20 token) external {
        uint256 tokenAmount = feeInBNB;  // Ajustar según la conversión de tokens
        require(token.transferFrom(msg.sender, address(this), tokenAmount), "Token transfer failed");

        hasPaidFee[msg.sender] = true;
        logUserActivity(msg.sender, "Paid fee with ERC20 token");

        // Enviar notificación al usuario
        notificationService.sendNotification(msg.sender, "Fee paid with ERC20 token");

        emit FeePaid(msg.sender, tokenAmount);
    }

    // Función para verificar la firma de un consentimiento delegado (firma digital)
    function verifyConsent(address user, bytes memory signature) public view returns (bool) {
        bytes32 hash = keccak256(abi.encodePacked(user, "data sharing consent"));
        address signer = hash.toEthSignedMessageHash().recover(signature);
        return signer == user;
    }

    // Función para comprobar el estado de validación de datos
    function checkDataValidationStatus(address user) external view returns (bool) {
        return dataSharingValidated[user];
    }

    // Función para gestionar el consentimiento de los usuarios para compartir datos con terceros
    function setUserConsent(address thirdParty, bool consent) external {
        userConsentForThirdParty[msg.sender][thirdParty] = consent;
        emit UserConsentUpdated(msg.sender, thirdParty, consent);

        // Enviar notificación al usuario
        notificationService.sendNotification(msg.sender, consent ? "Consent granted to third party" : "Consent revoked from third party");
    }

    // Función para registrar actividades de usuarios
    function logUserActivity(address user, string memory activity) internal {
        userActivities[user].push(activity);
        emit UserActivityLogged(user, activity);
    }

    // Función para verificar el historial de actividades de un usuario
    function getUserActivityHistory(address user) external view returns (string[] memory) {
        return userActivities[user];
    }

    // Función para realizar la interoperabilidad de datos entre cadenas
    function bridgeData(address fromChain, address toChain, string memory data) external feePaid {
        require(bridge.bridgeData(fromChain, toChain, data), "Data bridge failed");

        emit DataBridged(msg.sender, fromChain, toChain, data);
        logUserActivity(msg.sender, "Bridged data between chains");

        // Enviar notificación al usuario
        notificationService.sendNotification(msg.sender, "Data bridged successfully");
    }

    // Función para proteger contra ataques de reentrancy (por si se requieren fondos en futuras extensiones)
    function secureFunction() external nonReentrant {
        // Implementación segura de funciones que interactúan con fondos
    }
}
