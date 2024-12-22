// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

// Importaciones de contratos OpenZeppelin
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";

// Interfaces para DApp Interaction y Oráculo (si es necesario)
interface IDAppInteraction {
    function interactWithDApp(address user, uint256 amount) external;
}

interface IOracle {
    function getPrice(address token) external view returns (uint256);
}

// Funcionalidad avanzada del contrato
contract MultiChainDAppInteractionManager is Ownable, AccessControl, ReentrancyGuard {
    uint256 public feePercentage = 380; // 3.8% Fee, representado en base 10000
    uint256 public feeFixed = 0.07 * 10**18; // Fee fijo en BNB (0.07 BNB)
    
    address public dAppInteractionAddress;
    address public oracleAddress;

    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");
    bytes32 public constant USER_ROLE = keccak256("USER_ROLE");

    // Eventos
    event FeeApplied(address indexed user, uint256 feeAmount);
    event DAppInteracted(address indexed user, uint256 amount);
    event RoleAssigned(address indexed user, bytes32 role);
    event FundsRecovered(address indexed token, uint256 amount);
    event RoleUpdated(address indexed user, bytes32 oldRole, bytes32 newRole);
    event GasOptimized(uint256 amount);
    event EmergencyPaused();

    // Modificadores
    modifier applyFee(uint256 amount) {
        uint256 feeAmount = (amount * feePercentage) / 10000;
        emit FeeApplied(msg.sender, feeAmount);
        _;
    }

    modifier onlyUser() {
        require(hasRole(USER_ROLE, msg.sender), "Access denied: User only");
        _;
    }

    modifier onlyAdmin() {
        require(hasRole(ADMIN_ROLE, msg.sender), "Access denied: Admin only");
        _;
    }

    // Constructor del contrato
    constructor(address _dAppInteractionAddress, address _oracleAddress) {
        dAppInteractionAddress = _dAppInteractionAddress;
        oracleAddress = _oracleAddress;
        _setupRole(ADMIN_ROLE, msg.sender);
        _setupRole(USER_ROLE, msg.sender);
    }

    // Función para interactuar con una DApp y aplicar un fee de 3.8%
    function interactWithDApp(address user, uint256 amount) public onlyUser applyFee(amount) nonReentrant {
        // Lógica para interactuar con la DApp externa
        IDAppInteraction(dAppInteractionAddress).interactWithDApp(user, amount);
        emit DAppInteracted(user, amount);
    }

    // Función para recuperar tokens (si se envían erróneamente al contrato)
    function recoverTokens(address token, uint256 amount) public onlyAdmin {
        IERC20(token).transfer(msg.sender, amount);
        emit FundsRecovered(token, amount);
    }

    // Función para cambiar la dirección de la DApp a la que se interactúa
    function setDAppInteractionAddress(address _dAppInteractionAddress) public onlyAdmin {
        dAppInteractionAddress = _dAppInteractionAddress;
    }

    // Función para cambiar la dirección del oráculo
    function setOracleAddress(address _oracleAddress) public onlyAdmin {
        oracleAddress = _oracleAddress;
    }

    // Función para ver el fee aplicado a una cantidad
    function getFeeAmount(uint256 amount) public view returns (uint256) {
        return (amount * feePercentage) / 10000;
    }

    // Función para asignar roles a los usuarios
    function assignRole(address user, bytes32 role) public onlyAdmin {
        bytes32 oldRole = getRole(user);
        grantRole(role, user);
        revokeRole(oldRole, user);
        emit RoleAssigned(user, role);
        emit RoleUpdated(user, oldRole, role);
    }

    // Función para revocar roles de los usuarios
    function revokeRole(address user, bytes32 role) public onlyAdmin {
        revokeRole(role, user);
        emit RoleAssigned(user, role);
    }

    // Función para actualizar el fee del contrato
    function updateFeePercentage(uint256 newFeePercentage) public onlyAdmin {
        require(newFeePercentage <= 1000, "Fee too high"); // Limitar el fee a un máximo de 10%
        feePercentage = newFeePercentage;
    }

    // Función para recibir fondos (BNB)
    receive() external payable {}

    // Función para la gestión de gas en la red
    function optimizeGas(uint256 amount) public onlyAdmin {
        // Lógica para optimizar gas (ej. fragmentar transacciones si es necesario)
        emit GasOptimized(amount);
    }

    // Función para obtener el precio de un activo desde el oráculo
    function getPriceFromOracle(address token) public view returns (uint256) {
        return IOracle(oracleAddress).getPrice(token);
    }

    // Función de emergencia para pausas o cambios rápidos
    function emergencyPause() public onlyAdmin {
        // Aquí puedes integrar la lógica para pausar funciones críticas en caso de emergencia
        emit EmergencyPaused();
    }
}
