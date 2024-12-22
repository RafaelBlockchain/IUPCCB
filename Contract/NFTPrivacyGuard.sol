// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

// Importamos librerías y contratos estándar de OpenZeppelin
import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/utils/Address.sol";
import "@openzeppelin/contracts/utils/math/SafeMath.sol";
import "@openzeppelin/contracts/token/ERC721/IERC721.sol";
import "@openzeppelin/contracts/token/ERC721/extensions/IERC721Metadata.sol";

interface IPrivacyControl {
    function setPrivacySettings(address nftContract, uint256 tokenId, bool isPrivate) external;
    function getPrivacySettings(address nftContract, uint256 tokenId) external view returns (bool);
}

contract NFTPrivacyGuard is AccessControl {
    using SafeMath for uint256;

    uint256 public fee = 0.07 ether; // 0.07 BNB
    address public feeRecipient;

    // Definimos los roles
    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");
    bytes32 public constant CREATOR_ROLE = keccak256("CREATOR_ROLE");

    // Mapeo para almacenar la configuración de privacidad de cada NFT
    mapping(address => mapping(uint256 => bool)) private privacySettings;

    // Evento cuando se cambia la privacidad de un NFT
    event PrivacySettingChanged(address indexed nftContract, uint256 indexed tokenId, bool isPrivate, address indexed operator);

    // Evento para auditoría de cambios
    event PrivacySettingRevoked(address indexed nftContract, uint256 indexed tokenId, address indexed operator);

    // Estado de emergencia
    bool public emergencyPaused = false;

    // Integración DeFi: Interacción con contratos DeFi (si es necesario)
    address public defiContract;

    // Evento para auditoría externa
    event PrivacyAudited(address indexed nftContract, uint256 indexed tokenId, bool isPrivate, address indexed auditor);

    // Tarifas dinámicas (soporte para automatización de tarifas)
    uint256 public dynamicFee = 0.07 ether;  // Valor inicial de la tarifa

    // Funcionalidades de geolocalización (si se necesita integración externa)
    mapping(address => string) public userRegions;

    constructor(address _feeRecipient, address _defiContract) {
        feeRecipient = _feeRecipient;
        defiContract = _defiContract;
        _setupRole(DEFAULT_ADMIN_ROLE, msg.sender);  // Otorgamos el rol de administrador al creador del contrato
        _setupRole(ADMIN_ROLE, msg.sender);
    }

    modifier onlyAllowed() {
        require(hasRole(ADMIN_ROLE, msg.sender) || hasRole(CREATOR_ROLE, msg.sender), "Not authorized");
        _;
    }

    modifier notPaused() {
        require(!emergencyPaused, "System is paused for emergency");
        _;
    }

    // Función para establecer la configuración de privacidad de un NFT
    function setPrivacySettings(address nftContract, uint256 tokenId, bool isPrivate) external payable onlyAllowed notPaused {
        require(msg.value == dynamicFee, "Incorrect fee amount");

        // Verificamos que el llamador sea el propietario del NFT
        require(IERC721(nftContract).ownerOf(tokenId) == msg.sender || hasRole(CREATOR_ROLE, msg.sender), "Only owner or creator can change privacy");

        // Transferimos la tarifa al receptor
        payable(feeRecipient).transfer(msg.value);

        privacySettings[nftContract][tokenId] = isPrivate;
        emit PrivacySettingChanged(nftContract, tokenId, isPrivate, msg.sender);

        // Llamada a contrato DeFi si se necesita interacción
        if (defiContract != address(0)) {
            // Llamada externa a DeFi contract
            IPrivacyControl(defiContract).setPrivacySettings(nftContract, tokenId, isPrivate);
        }
    }

    // Función para obtener la configuración de privacidad de un NFT
    function getPrivacySettings(address nftContract, uint256 tokenId) external view returns (bool) {
        return privacySettings[nftContract][tokenId];
    }

    // Función para obtener los metadatos de un NFT si es público, si no, se restringen
    function getTokenMetadata(address nftContract, uint256 tokenId) external view returns (string memory) {
        bool isPrivate = privacySettings[nftContract][tokenId];
        require(!isPrivate, "NFT is private");

        IERC721Metadata nft = IERC721Metadata(nftContract);
        return nft.tokenURI(tokenId);
    }

    // Función para revocar la privacidad de un NFT
    function revokePrivacySettings(address nftContract, uint256 tokenId) external onlyAllowed notPaused {
        privacySettings[nftContract][tokenId] = false;
        emit PrivacySettingRevoked(nftContract, tokenId, msg.sender);
    }

    // Función de administración para cambiar el destinatario de las tarifas
    function setFeeRecipient(address newRecipient) external onlyRole(ADMIN_ROLE) {
        feeRecipient = newRecipient;
    }

    // Función para ajustar la tarifa de forma dinámica
    function setDynamicFee(uint256 newFee) external onlyRole(ADMIN_ROLE) {
        dynamicFee = newFee;
    }

    // Función para pausar el sistema en caso de emergencia
    function pauseSystem() external onlyRole(ADMIN_ROLE) {
        emergencyPaused = true;
    }

    // Función para reanudar el sistema después de la emergencia
    function resumeSystem() external onlyRole(ADMIN_ROLE) {
        emergencyPaused = false;
    }

    // Función para agregar un nuevo rol de creador
    function addCreator(address account) external onlyRole(ADMIN_ROLE) {
        grantRole(CREATOR_ROLE, account);
    }

    // Función para eliminar un rol de creador
    function removeCreator(address account) external onlyRole(ADMIN_ROLE) {
        revokeRole(CREATOR_ROLE, account);
    }

    // Función para registrar la región de un usuario (geolocalización)
    function setUserRegion(address user, string memory region) external onlyRole(ADMIN_ROLE) {
        userRegions[user] = region;
    }

    // Función de auditoría externa
    function auditPrivacy(address nftContract, uint256 tokenId) external {
        // Registrar la auditoría
        emit PrivacyAudited(nftContract, tokenId, privacySettings[nftContract][tokenId], msg.sender);
    }
}
