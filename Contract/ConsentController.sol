// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/security/Pausable.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";

contract ConsentController is AccessControl, Pausable {
    // Roles
    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");
    bytes32 public constant USER_ROLE = keccak256("USER_ROLE");
    bytes32 public constant SUPER_ADMIN_ROLE = keccak256("SUPER_ADMIN_ROLE");

    // Estructura de Consentimiento
    struct Consent {
        address user;
        string dataType;
        uint256 expiration;
        bool granted;
    }

    mapping(address => mapping(string => Consent)) private userConsents;
    IERC20 public iupccbToken;
    uint256 public registrationFee;
    uint256 public discountThreshold;
    uint256 public discountPercentage;

    // Eventos
    event ConsentGranted(address indexed user, string dataType, uint256 expirationTime);
    event ConsentRevoked(address indexed user, string dataType);
    event FeePaid(address indexed user, uint256 amount);
    event ConsentAudit(address indexed user, string dataType, bool granted, uint256 timestamp);

    // Constructor
    constructor(address tokenAddress, uint256 _registrationFee, uint256 _discountThreshold, uint256 _discountPercentage) {
        _setupRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _setupRole(SUPER_ADMIN_ROLE, msg.sender);

        iupccbToken = IERC20(tokenAddress);
        registrationFee = _registrationFee;
        discountThreshold = _discountThreshold;
        discountPercentage = _discountPercentage;
    }

    // Función para conceder consentimiento
    function grantConsent(string calldata dataType, uint256 expirationTime) external whenNotPaused {
        require(expirationTime > block.timestamp, "Expiration time must be in the future");
        require(iupccbToken.balanceOf(msg.sender) >= registrationFee, "Insufficient balance to pay fee");

        uint256 fee = registrationFee;
        if (iupccbToken.balanceOf(msg.sender) >= discountThreshold) {
            fee = (fee * (100 - discountPercentage)) / 100;
        }

        // Pagar la tarifa de registro
        iupccbToken.transferFrom(msg.sender, address(this), fee);

        // Registrar el consentimiento
        userConsents[msg.sender][dataType] = Consent(msg.sender, dataType, expirationTime, true);

        // Emitir eventos
        emit ConsentGranted(msg.sender, dataType, expirationTime);
        emit FeePaid(msg.sender, fee);

        // Auditoría
        logConsentAudit(msg.sender, dataType, true);
    }

    // Función para revocar consentimiento
    function revokeConsent(string calldata dataType) external whenNotPaused {
        require(userConsents[msg.sender][dataType].granted, "No consent granted");

        userConsents[msg.sender][dataType].granted = false;

        // Emitir eventos
        emit ConsentRevoked(msg.sender, dataType);

        // Auditoría
        logConsentAudit(msg.sender, dataType, false);
    }

    // Función de auditoría de consentimientos
    function logConsentAudit(address user, string calldata dataType, bool granted) private {
        emit ConsentAudit(user, dataType, granted, block.timestamp);
    }

    // Función para comprobar si un consentimiento es válido (no ha expirado)
    function isConsentValid(string calldata dataType) public view returns (bool) {
        Consent memory consent = userConsents[msg.sender][dataType];
        return consent.granted && consent.expiration > block.timestamp;
    }

    // Función para obtener el consentimiento de un usuario
    function getConsent(address user, string calldata dataType) external view returns (Consent memory) {
        return userConsents[user][dataType];
    }

    // Función para ver los consentimientos de un usuario
    function getUserConsents(address user) external view returns (Consent[] memory) {
        // Generar un array dinámico de consentimientos
        uint256 consentCount = 0;
        for (uint256 i = 0; i < 100; i++) {
            string memory dataType = string(abi.encodePacked("data", i));
            if (userConsents[user][dataType].granted) {
                consentCount++;
            }
        }

        Consent[] memory consents = new Consent[](consentCount);
        uint256 index = 0;
        for (uint256 i = 0; i < 100; i++) {
            string memory dataType = string(abi.encodePacked("data", i));
            if (userConsents[user][dataType].granted) {
                consents[index] = userConsents[user][dataType];
                index++;
            }
        }
        return consents;
    }

    // Función para pausar el contrato
    function pause() external onlyRole(SUPER_ADMIN_ROLE) {
        _pause();
    }

    // Función para reanudar el contrato
    function unpause() external onlyRole(SUPER_ADMIN_ROLE) {
        _unpause();
    }

    // Función para ver el saldo en BNB
    function checkBalance() external view returns (uint256) {
        return address(this).balance;
    }

    // Función para recibir pagos en BNB
    receive() external payable {}

    // Función para retirar fondos (solo super administrador)
    function withdrawFunds(address recipient) external onlyRole(SUPER_ADMIN_ROLE) {
        uint256 balance = address(this).balance;
        payable(recipient).transfer(balance);
    }

    // Función para modificar la tarifa de registro
    function setRegistrationFee(uint256 newFee) external onlyRole(SUPER_ADMIN_ROLE) {
        registrationFee = newFee;
    }

    // Función para modificar el umbral de descuento
    function setDiscountThreshold(uint256 newThreshold) external onlyRole(SUPER_ADMIN_ROLE) {
        discountThreshold = newThreshold;
    }

    // Función para modificar el porcentaje de descuento
    function setDiscountPercentage(uint256 newPercentage) external onlyRole(SUPER_ADMIN_ROLE) {
        discountPercentage = newPercentage;
    }
}
