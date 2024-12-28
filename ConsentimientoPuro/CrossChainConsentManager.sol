// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/access/Ownable.sol";
import "./ConsentHistoryManager.sol";
import "./ConsentController.sol";
import "./PrivacyConsentManager.sol";
import "./DataAccessConsentManager.sol";

contract CrossChainConsentManager is Ownable {
    // Interfaces de otros contratos relacionados con el consentimiento
    ConsentHistoryManager private consentHistoryManager;
    ConsentController private consentController;
    PrivacyConsentManager private privacyConsentManager;
    DataAccessConsentManager private dataAccessConsentManager;

    // Mapeo de usuarios a su consentimiento para interacciones cross-chain
    mapping(address => bool) private crossChainConsentStatus; // [user] => consentGiven
    mapping(address => uint256) private crossChainConsentTimestamp; // [user] => timestamp
    mapping(address => string) private crossChainConsentReasons; // [user] => reason for consent change

    // Eventos
    event CrossChainConsentUpdated(address indexed user, bool consentGiven, uint256 timestamp, string reason);

    // Constructor para inicializar las dependencias de otros contratos
    constructor(
        address _consentHistoryManager,
        address _consentController,
        address _privacyConsentManager,
        address _dataAccessConsentManager
    ) {
        require(_consentHistoryManager != address(0), "CrossChainConsentManager: Invalid ConsentHistoryManager address");
        require(_consentController != address(0), "CrossChainConsentManager: Invalid ConsentController address");
        require(_privacyConsentManager != address(0), "CrossChainConsentManager: Invalid PrivacyConsentManager address");
        require(_dataAccessConsentManager != address(0), "CrossChainConsentManager: Invalid DataAccessConsentManager address");

        consentHistoryManager = ConsentHistoryManager(_consentHistoryManager);
        consentController = ConsentController(_consentController);
        privacyConsentManager = PrivacyConsentManager(_privacyConsentManager);
        dataAccessConsentManager = DataAccessConsentManager(_dataAccessConsentManager);
    }

    // Función para otorgar o revocar el consentimiento cross-chain de un usuario
    function setCrossChainConsent(address user, bool consentGiven, string memory reason) external onlyOwner {
        require(user != address(0), "CrossChainConsentManager: Invalid user address");

        // Verificar si el usuario ha otorgado consentimiento para el acceso a sus datos
        require(dataAccessConsentManager.hasGivenDataAccessConsent(user, address(this)), "CrossChainConsentManager: User has not granted data access consent");

        // Actualizar el consentimiento cross-chain
        crossChainConsentStatus[user] = consentGiven;
        crossChainConsentTimestamp[user] = block.timestamp;
        crossChainConsentReasons[user] = reason;

        // Emitir el evento de actualización de consentimiento
        emit CrossChainConsentUpdated(user, consentGiven, block.timestamp, reason);

        // Registrar el cambio en el historial de consentimientos
        string memory actionReason = consentGiven ? "Cross-chain consent granted" : "Cross-chain consent revoked";
        consentHistoryManager.recordConsentHistory(user, consentGiven, "cross-chain-consent", address(this), actionReason);
    }

    // Función para obtener el consentimiento cross-chain de un usuario
    function getCrossChainConsent(address user) external view returns (bool, uint256, string memory) {
        return (crossChainConsentStatus[user], crossChainConsentTimestamp[user], crossChainConsentReasons[user]);
    }

    // Función para verificar si un usuario ha otorgado su consentimiento cross-chain
    function hasGivenCrossChainConsent(address user) external view returns (bool) {
        return crossChainConsentStatus[user];
    }

    // Función para obtener todos los consentimientos cross-chain de todos los usuarios
    function getAllCrossChainConsents() external view returns (address[] memory, bool[] memory, uint256[] memory, string[] memory) {
        uint256 userCount = 0;
        // Contar cuántos usuarios han dado su consentimiento cross-chain
        for (uint256 i = 0; i < 256; i++) {
            address user = _getUserByIndex(i); // Función ficticia para obtener un usuario por índice
            if (user == address(0)) break;
            if (crossChainConsentStatus[user]) userCount++;
        }

        // Crear arrays para devolver todos los consentimientos cross-chain
        address[] memory users = new address[](userCount);
        bool[] memory consents = new bool[](userCount);
        uint256[] memory timestamps = new uint256[](userCount);
        string[] memory reasons = new string[](userCount);

        uint256 index = 0;
        for (uint256 i = 0; i < 256; i++) {
            address user = _getUserByIndex(i); // Función ficticia para obtener un usuario por índice
            if (user == address(0)) break;
            if (crossChainConsentStatus[user]) {
                users[index] = user;
                consents[index] = crossChainConsentStatus[user];
                timestamps[index] = crossChainConsentTimestamp[user];
                reasons[index] = crossChainConsentReasons[user];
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
