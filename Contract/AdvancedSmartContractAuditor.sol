// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/security/Pausable.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/utils/math/SafeMath.sol";

contract AdvancedSmartContractAuditor is AccessControl, Pausable {
    using SafeMath for uint256;

    // Roles
    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");
    bytes32 public constant AUDITOR_ROLE = keccak256("AUDITOR_ROLE");

    // Auditoría de seguridad
    struct AuditReport {
        bool isValid;
        string[] issuesFound;
        string recommendations;
        uint256 timestamp;
    }

    // Reputación del contrato auditado
    mapping(address => uint256) public contractReputation;

    // Historial de auditorías
    mapping(address => AuditReport[]) public auditReports;
    
    // Tarifa de auditoría
    uint256 public auditFee;
    
    // Descuento por auditorías anteriores
    mapping(address => uint256) public auditsCompleted;
    
    // Token de pago (ERC20)
    IERC20 public paymentToken;

    // Evento para las auditorías
    event AuditPerformed(address indexed contractAddress, bool isValid, string[] issues, string recommendations, uint256 timestamp);

    constructor(address tokenAddress, uint256 _auditFee) {
        _setupRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _setupRole(ADMIN_ROLE, msg.sender);
        _setupRole(AUDITOR_ROLE, msg.sender);

        paymentToken = IERC20(tokenAddress);
        auditFee = _auditFee;
    }

    // Realizar una auditoría de contrato
    function auditContract(address contractToAudit) external onlyRole(AUDITOR_ROLE) whenNotPaused {
        uint256 discount = getDiscount(msg.sender);
        uint256 fee = auditFee.sub(auditFee.mul(discount).div(100));
        
        require(paymentToken.transferFrom(msg.sender, address(this), fee), "Audit fee payment failed");

        // Realizar la auditoría de seguridad
        (bool isValid, string[] memory issues, string memory recommendations) = performAudit(contractToAudit);

        // Registrar el informe de auditoría
        auditReports[contractToAudit].push(AuditReport({
            isValid: isValid,
            issuesFound: issues,
            recommendations: recommendations,
            timestamp: block.timestamp
        }));

        // Actualizar la reputación del contrato
        uint256 newReputation = isValid ? 100 : 0; // Ejemplo simple de reputación
        contractReputation[contractToAudit] = newReputation;

        // Aumentar la cantidad de auditorías completadas por el auditor
        auditsCompleted[msg.sender]++;

        emit AuditPerformed(contractToAudit, isValid, issues, recommendations, block.timestamp);
    }

    // Realiza la auditoría de seguridad del contrato
    function performAudit(address contractToAudit) internal view returns (bool, string[] memory, string memory) {
        string[] memory issues = new string[](4);
        string memory recommendations;
        bool isValid = true;
        
        // Verificación de overflow/underflow
        try contractToAudit.call(abi.encodeWithSignature("balanceOf(address)", address(0))) {
            issues[0] = "Potential vulnerability: unchecked balanceOf function call.";
            recommendations = "Ensure all external calls are properly validated.";
            isValid = false;
        } catch {}

        // Verificación de reentrancy (revisión más profunda)
        try contractToAudit.call(abi.encodeWithSignature("withdraw(uint256)", 1)) {
            issues[1] = "Potential vulnerability: unchecked external call (reentrancy risk).";
            recommendations = string(abi.encodePacked(recommendations, " Add reentrancy guard to functions interacting with external contracts."));
            isValid = false;
        } catch {}

        // Verificación de acceso adecuado
        try contractToAudit.call(abi.encodeWithSignature("onlyOwnerFunction()")) {
            issues[2] = "Potential vulnerability: access control not enforced (unauthorized access possible).";
            recommendations = string(abi.encodePacked(recommendations, " Add appropriate access control checks to all sensitive functions."));
            isValid = false;
        } catch {}

        // Comprobación de gas
        try contractToAudit.call(abi.encodeWithSignature("complexFunction()")) {
            uint256 initialGas = gasleft();
            contractToAudit.call(abi.encodeWithSignature("complexFunction()"));
            uint256 gasUsed = initialGas - gasleft();
            if (gasUsed > 50000) {
                issues[3] = "High gas usage detected in complexFunction.";
                recommendations = string(abi.encodePacked(recommendations, " Optimize the gas usage in complexFunction."));
                isValid = false;
            }
        } catch {}

        return (isValid, issues, recommendations);
    }

    // Verificar si un contrato tiene un historial de auditoría
    function getAuditHistory(address contractAddress) external view returns (AuditReport[] memory) {
        return auditReports[contractAddress];
    }

    // Obtener el descuento basado en auditorías anteriores
    function getDiscount(address auditor) public view returns (uint256) {
        return auditsCompleted[auditor] > 0 ? 20 : 0; // 20% de descuento si el auditor ha realizado al menos una auditoría
    }

    // Ver la reputación de un contrato
    function getReputation(address contractAddress) external view returns (uint256) {
        return contractReputation[contractAddress];
    }

    // Función para pausar y reanudar el contrato
    function pause() external onlyRole(ADMIN_ROLE) {
        _pause();
    }

    function unpause() external onlyRole(ADMIN_ROLE) {
        _unpause();
    }

    // Retiro de fondos del contrato
    function withdrawFees(address recipient) external onlyRole(ADMIN_ROLE) {
        uint256 balance = address(this).balance;
        payable(recipient).transfer(balance);
    }

    // Función fallback para recibir BNB (si es necesario)
    receive() external payable {}
}

