// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/security/Pausable.sol";
import "@openzeppelin/contracts/utils/math/SafeMath.sol";

contract RoleBasedAccessManager is AccessControl, Pausable {
    using SafeMath for uint256;

    // Roles
    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");
    bytes32 public constant MANAGER_ROLE = keccak256("MANAGER_ROLE");
    bytes32 public constant USER_ROLE = keccak256("USER_ROLE");

    // Tarifas
    uint256 public constant ROLE_ASSIGNMENT_FEE_BNB = 0.07 ether;
    uint256 public constant ROLE_ASSIGNMENT_FEE_PERCENT = 38; // 3.8%

    // Eventos
    event RoleAssigned(address indexed account, bytes32 role, uint256 timestamp);
    event RoleRevoked(address indexed account, bytes32 role, uint256 timestamp);

    // Constructor
    constructor() {
        _setupRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _setupRole(ADMIN_ROLE, msg.sender);
    }

    /**
     * @dev Asigna un rol a una dirección específica.
     * @param account Dirección a la que se asignará el rol.
     * @param role Rol que se asignará.
     */
    function assignRole(address account, bytes32 role) external payable onlyRole(ADMIN_ROLE) whenNotPaused {
        require(msg.value >= ROLE_ASSIGNMENT_FEE_BNB, "Insufficient BNB for role assignment");
        require(account != address(0), "Invalid account address");
        require(!hasRole(role, account), "Account already has this role");

        _grantRole(role, account);
        emit RoleAssigned(account, role, block.timestamp);
    }

    /**
     * @dev Revoca un rol de una dirección específica.
     * @param account Dirección de la que se revocará el rol.
     * @param role Rol que se revocará.
     */
    function revokeRole(address account, bytes32 role) external onlyRole(ADMIN_ROLE) whenNotPaused {
        require(account != address(0), "Invalid account address");
        require(hasRole(role, account), "Account does not have this role");

        _revokeRole(role, account);
        emit RoleRevoked(account, role, block.timestamp);
    }

    /**
     * @dev Verifica si una dirección tiene un rol específico.
     * @param account Dirección que se verificará.
     * @param role Rol que se verificará.
     * @return bool Verdadero si la dirección tiene el rol, falso de lo contrario.
     */
    function hasRole(address account, bytes32 role) public view returns (bool) {
        return super.hasRole(role, account);
    }

    /**
     * @dev Pausa todas las operaciones del contrato.
     */
    function pause() external onlyRole(ADMIN_ROLE) {
        _pause();
    }

    /**
     * @dev Reanuda todas las operaciones del contrato.
     */
    function unpause() external onlyRole(ADMIN_ROLE) {
        _unpause();
    }

    /**
     * @dev Retira los fondos acumulados en el contrato.
     * @param recipient Dirección que recibirá los fondos retirados.
     */
    function withdrawFunds(address payable recipient) external onlyRole(ADMIN_ROLE) {
        require(recipient != address(0), "Invalid recipient address");
        uint256 balance = address(this).balance;
        require(balance > 0, "No funds to withdraw");

        recipient.transfer(balance);
    }

    // Función para recibir BNB
    receive() external payable {}

    // Función de fallback
    fallback() external payable {}
}
