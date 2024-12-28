// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/access/Ownable.sol";
import "./ConsentHistoryManager.sol";
import "./ConsentController.sol";
import "./PrivacyConsentManager.sol";
import "./DataAccessConsentManager.sol";

contract MachineLearningConsentManager is Ownable {
    // Interfaces de otros contratos relacionados con el consentimiento
    ConsentHistoryManager private consentHistoryManager;
    ConsentController private consentController;
    PrivacyConsentManager private privacyConsentManager;
    DataAccessConsentManager private dataAccessConsentManager;

    // Mapeo de usuarios a si han dado su consentimiento para usar sus datos en Machine Learning
    mapping(address => bool) private mlConsentStatus; // [user] => consentGiven
    mapping(address => uint256) private mlConsentTimestamp; // [user] => timestamp

    // Eventos
    event MachineLearningConsentUpdated(address indexed user, bool consentGiven, uint256 timestamp);

    // Constructor para inicializar las dependencias de otros contratos
    constructor(
        address _consentHistoryManager,
        address _consentController,
        address _privacyConsentManager,
        address _dataAccessConsentManager
    ) {
        require(_consentHistoryManager != address(0), "MachineLearningConsentManager: Invalid ConsentHistoryManager address");
        require(_consentController != address(0), "MachineLearningConsentManager: Invalid ConsentController address");
        require(_privacyConsentManager != address(0), "MachineLearningConsentManager: Invalid PrivacyConsentManager address");
        require(_dataAccessConsentManager != address(0), "MachineLearningConsentManager: Invalid DataAccessConsentManager address");

        consentHistoryManager = ConsentHistoryManager(_consentHistoryManager);
        consentController = ConsentController(_consentController);
        privacyConsentManager = PrivacyConsentManager(_privacyConsentManager);
        dataAccessConsentManager = DataAccessConsentManager(_dataAccessConsentManager);
    }

    // Función para otorgar o revocar el consentimiento para usar los datos en Machine Learning
    function setMachineLearningConsent(address user, bool consentGiven) external onlyOwner {
        require(user != address(0), "MachineLearningConsentManager: Invalid user address");

        // Verificar si el usuario ha otorgado consentimiento para el acceso a sus datos
        require(dataAccessConsentManager.hasGivenDataAccessConsent(user, address(this)), "MachineLearningConsentManager: User has not granted data access consent");

        // Actualizar el consentimiento para el uso de datos en Machine Learning
        mlConsentStatus[user] = consentGiven;
        mlConsentTimestamp[user] = block.timestamp;

        // Emitir el evento de actualización de consentimiento
        emit MachineLearningConsentUpdated(user, consentGiven, block.timestamp);

        // Registrar el cambio en el historial de consentimientos
        string memory reason = consentGiven ? "Machine learning consent granted" : "Machine learning consent revoked";
        consentHistoryManager.recordConsentHistory(user, consentGiven, "machine-learning", address(this), reason);
    }

    // Función para obtener el consentimiento de Machine Learning de un usuario
    function getMachineLearningConsent(address user) external view returns (bool, uint256) {
        return (mlConsentStatus[user], mlConsentTimestamp[user]);
    }

    // Función para verificar si un usuario ha otorgado su consentimiento para usar sus datos en Machine Learning
    function hasGivenMachineLearningConsent(address user) external view returns (bool) {
        return mlConsentStatus[user];
    }

    // Función para obtener todos los consentimientos de Machine Learning para todos los usuarios
    function getAllMachineLearningConsents() external view returns (address[] memory, bool[] memory, uint256[] memory) {
        uint256 userCount = 0;
        // Contar cuántos usuarios han dado su consentimiento para Machine Learning
        for (uint256 i = 0; i < 256; i++) {
            address user = _getUserByIndex(i); // Función ficticia para obtener un usuario por índice
            if (user == address(0)) break;
            if (mlConsentStatus[user]) userCount++;
        }

        // Crear arrays para devolver todos los consentimientos
        address[] memory users = new address[](userCount);
        bool[] memory consents = new bool[](userCount);
        uint256[] memory timestamps = new uint256[](userCount);

        uint256 index = 0;
        for (uint256 i = 0; i < 256; i++) {
            address user = _getUserByIndex(i); // Función ficticia para obtener un usuario por índice
            if (user == address(0)) break;
            if (mlConsentStatus[user]) {
                users[index] = user;
                consents[index] = mlConsentStatus[user];
                timestamps[index] = mlConsentTimestamp[user];
                index++;
            }
        }

        return (users, consents, timestamps);
    }

    // Función interna para obtener un usuario por índice (esto depende de cómo se manejen los usuarios en el sistema)
    function _getUserByIndex(uint256 index) internal pure returns (address) {
        // Lógica para obtener un usuario por índice. Este es solo un ejemplo ficticio.
        if (index == 0) return 0x1234567890abcdef1234567890abcdef12345678;
        if (index == 1) return 0xabcdefabcdefabcdefabcdefabcdefabcdefabcd;
        return address(0);
    }
}
