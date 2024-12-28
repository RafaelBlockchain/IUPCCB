// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/access/Ownable.sol";
import "./ConsentHistoryManager.sol";
import "./ConsentController.sol";
import "./PrivacyConsentManager.sol";
import "./DataAccessConsentManager.sol";

contract DynamicConsentManager is Ownable {
    // Interfaces de otros contratos relacionados con el consentimiento
    ConsentHistoryManager private consentHistoryManager;
    ConsentController private consentController;
    PrivacyConsentManager private privacyConsentManager;
    DataAccessConsentManager private dataAccessConsentManager;

    // Mapeo de usuarios a su consentimiento dinámico
    mapping(address => bool) private dynamicConsentStatus; // [user] => consentGiven
    mapping(address => uint256) private dynamicConsentTimestamp; // [user] => timestamp
    mapping(address => string) private consentReasons; // [user] => reason for consent change

    // Eventos
    event DynamicConsentUpdated(address indexed user, bool consentGiven, uint256 timestamp, string reason);

    // Constructor para inicializar las dependencias de otros contratos
    constructor(
        address _consentHistoryManager,
        address _consentController,
        address _privacyConsentManager,
        address _dataAccessConsentManager
    ) {
        require(_consentHistoryManager != address(0), "DynamicConsentManager: Invalid ConsentHistoryManager address");
        require(_consentController != address(0), "DynamicConsentManager: Invalid ConsentController address");
        require(_privacyConsentManager != address(0), "DynamicConsentManager: Invalid PrivacyConsentManager address");
        require(_dataAccessConsentManager != address(0), "DynamicConsentManager: Invalid DataAccessConsentManager address");

        consentHistoryManager = ConsentHistoryManager(_consentHistoryManager);
        consentController = ConsentController(_consentController);
        privacyConsentManager = PrivacyConsentManager(_privacyConsentManager);
        dataAccessConsentManager = DataAccessConsentManager(_dataAccessConsentManager);
    }

    // Función para otorgar o revocar el consentimiento dinámico de un usuario
    function setDynamicConsent(address user, bool consentGiven, string memory reason) external onlyOwner {
        require(user != address(0), "DynamicConsentManager: Invalid user address");
        
        // Verificar si el usuario ha otorgado consentimiento para el acceso a sus datos
        require(dataAccessConsentManager.hasGivenDataAccessConsent(user, address(this)), "DynamicConsentManager: User has not granted data access consent");

        // Actualizar el consentimiento dinámico
        dynamicConsentStatus[user] = consentGiven;
        dynamicConsentTimestamp[user] = block.timestamp;
        consentReasons[user] = reason;

        // Emitir el evento de actualización de consentimiento
        emit DynamicConsentUpdated(user, consentGiven, block.timestamp, reason);

        // Registrar el cambio en el historial de consentimientos
        string memory actionReason = consentGiven ? "Dynamic consent granted" : "Dynamic consent revoked";
        consentHistoryManager.recordConsentHistory(user, consentGiven, "dynamic-consent", address(this), actionReason);
    }

    // Función para obtener el consentimiento dinámico de un usuario
    function getDynamicConsent(address user) external view returns (bool, uint256, string memory) {
        return (dynamicConsentStatus[user], dynamicConsentTimestamp[user], consentReasons[user]);
    }

    // Función para verificar si un usuario ha otorgado su consentimiento dinámico
    function hasGivenDynamicConsent(address user) external view returns (bool) {
        return dynamicConsentStatus[user];
    }

    // Función para obtener todos los consentimientos dinámicos de todos los usuarios
    function getAllDynamicConsents() external view returns (address[] memory, bool[] memory, uint256[] memory, string[] memory) {
        uint256 userCount = 0;
        // Contar cuántos usuarios han dado su consentimiento dinámico
        for (uint256 i = 0; i < 256; i++) {
            address user = _getUserByIndex(i); // Función ficticia para obtener un usuario por índice
            if (user == address(0)) break;
            if (dynamicConsentStatus[user]) userCount++;
        }

        // Crear arrays para devolver todos los consentimientos dinámicos
        address[] memory users = new address[](userCount);
        bool[] memory consents = new bool[](userCount);
        uint256[] memory timestamps = new uint256[](userCount);
        string[] memory reasons = new string[](userCount);

        uint256 index = 0;
        for (uint256 i = 0; i < 256; i++) {
            address user = _getUserByIndex(i); // Función ficticia para obtener un usuario por índice
            if (user == address(0)) break;
            if (dynamicConsentStatus[user]) {
                users[index] = user;
                consents[index] = dynamicConsentStatus[user];
                timestamps[index] = dynamicConsentTimestamp[user];
                reasons[index] = consentReasons[user];
                index++;
            }
        }

        return (users, consents, timestamps, reasons);
    }

    // Función interna para obtener un usuario por índice (esto depende de cómo se manejen los usuarios en el sistema)
    function _getUserByIndex(uint256 index) internal pure returns (address) {
        // Lógica para obtener un usuario por índice. Este es solo un ejemplo ficticio.
        if (index == 0) return 0x1234567890abcdef1234567890abcdef12345678;
        if (index == 1) return 0xabcdefabcdefabcdefabcdefabcdefabcdefabcd;
        return address(0);
    }
}
