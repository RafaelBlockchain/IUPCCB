// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/access/Ownable.sol";
import "./ConsentHistoryManager.sol";
import "./ConsentController.sol";
import "./PrivacyConsentManager.sol";

contract DataAccessConsentManager is Ownable {
    // Interfaces de otros contratos relacionados con el consentimiento
    ConsentHistoryManager private consentHistoryManager;
    ConsentController private consentController;
    PrivacyConsentManager private privacyConsentManager;

    // Mapeo de usuarios a las entidades que tienen acceso a sus datos
    mapping(address => mapping(address => bool)) private dataAccessConsentStatus;  // [user][entity] => consentGiven
    mapping(address => mapping(address => uint256)) private dataAccessTimestamp;  // [user][entity] => timestamp

    // Estructura para representar el consentimiento de acceso a datos
    struct DataAccessConsent {
        bool consentGiven;               // Si el consentimiento fue otorgado o revocado
        uint256 timestamp;               // Timestamp del cambio
        address entity;                  // Entidad que solicita el acceso
    }

    // Eventos
    event DataAccessConsentUpdated(address indexed user, address indexed entity, bool consentGiven, uint256 timestamp);

    // Constructor para inicializar las dependencias de otros contratos
    constructor(address _consentHistoryManager, address _consentController, address _privacyConsentManager) {
        require(_consentHistoryManager != address(0), "DataAccessConsentManager: Invalid ConsentHistoryManager address");
        require(_consentController != address(0), "DataAccessConsentManager: Invalid ConsentController address");
        require(_privacyConsentManager != address(0), "DataAccessConsentManager: Invalid PrivacyConsentManager address");

        consentHistoryManager = ConsentHistoryManager(_consentHistoryManager);
        consentController = ConsentController(_consentController);
        privacyConsentManager = PrivacyConsentManager(_privacyConsentManager);
    }

    // Función para otorgar o revocar el consentimiento de acceso a datos para una entidad
    function setDataAccessConsent(address user, address entity, bool consentGiven) external onlyOwner {
        require(user != address(0), "DataAccessConsentManager: Invalid user address");
        require(entity != address(0), "DataAccessConsentManager: Invalid entity address");

        // Actualizar el consentimiento de acceso de datos
        dataAccessConsentStatus[user][entity] = consentGiven;
        dataAccessTimestamp[user][entity] = block.timestamp;

        // Emitir evento de actualización de consentimiento de acceso a datos
        emit DataAccessConsentUpdated(user, entity, consentGiven, block.timestamp);

        // Registrar el cambio en el historial de consentimientos
        string memory reason = consentGiven ? "Data access consent granted" : "Data access consent revoked";
        consentHistoryManager.recordConsentHistory(user, consentGiven, "data-access", entity, reason);
    }

    // Función para obtener el consentimiento de acceso a datos de un usuario para una entidad
    function getDataAccessConsent(address user, address entity) external view returns (bool, uint256) {
        return (dataAccessConsentStatus[user][entity], dataAccessTimestamp[user][entity]);
    }

    // Función para verificar si un usuario ha otorgado su consentimiento para el acceso a sus datos por una entidad
    function hasGivenDataAccessConsent(address user, address entity) external view returns (bool) {
        return dataAccessConsentStatus[user][entity];
    }

    // Función para obtener todos los consentimientos de acceso a datos de un usuario para todas las entidades
    function getAllDataAccessConsents(address user) external view returns (DataAccessConsent[] memory) {
        uint256 entityCount = 0;
        // Contar cuántas entidades tienen acceso a los datos del usuario
        for (uint256 i = 0; i < 256; i++) {
            address entity = _getEntityByIndex(i); // Función ficticia para obtener la entidad por índice
            if (entity == address(0)) break;
            if (dataAccessConsentStatus[user][entity]) entityCount++;
        }

        // Crear un array de consents para ese usuario
        DataAccessConsent[] memory dataAccessConsents = new DataAccessConsent[](entityCount);
        uint256 index = 0;
        for (uint256 i = 0; i < 256; i++) {
            address entity = _getEntityByIndex(i); // Función ficticia para obtener la entidad por índice
            if (entity == address(0)) break;
            if (dataAccessConsentStatus[user][entity]) {
                dataAccessConsents[index] = DataAccessConsent({
                    consentGiven: dataAccessConsentStatus[user][entity],
                    timestamp: dataAccessTimestamp[user][entity],
                    entity: entity
                });
                index++;
            }
        }

        return dataAccessConsents;
    }

    // Función interna para obtener la entidad por índice (esto depende de cómo estén definidas las entidades)
    function _getEntityByIndex(uint256 index) internal pure returns (address) {
        // Lógica para obtener la entidad según el índice. Este es solo un ejemplo ficticio.
        if (index == 0) return 0x1234567890abcdef1234567890abcdef12345678;
        if (index == 1) return 0xabcdefabcdefabcdefabcdefabcdefabcdefabcd;
        return address(0);
    }
}
