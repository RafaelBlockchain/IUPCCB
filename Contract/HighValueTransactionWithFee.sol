// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

contract HighValueTransactionWithFee {
    address public creator = 0x37ecD018805ac8b0D34a535EC5C62A5C136F2265;  // Dirección del creador
    uint256 public feePercentage = 380;  // 3.8% fee
    uint256 public constant FEE_DENOMINATOR = 10000;  // Denominador para la tarifa (10000 = 100%)

    modifier onlyAdmin() {
        require(msg.sender == creator, "Not authorized");
        _;
    }

    constructor() {}

    // Función para realizar transacciones de alto valor con fee
    function executeTransaction(address recipient, uint256 amount) external payable {
        uint256 fee = (amount * feePercentage) / FEE_DENOMINATOR;
        uint256 amountAfterFee = amount - fee;

        require(msg.value >= fee, "Insufficient fee");

        // Transferir el monto después del fee al destinatario
        payable(recipient).transfer(amountAfterFee);

        // El fee se transfiere al creador
        payable(creator).transfer(fee);
    }

    // Función para actualizar el porcentaje de fee
    function setFeePercentage(uint256 newFeePercentage) external onlyAdmin {
        feePercentage = newFeePercentage;
    }
}
