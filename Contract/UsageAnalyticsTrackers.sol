// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/math/SafeMath.sol";

contract UsageAnalyticsTrackers is Ownable {
    using SafeMath for uint256;

    address public governanceToken;
    uint256 public feeBNB = 0.07 ether; // FEE de 0.07 BNB
    uint256 public feeToken; // Tarifa en el token ERC-20
    mapping(address => uint256) public userFees;
    mapping(address => bool) public authorizedRoles;
    
    // Eventos para auditoría
    event FeePaid(address indexed user, uint256 amount, uint256 timestamp);
    event DataStored(address indexed user, string dataType, string data, uint256 timestamp);
    event RoleAssigned(address indexed user, string role, uint256 timestamp);
    
    // Datos avanzados para análisis
    struct DataEntry {
        string dataType;
        string data;
        uint256 timestamp;
    }

    // Mapping para almacenamiento de datos
    mapping(address => DataEntry[]) public userData;

    constructor(address _governanceToken) {
        governanceToken = _governanceToken;
        feeToken = 100 * 10**18; // Asumimos que el token tiene 18 decimales
    }

    modifier onlyAuthorized() {
        require(authorizedRoles[msg.sender], "No autorizado");
        _;
    }

    modifier validPayment() {
        require(msg.value >= feeBNB, "Pago insuficiente de BNB");
        _;
    }

    // Función para pagar la tarifa con BNB
    function payFeeWithBNB() external payable validPayment {
        userFees[msg.sender] = userFees[msg.sender].add(msg.value);
        emit FeePaid(msg.sender, msg.value, block.timestamp);
    }

    // Función para pagar la tarifa con el token ERC-20
    function payFeeWithToken(uint256 amount) external {
        require(IERC20(governanceToken).transferFrom(msg.sender, address(this), amount), "Error en transferencia de tokens");
        userFees[msg.sender] = userFees[msg.sender].add(amount);
        emit FeePaid(msg.sender, amount, block.timestamp);
    }

    // Almacenar datos avanzados para un usuario
    function storeUserData(string memory dataType, string memory data) external onlyAuthorized {
        DataEntry memory newData = DataEntry({
            dataType: dataType,
            data: data,
            timestamp: block.timestamp
        });
        userData[msg.sender].push(newData);
        emit DataStored(msg.sender, dataType, data, block.timestamp);
    }

    // Asignación de roles con control granular
    function assignRole(address user, string memory role) external onlyOwner {
        authorizedRoles[user] = true;
        emit RoleAssigned(user, role, block.timestamp);
    }

    // Ajuste de tarifas
    function adjustFee(uint256 newFeeBNB, uint256 newFeeToken) external onlyOwner {
        feeBNB = newFeeBNB;
        feeToken = newFeeToken;
    }

    // Verificar los datos almacenados
    function getUserData(address user) external view returns (DataEntry[] memory) {
        return userData[user];
    }

    // Función de auditoría para verificar el estado de las tarifas de los usuarios
    function getUserFee(address user) external view returns (uint256) {
        return userFees[user];
    }

    // Funciones de emergencia (backup y recuperación de datos)
    function backupData(address user) external onlyOwner {
        // Lógica de respaldo de datos
    }

    function recoverData(address user) external onlyOwner {
        // Lógica de recuperación de datos
    }

    // Función para interactuar con APIs externas de análisis (integración)
    function interactWithExternalAPI(string memory apiEndpoint) external onlyAuthorized {
        // Lógica para interactuar con una API externa
    }
}
