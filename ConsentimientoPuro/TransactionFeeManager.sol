// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/math/SafeMath.sol";

contract TransactionFeeManager is Ownable {
    using SafeMath for uint256;

    // Tarifa fija para las transacciones
    uint256 public fixedTransactionFee;
    
    // Mapeo de direcciones para registrar las tarifas personalizadas por usuario
    mapping(address => uint256) public userCustomFees;
    
    // Monto total de tarifas recolectadas
    uint256 public totalFeesCollected;

    // Dirección de la billetera donde se transferirán las tarifas
    address public feeRecipient;

    // Evento para registrar la actualización de la tarifa fija
    event FixedTransactionFeeUpdated(uint256 newFee);

    // Evento para registrar la actualización de la tarifa personalizada para un usuario
    event CustomTransactionFeeUpdated(address indexed user, uint256 newFee);

    // Evento para registrar el cobro de tarifas
    event FeesCollected(address indexed user, uint256 feeAmount);

    // Constructor para establecer la tarifa fija inicial y la billetera de tarifas
    constructor(uint256 _fixedTransactionFee, address _feeRecipient) {
        require(_feeRecipient != address(0), "TransactionFeeManager: Invalid fee recipient address");
        fixedTransactionFee = _fixedTransactionFee;
        feeRecipient = _feeRecipient;
    }

    // Función para actualizar la tarifa fija de transacción
    function updateFixedTransactionFee(uint256 newFee) external onlyOwner {
        fixedTransactionFee = newFee;
        emit FixedTransactionFeeUpdated(newFee);
    }

    // Función para actualizar la tarifa personalizada de transacción para un usuario específico
    function updateUserCustomFee(address user, uint256 newFee) external onlyOwner {
        userCustomFees[user] = newFee;
        emit CustomTransactionFeeUpdated(user, newFee);
    }

    // Función para obtener la tarifa de transacción para un usuario
    function getTransactionFee(address user) public view returns (uint256) {
        // Si el usuario tiene una tarifa personalizada, usarla; de lo contrario, usar la tarifa fija
        return userCustomFees[user] > 0 ? userCustomFees[user] : fixedTransactionFee;
    }

    // Función para procesar una transacción y cobrar la tarifa correspondiente
    function processTransaction(uint256 amount) external {
        // Obtener la tarifa de transacción para el usuario
        uint256 fee = getTransactionFee(msg.sender);
        
        // Calcular la cantidad total a cobrar, que es un porcentaje de la cantidad de la transacción
        uint256 feeAmount = amount.mul(fee).div(100); // La tarifa es un porcentaje de la cantidad
        
        // Asegurarse de que la tarifa sea mayor que cero
        require(feeAmount > 0, "TransactionFeeManager: Fee cannot be zero");

        // Recolectar la tarifa y transferirla al destinatario de las tarifas
        totalFeesCollected = totalFeesCollected.add(feeAmount);

        // Emitir el evento de tarifas recolectadas
        emit FeesCollected(msg.sender, feeAmount);

        // Transferir la tarifa al destinatario de tarifas (por ejemplo, una wallet de la plataforma)
        (bool success, ) = feeRecipient.call{value: feeAmount}("");
        require(success, "TransactionFeeManager: Fee transfer failed");
    }

    // Función para consultar la tarifa fija de transacción
    function getFixedTransactionFee() external view returns (uint256) {
        return fixedTransactionFee;
    }

    // Función para consultar el destinatario de las tarifas
    function getFeeRecipient() external view returns (address) {
        return feeRecipient;
    }

    // Función para cambiar el destinatario de las tarifas (solo propietario)
    function updateFeeRecipient(address newFeeRecipient) external onlyOwner {
        require(newFeeRecipient != address(0), "TransactionFeeManager: Invalid fee recipient address");
        feeRecipient = newFeeRecipient;
    }

    // Función para obtener el monto total de tarifas recolectadas
    function getTotalFeesCollected() external view returns (uint256) {
        return totalFeesCollected;
    }

    // Función para retirar tarifas recolectadas por el propietario
    function withdrawFees(uint256 amount) external onlyOwner {
        require(amount <= totalFeesCollected, "TransactionFeeManager: Insufficient funds");
        totalFeesCollected = totalFeesCollected.sub(amount);
        (bool success, ) = msg.sender.call{value: amount}("");
        require(success, "TransactionFeeManager: Withdrawal failed");
    }

    // Función para aceptar ETH (si el contrato debe aceptar pagos)
    receive() external payable {}
}
