// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/security/Pausable.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";

contract TransactionFeeManager is AccessControl, Pausable {
    // Roles
    bytes32 public constant SUPER_ADMIN_ROLE = keccak256("SUPER_ADMIN_ROLE");
    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");
    bytes32 public constant USER_ROLE = keccak256("USER_ROLE");

    // Estructura para descuentos
    struct UserDiscount {
        uint256 discountPercentage;
        uint256 transactionCount;
        uint256 lastTransactionTime;
    }

    // Variables del contrato
    uint256 public baseFee; // Tarifa base en porcentaje (ej. 3.8% es 380)
    uint256 public discountThreshold; // Umbral de transacciones para descuentos
    uint256 public maxDiscountPercentage; // Porcentaje máximo de descuento
    uint256 public gasPriceThreshold; // Umbral de gas para optimizar tarifas
    IERC20 public iupccbToken; // Token utilizado para pago
    mapping(address => UserDiscount) public userDiscounts; // Descuento por usuario
    mapping(address => uint256) public refundRequests; // Registro de solicitudes de reembolso

    event FeePaid(address indexed user, uint256 amountPaid, uint256 feePaid);
    event RefundIssued(address indexed user, uint256 refundedAmount);
    event DiscountApplied(address indexed user, uint256 discountPercentage);

    constructor(address tokenAddress, uint256 _baseFee, uint256 _discountThreshold, uint256 _maxDiscountPercentage, uint256 _gasPriceThreshold) {
        _setupRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _setupRole(SUPER_ADMIN_ROLE, msg.sender);
        _setupRole(ADMIN_ROLE, msg.sender);

        iupccbToken = IERC20(tokenAddress);
        baseFee = _baseFee;
        discountThreshold = _discountThreshold;
        maxDiscountPercentage = _maxDiscountPercentage;
        gasPriceThreshold = _gasPriceThreshold;
    }

    // Modificador de acceso solo para Admins o Super Admins
    modifier onlyAdmin() {
        require(hasRole(ADMIN_ROLE, msg.sender) || hasRole(SUPER_ADMIN_ROLE, msg.sender), "No permission");
        _;
    }

    // Pausar el contrato (solo para Super Admin)
    function pause() external onlyRole(SUPER_ADMIN_ROLE) {
        _pause();
    }

    // Reanudar el contrato (solo para Super Admin)
    function unpause() external onlyRole(SUPER_ADMIN_ROLE) {
        _unpause();
    }

    // Actualizar la tarifa base
    function setBaseFee(uint256 newFee) external onlyAdmin {
        baseFee = newFee;
    }

    // Actualizar umbral de descuento
    function setDiscountThreshold(uint256 newThreshold) external onlyAdmin {
        discountThreshold = newThreshold;
    }

    // Actualizar umbral de gas
    function setGasPriceThreshold(uint256 newThreshold) external onlyAdmin {
        gasPriceThreshold = newThreshold;
    }

    // Pagar tarifa de transacción
    function payTransactionFee() external whenNotPaused {
        uint256 fee = calculateFee(msg.sender);
        uint256 gasPrice = tx.gasprice;

        // Optimización de tarifas si el gas es bajo
        if (gasPrice < gasPriceThreshold) {
            fee = fee * 95 / 100; // Descuento del 5% si el gas es bajo
        }

        require(iupccbToken.transferFrom(msg.sender, address(this), fee), "Payment failed");

        emit FeePaid(msg.sender, iupccbToken.balanceOf(msg.sender), fee);
    }

    // Calcular la tarifa con descuento basado en el usuario
    function calculateFee(address user) public returns (uint256) {
        uint256 fee = baseFee;

        // Aplicar descuentos por actividad del usuario
        if (userDiscounts[user].transactionCount >= discountThreshold) {
            uint256 discount = userDiscounts[user].discountPercentage;
            if (discount > maxDiscountPercentage) {
                discount = maxDiscountPercentage; // Limitar al descuento máximo
            }

            fee = fee * (100 - discount) / 100;
            emit DiscountApplied(user, discount);
        }

        // Aumentar el contador de transacciones y aplicar descuento para la próxima
        userDiscounts[user].transactionCount++;
        userDiscounts[user].lastTransactionTime = block.timestamp;

        return fee;
    }

    // Solicitar reembolso de tarifa en caso de error
    function requestRefund() external whenNotPaused {
        require(refundRequests[msg.sender] == 0, "Refund already requested");
        refundRequests[msg.sender] = block.timestamp;

        // Lógica para evaluar si el reembolso es válido puede ser añadida aquí
    }

    // Emitir reembolso
    function issueRefund(address user) external onlyAdmin {
        uint256 refundAmount = refundRequests[user];
        require(refundAmount > 0, "No refund requested");

        // Aquí iría la lógica de reembolso (como una verificación de tiempo o condición)
        refundRequests[user] = 0;
        payable(user).transfer(refundAmount); // Reembolsar en ETH o ajustarlo para token

        emit RefundIssued(user, refundAmount);
    }

    // Obtener información sobre descuentos
    function getUserDiscount(address user) external view returns (uint256 discount, uint256 transactionCount) {
        return (userDiscounts[user].discountPercentage, userDiscounts[user].transactionCount);
    }

    // Fallback para recibir pagos nativos
    receive() external payable {}

    // Retirar fondos acumulados
    function withdrawFunds(address payable recipient) external onlyRole(SUPER_ADMIN_ROLE) {
        uint256 balance = address(this).balance;
        recipient.transfer(balance);
    }

    // Retirar tokens acumulados
    function withdrawTokens(address recipient) external onlyRole(SUPER_ADMIN_ROLE) {
        uint256 balance = iupccbToken.balanceOf(address(this));
        require(iupccbToken.transfer(recipient, balance), "Withdrawal failed");
    }
}
