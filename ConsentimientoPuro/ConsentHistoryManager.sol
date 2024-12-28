// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/access/Ownable.sol";
import "./ConsentController.sol";
import "./ThirdPartyConsentManager.sol";
import "./PrivacyConsentManager.sol";

contract ConsentHistoryManager is Ownable {
    // Interfaces de otros contratos relacionados con el consentimiento
    ConsentController private consentController;
    ThirdPartyConsentManager private thirdPartyConsentManager;
    PrivacyConsentManager private privacyConsentManager;

    // Estructura para almacenar el historial de consentimientos de un usuario
    struct ConsentHistory {
        uint256 consentTimestamp;       // Timestamp cuando se otorgó o revocó el consentimiento
        bool consentGiven;              // Si el consentimiento fue otorgado o revocado
        string consentType;             // Tipo de consentimiento (ej: "thirdParty", "privacy")
        address thirdParty;             // Dirección del tercero (si aplica)
        string reason;                  // Razón para otorgar o revocar el consentimiento
    }

    // Mapeo de usuario a su historial de consentimientos
    mapping(address => ConsentHistory[]) private consentHistories;

    // Eventos
    event ConsentHistoryUpdated(address indexed user, bool consentGiven, string consentType, address indexed thirdParty, uint256 timestamp, string reason);

    // Constructor para inicializar las dependencias de otros contratos
    constructor(address _consentController, address _thirdPartyConsentManager, address _privacyConsentManager) {
        require(_consentController != address(0), "ConsentHistoryManager: Invalid ConsentController address");
        require(_thirdPartyConsentManager != address(0), "ConsentHistoryManager: Invalid ThirdPartyConsentManager address");
        require(_privacyConsentManager != address(0), "ConsentHistoryManager: Invalid PrivacyConsentManager address");

        consentController = ConsentController(_consentController);
        thirdPartyConsentManager = ThirdPartyConsentManager(_thirdPartyConsentManager);
        privacyConsentManager = PrivacyConsentManager(_privacyConsentManager);
    }

    // Función para registrar un cambio en el consentimiento
    function recordConsentHistory(address user, bool consentGiven, string memory consentType, address thirdParty, string memory reason) external onlyOwner {
        require(user != address(0), "ConsentHistoryManager: Invalid user address");

        // Asegurarse de que el tipo de consentimiento es válido
        require(
            keccak256(bytes(consentType)) == keccak256("thirdParty") || keccak256(bytes(consentType)) == keccak256("privacy"),
            "ConsentHistoryManager: Invalid consent type"
        );

        // Registrar el cambio en el historial de consentimientos
        consentHistories[user].push(ConsentHistory({
            consentTimestamp: block.timestamp,
            consentGiven: consentGiven,
            consentType: consentType,
            thirdParty: thirdParty,
            reason: reason
        }));

        // Emitir evento de actualización
        emit ConsentHistoryUpdated(user, consentGiven, consentType, thirdParty, block.timestamp, reason);
    }

    // Función para obtener el historial de consentimientos de un usuario
    function getConsentHistory(address user) external view returns (ConsentHistory[] memory) {
        return consentHistories[user];
    }

    // Función para obtener el último consentimiento de un usuario
    function getLastConsentHistory(address user) external view returns (ConsentHistory memory) {
        require(consentHistories[user].length > 0, "ConsentHistoryManager: No consent history found");
        return consentHistories[user][consentHistories[user].length - 1];
    }

    // Función para verificar si un usuario ha dado consentimiento para un tercero
    function hasGivenConsentForThirdParty(address user, address thirdParty) external view returns (bool) {
        for (uint256 i = 0; i < consentHistories[user].length; i++) {
            if (consentHistories[user][i].thirdParty == thirdParty && consentHistories[user][i].consentGiven) {
                return true;
            }
        }
        return false;
    }

    // Función para verificar si un usuario ha otorgado consentimiento para la privacidad
    function hasGivenPrivacyConsent(address user) external view returns (bool) {
        for (uint256 i = 0; i < consentHistories[user].length; i++) {
            if (keccak256(bytes(consentHistories[user][i].consentType)) == keccak256("privacy") && consentHistories[user][i].consentGiven) {
                return true;
            }
        }
        return false;
    }

    // Función para restablecer el historial de consentimientos (para fines administrativos)
    function resetConsentHistory(address user) external onlyOwner {
        delete consentHistories[user];
    }
}
