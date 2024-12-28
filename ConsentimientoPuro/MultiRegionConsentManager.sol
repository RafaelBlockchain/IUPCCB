// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/access/Ownable.sol";
import "./ConsentHistoryManager.sol";
import "./ConsentController.sol";
import "./PrivacyConsentManager.sol";

contract MultiRegionConsentManager is Ownable {
    // Interfaces de otros contratos relacionados con el consentimiento
    ConsentHistoryManager private consentHistoryManager;
    ConsentController private consentController;
    PrivacyConsentManager private privacyConsentManager;

    // Mapeo de usuarios a regiones y su consentimiento
    mapping(address => mapping(string => bool)) private regionConsentStatus;
    mapping(address => mapping(string => uint256)) private regionConsentTimestamp;

    // Estructura para representar el consentimiento por región
    struct RegionConsent {
        bool consentGiven;               // Si el consentimiento fue otorgado o revocado
        uint256 timestamp;               // Timestamp del cambio
        string region;                   // Región asociada
    }

    // Eventos
    event RegionConsentUpdated(address indexed user, string region, bool consentGiven, uint256 timestamp);

    // Constructor para inicializar las dependencias de otros contratos
    constructor(address _consentHistoryManager, address _consentController, address _privacyConsentManager) {
        require(_consentHistoryManager != address(0), "MultiRegionConsentManager: Invalid ConsentHistoryManager address");
        require(_consentController != address(0), "MultiRegionConsentManager: Invalid ConsentController address");
        require(_privacyConsentManager != address(0), "MultiRegionConsentManager: Invalid PrivacyConsentManager address");

        consentHistoryManager = ConsentHistoryManager(_consentHistoryManager);
        consentController = ConsentController(_consentController);
        privacyConsentManager = PrivacyConsentManager(_privacyConsentManager);
    }

    // Función para otorgar o revocar el consentimiento en una región específica
    function setRegionConsent(address user, string memory region, bool consentGiven) external onlyOwner {
        require(user != address(0), "MultiRegionConsentManager: Invalid user address");
        require(bytes(region).length > 0, "MultiRegionConsentManager: Region must be specified");

        // Actualizar el consentimiento para la región específica
        regionConsentStatus[user][region] = consentGiven;
        regionConsentTimestamp[user][region] = block.timestamp;

        // Emitir evento de actualización de consentimiento por región
        emit RegionConsentUpdated(user, region, consentGiven, block.timestamp);

        // Registrar el cambio en el historial de consentimientos
        string memory reason = consentGiven ? "Consent given for region" : "Consent revoked for region";
        consentHistoryManager.recordConsentHistory(user, consentGiven, "region", address(0), reason);
    }

    // Función para obtener el consentimiento de un usuario para una región específica
    function getRegionConsent(address user, string memory region) external view returns (bool, uint256) {
        return (regionConsentStatus[user][region], regionConsentTimestamp[user][region]);
    }

    // Función para verificar si un usuario ha otorgado su consentimiento para una región específica
    function hasGivenRegionConsent(address user, string memory region) external view returns (bool) {
        return regionConsentStatus[user][region];
    }

    // Función para obtener todos los consentimientos de un usuario para todas las regiones
    function getAllRegionConsents(address user) external view returns (RegionConsent[] memory) {
        uint256 regionCount = 0;
        // Contar cuántas regiones tiene el usuario
        for (uint256 i = 0; i < 256; i++) {
            string memory region = _getRegionByIndex(i); // Función ficticia para obtener el nombre de la región por índice
            if (bytes(region).length == 0) break;
            if (regionConsentStatus[user][region]) regionCount++;
        }

        // Crear un array de consents para ese usuario
        RegionConsent[] memory regionConsents = new RegionConsent[](regionCount);
        uint256 index = 0;
        for (uint256 i = 0; i < 256; i++) {
            string memory region = _getRegionByIndex(i); // Función ficticia para obtener el nombre de la región por índice
            if (bytes(region).length == 0) break;
            if (regionConsentStatus[user][region]) {
                regionConsents[index] = RegionConsent({
                    consentGiven: regionConsentStatus[user][region],
                    timestamp: regionConsentTimestamp[user][region],
                    region: region
                });
                index++;
            }
        }

        return regionConsents;
    }

    // Función interna para obtener el nombre de la región (esto depende de cómo estén definidas las regiones)
    function _getRegionByIndex(uint256 index) internal pure returns (string memory) {
        // Lógica para obtener el nombre de la región según el índice. Este es solo un ejemplo ficticio.
        if (index == 0) return "US";
        if (index == 1) return "EU";
        if (index == 2) return "ASIA";
        return "";
    }
}
