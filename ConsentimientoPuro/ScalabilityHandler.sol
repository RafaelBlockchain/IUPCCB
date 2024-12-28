// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/math/SafeMath.sol";

contract ScalabilityHandler is Ownable {
    using SafeMath for uint256;

    // Limite de transacciones por bloque
    uint256 public transactionLimit;
    
    // Limite de usuarios simultáneos
    uint256 public userLimit;

    // Dirección del contrato de monitoreo de rendimiento
    address public performanceMonitor;

    // Variables para ajustar la tasa dinámica de transacciones
    uint256 public baseTransactionFee; // Tarifa base para transacciones
    uint256 public dynamicTransactionFee; // Tarifa dinámica calculada
    uint256 public transactionThreshold; // Umbral para aplicar ajuste dinámico

    // Mapeo de direcciones de usuarios para controlar el número de transacciones
    mapping(address => uint256) public userTransactions;

    // Eventos para monitorear escalabilidad
    event TransactionLimitUpdated(uint256 newLimit);
    event UserLimitUpdated(uint256 newLimit);
    event PerformanceMonitorUpdated(address newMonitor);
    event DynamicFeeUpdated(uint256 newFee);
    event TransactionProcessed(address indexed user, uint256 amount, uint256 fee);

    // Constructor para inicializar los límites y tarifas
    constructor(
        uint256 _transactionLimit,
        uint256 _userLimit,
        uint256 _baseTransactionFee,
        uint256 _transactionThreshold
    ) {
        transactionLimit = _transactionLimit;
        userLimit = _userLimit;
        baseTransactionFee = _baseTransactionFee;
        dynamicTransactionFee = baseTransactionFee;
        transactionThreshold = _transactionThreshold;
    }

    // Función para actualizar el límite de transacciones por bloque
    function updateTransactionLimit(uint256 newLimit) external onlyOwner {
        transactionLimit = newLimit;
        emit TransactionLimitUpdated(newLimit);
    }

    // Función para actualizar el límite de usuarios simultáneos
    function updateUserLimit(uint256 newLimit) external onlyOwner {
        userLimit = newLimit;
        emit UserLimitUpdated(newLimit);
    }

    // Función para actualizar la dirección del contrato de monitoreo de rendimiento
    function updatePerformanceMonitor(address newMonitor) external onlyOwner {
        require(newMonitor != address(0), "ScalabilityHandler: Invalid monitor address");
        performanceMonitor = newMonitor;
        emit PerformanceMonitorUpdated(newMonitor);
    }

    // Función para ajustar dinámicamente la tarifa de transacción
    function adjustTransactionFee(uint256 currentTransactions) public onlyOwner {
        if (currentTransactions > transactionThreshold) {
            uint256 increaseFactor = currentTransactions.sub(transactionThreshold).div(100); // Ajuste proporcional
            dynamicTransactionFee = baseTransactionFee.add(increaseFactor);
        } else {
            dynamicTransactionFee = baseTransactionFee;
        }
        emit DynamicFeeUpdated(dynamicTransactionFee);
    }

    // Función para procesar una transacción (en este ejemplo, el pago de tarifas)
    function processTransaction(uint256 amount) external {
        require(amount <= transactionLimit, "ScalabilityHandler: Transaction exceeds limit");

        // Verificar el número de transacciones realizadas por el usuario
        uint256 userTransactionCount = userTransactions[msg.sender];
        require(userTransactionCount < userLimit, "ScalabilityHandler: User transaction limit reached");

        // Calcular la tarifa de transacción
        uint256 fee = amount.mul(dynamicTransactionFee).div(100); // La tarifa es un porcentaje de la cantidad
        require(fee > 0, "ScalabilityHandler: Fee cannot be zero");

        // Actualizar las transacciones realizadas por el usuario
        userTransactions[msg.sender] = userTransactionCount.add(1);

        // Emitir el evento de transacción procesada
        emit TransactionProcessed(msg.sender, amount, fee);
    }

    // Función para consultar la tarifa dinámica de transacción
    function getDynamicTransactionFee() external view returns (uint256) {
        return dynamicTransactionFee;
    }

    // Función para consultar el número de transacciones realizadas por un usuario
    function getUserTransactionCount(address user) external view returns (uint256) {
        return userTransactions[user];
    }

    // Función para consultar los límites actuales de transacciones y usuarios
    function getScalabilityLimits() external view returns (uint256, uint256) {
        return (transactionLimit, userLimit);
    }

    // Función para verificar si se ha alcanzado el límite de transacciones por bloque
    function isTransactionLimitReached(uint256 currentTransactions) external view returns (bool) {
        return currentTransactions >= transactionLimit;
    }
}
