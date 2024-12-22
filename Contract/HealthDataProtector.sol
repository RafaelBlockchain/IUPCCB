// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/utils/Address.sol";

// Implementación de la infraestructura multi-cadena
interface IOraculo {
    function getExternalData() external view returns (bytes32);
}

contract HealthDataProtector is Ownable {
    using Address for address;

    uint256 public fee = 0.07 ether;  // Fee de 0.07 BNB
    mapping(address => bool) public whitelistedOracles;
    mapping(address => bool) public approvedDataAccess;
    mapping(address => mapping(uint256 => bytes32)) public healthDataHistory;
    mapping(address => uint256) public dataVersion;

    IOraculo public oracle;

    event DataProtected(address indexed user, uint256 version, bytes32 dataHash);
    event DataAccessed(address indexed user, address indexed accessor);
    event DataVersionUpdated(address indexed user, uint256 newVersion);
    event FeeUpdated(uint256 newFee);

    // Constructor para inicializar el oráculo y otras configuraciones
    constructor(address _oracle) {
        oracle = IOraculo(_oracle);
    }

    modifier validFee() {
        require(msg.value >= fee, "Insufficient fee");
        _;
    }

    modifier onlyWhitelistedOracle() {
        require(whitelistedOracles[msg.sender], "Not a whitelisted oracle");
        _;
    }

    // Función para agregar oráculos confiables
    function addWhitelistedOracle(address _oracle) external onlyOwner {
        whitelistedOracles[_oracle] = true;
    }

    // Función para eliminar oráculos de la lista blanca
    function removeWhitelistedOracle(address _oracle) external onlyOwner {
        whitelistedOracles[_oracle] = false;
    }

    // Función para permitir que los usuarios actualicen sus datos de salud
    function updateHealthData(bytes32 _dataHash) external payable validFee {
        uint256 version = dataVersion[msg.sender] + 1;
        healthDataHistory[msg.sender][version] = _dataHash;
        dataVersion[msg.sender] = version;

        emit DataProtected(msg.sender, version, _dataHash);
    }

    // Función para permitir el acceso de terceros a los datos de salud del usuario
    function allowDataAccess(address _accessor) external {
        approvedDataAccess[_accessor] = true;
    }

    function revokeDataAccess(address _accessor) external {
        approvedDataAccess[_accessor] = false;
    }

    // Función para que los usuarios o terceros accedan a los datos de salud
    function accessHealthData(address _user) external view returns (bytes32 dataHash) {
        require(approvedDataAccess[msg.sender], "Access not granted");
        uint256 version = dataVersion[_user];
        dataHash = healthDataHistory[_user][version];
        
        emit DataAccessed(_user, msg.sender);
    }

    // Función para obtener datos externos mediante un oráculo
    function fetchExternalData() external onlyWhitelistedOracle returns (bytes32) {
        return oracle.getExternalData();
    }

    // Función para actualizar la versión de los datos
    function updateDataVersion(uint256 _newVersion) external onlyOwner {
        dataVersion[msg.sender] = _newVersion;
        emit DataVersionUpdated(msg.sender, _newVersion);
    }

    // Función para actualizar la tarifa de protección de datos
    function updateFee(uint256 _newFee) external onlyOwner {
        fee = _newFee;
        emit FeeUpdated(_newFee);
    }

    // Función para obtener los datos históricos de salud de un usuario
    function getHealthDataHistory(address _user) external view returns (bytes32[] memory) {
        uint256 version = dataVersion[_user];
        bytes32[] memory dataHistory = new bytes32[](version);

        for (uint256 i = 1; i <= version; i++) {
            dataHistory[i-1] = healthDataHistory[_user][i];
        }

        return dataHistory;
    }

    // Función de retiro para el propietario
    function withdraw() external onlyOwner {
        payable(owner()).transfer(address(this).balance);
    }

    // Función para comprobar si un dato está protegido
    function isDataProtected(address _user, uint256 _version) external view returns (bool) {
        return healthDataHistory[_user][_version] != bytes32(0);
    }
}
