// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/math/SafeMath.sol";

contract FeeDistributionManager is Ownable {
    using SafeMath for uint256;

    // Dirección de los destinatarios de las tarifas y sus porcentajes
    struct FeeRecipient {
        address recipientAddress;
        uint256 percentage;  // porcentaje de la tarifa a distribuir
    }

    // Lista de destinatarios
    FeeRecipient[] public recipients;

    // Evento para registrar la distribución de tarifas
    event FeesDistributed(uint256 totalAmount, uint256[] amountsDistributed);

    // Monto total de tarifas recolectadas
    uint256 public totalFeesCollected;

    // Función para agregar un nuevo destinatario
    function addRecipient(address recipientAddress, uint256 percentage) external onlyOwner {
        require(recipientAddress != address(0), "FeeDistributionManager: Invalid address");
        require(percentage > 0, "FeeDistributionManager: Percentage must be greater than zero");
        require(percentage <= 100, "FeeDistributionManager: Percentage cannot exceed 100");

        // Agregar el nuevo destinatario y su porcentaje
        recipients.push(FeeRecipient(recipientAddress, percentage));
    }

    // Función para actualizar el porcentaje de un destinatario
    function updateRecipientPercentage(uint256 recipientIndex, uint256 newPercentage) external onlyOwner {
        require(recipientIndex < recipients.length, "FeeDistributionManager: Invalid recipient index");
        require(newPercentage > 0, "FeeDistributionManager: Percentage must be greater than zero");
        require(newPercentage <= 100, "FeeDistributionManager: Percentage cannot exceed 100");

        // Actualizar el porcentaje del destinatario
        recipients[recipientIndex].percentage = newPercentage;
    }

    // Función para eliminar un destinatario
    function removeRecipient(uint256 recipientIndex) external onlyOwner {
        require(recipientIndex < recipients.length, "FeeDistributionManager: Invalid recipient index");

        // Eliminar destinatario
        for (uint256 i = recipientIndex; i < recipients.length - 1; i++) {
            recipients[i] = recipients[i + 1];
        }
        recipients.pop();
    }

    // Función para distribuir las tarifas recolectadas entre los destinatarios
    function distributeFees() external onlyOwner {
        require(totalFeesCollected > 0, "FeeDistributionManager: No fees to distribute");

        uint256 totalDistributed = 0;
        uint256[] memory amountsDistributed = new uint256[](recipients.length);

        // Distribuir las tarifas entre los destinatarios
        for (uint256 i = 0; i < recipients.length; i++) {
            uint256 amountToDistribute = totalFeesCollected.mul(recipients[i].percentage).div(100);
            amountsDistributed[i] = amountToDistribute;
            totalDistributed = totalDistributed.add(amountToDistribute);

            // Transferir la tarifa al destinatario
            (bool success, ) = recipients[i].recipientAddress.call{value: amountToDistribute}("");
            require(success, "FeeDistributionManager: Transfer failed");
        }

        // Asegurarse de que el total distribuido sea igual al monto de tarifas recolectadas
        require(totalDistributed == totalFeesCollected, "FeeDistributionManager: Incorrect total distribution");

        // Emitir evento de distribución de tarifas
        emit FeesDistributed(totalFeesCollected, amountsDistributed);

        // Resetear las tarifas recolectadas después de la distribución
        totalFeesCollected = 0;
    }

    // Función para consultar el total de tarifas recolectadas
    function getTotalFeesCollected() external view returns (uint256) {
        return totalFeesCollected;
    }

    // Función para actualizar el total de tarifas recolectadas (solo propietario)
    function updateTotalFeesCollected(uint256 amount) external onlyOwner {
        totalFeesCollected = amount;
    }

    // Función para recibir ETH (si el contrato debe aceptar pagos)
    receive() external payable {
        totalFeesCollected = totalFeesCollected.add(msg.value);
    }
}
