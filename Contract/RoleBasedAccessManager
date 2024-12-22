// SPDX-License-Identifier: MIT
pragma solidity ^0.8.18;

import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/security/Pausable.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";

contract RoleBasedAccessManager is AccessControl, Pausable {
    // Roles
    bytes32 public constant ADMIN_ROLE = keccak256("ADMIN_ROLE");
    bytes32 public constant USER_ROLE = keccak256("USER_ROLE");
    bytes32 public constant SUPER_ADMIN_ROLE = keccak256("SUPER_ADMIN_ROLE");

    // Estructura para historial de roles
    struct RoleHistory {
        address user;
        bytes32 role;
        uint256 timestamp;
        string action;  // 'Assigned', 'Revoked', 'Updated'
    }

    RoleHistory[] private _roleHistory;

    // Estructura para las solicitudes de recuperación de acceso
    struct RecoveryRequest {
        address user;
        uint256 timestamp;
        bool isResolved;
    }

    mapping(address => RecoveryRequest) public recoveryRequests;
    mapping(bytes32 => uint256) public proposalVotes;

    IERC20 public iupccbToken;
    uint256 public registrationFee;
    uint256 public discountThreshold;
    uint256 public discountPercentage;

    uint256 public multisigRequiredSignatures;
    mapping(address => bool) public multisigAdmins;
    mapping(bytes32 => mapping(address => bool)) public rolePermissions;

    event RoleAssigned(address indexed user, bytes32 role, uint256 expiration);
    event RoleRevoked(address indexed user, bytes32 role);
    event RoleUpdated(address indexed user, bytes32 role, uint256 expiration);
    event FeePaid(address indexed user, uint256 amount);
    event RecoveryRequest(address indexed user, uint256 timestamp);
    event RecoveryRequestResolved(address indexed user, bool approved);
    event ProposalVoted(bytes32 proposalId, bool approved);
    event FeeWithdrawal(address indexed recipient, uint256 amount);

    constructor(
        address tokenAddress,
        uint256 _registrationFee,
        uint256 _discountThreshold,
        uint256 _discountPercentage,
        uint256 _multisigRequiredSignatures
    ) {
        _setupRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _setupRole(SUPER_ADMIN_ROLE, msg.sender);

        iupccbToken = IERC20(tokenAddress);
        registrationFee = _registrationFee;
        discountThreshold = _discountThreshold;
        discountPercentage = _discountPercentage;
        multisigRequiredSignatures = _multisigRequiredSignatures;
    }

    // Asignar roles con expiración
    function assignRole(address user, bytes32 role, uint256 duration) external onlyRole(ADMIN_ROLE) whenNotPaused {
        require(duration > 0, "Duration must be greater than zero");
        uint256 expiration = block.timestamp + duration;
        _roleHistory.push(RoleHistory(user, role, block.timestamp, "Assigned"));

        emit RoleAssigned(user, role, expiration);
    }

    // Revocar roles
    function revokeRole(address user) external onlyRole(ADMIN_ROLE) whenNotPaused {
        bytes32 currentRole = USER_ROLE;  // Default role if none is found
        _roleHistory.push(RoleHistory(user, currentRole, block.timestamp, "Revoked"));

        emit RoleRevoked(user, currentRole);
    }

    // Actualizar roles con nueva expiración
    function updateRole(address user, uint256 newDuration) external onlyRole(ADMIN_ROLE) whenNotPaused {
        require(newDuration > 0, "Duration must be greater than zero");

        uint256 newExpiration = block.timestamp + newDuration;
        _roleHistory.push(RoleHistory(user, USER_ROLE, block.timestamp, "Updated"));

        emit RoleUpdated(user, USER_ROLE, newExpiration);
    }

    // Pagar la tarifa de registro en IUPCCB con descuento si corresponde
    function payRegistrationFee() external whenNotPaused {
        uint256 fee = registrationFee;
        if (iupccbToken.balanceOf(msg.sender) >= discountThreshold) {
            fee = (fee * (100 - discountPercentage)) / 100;
        }
        require(iupccbToken.transferFrom(msg.sender, address(this), fee), "Fee payment failed");

        emit FeePaid(msg.sender, fee);
    }

    // Solicitar recuperación de acceso
    function requestAccessRecovery() external whenNotPaused {
        require(!recoveryRequests[msg.sender].isResolved, "Recovery already requested or resolved");
        recoveryRequests[msg.sender] = RecoveryRequest(msg.sender, block.timestamp, false);

        emit RecoveryRequest(msg.sender, block.timestamp);
    }

    // Resolver recuperación de acceso
    function resolveAccessRecovery(address user, bool approve) external onlyRole(SUPER_ADMIN_ROLE) whenNotPaused {
        require(recoveryRequests[user].user == user, "No recovery request for this user");
        recoveryRequests[user].isResolved = true;

        if (approve) {
            // Revocar roles o reasignar roles
            revokeRole(user);
            // Asignar un nuevo rol o restaurar su rol original
        }

        emit RecoveryRequestResolved(user, approve);
    }

    // Función de votación para propuestas
    function voteOnProposal(bytes32 proposalId, bool approve) external onlyRole(ADMIN_ROLE) whenNotPaused {
        require(proposalVotes[proposalId] < multisigRequiredSignatures, "Proposal has been finalized");

        if (approve) {
            proposalVotes[proposalId]++;
        }

        // Verificar si el número de votos es suficiente para aprobar la propuesta
        if (proposalVotes[proposalId] >= multisigRequiredSignatures) {
            // Ejecutar la acción propuesta (ej., cambio de rol)
            // executeProposalAction(proposalId);
        }

        emit ProposalVoted(proposalId, approve);
    }

    // Función para asignar permisos a roles específicos
    function assignRolePermission(bytes32 role, address user, bool permission) external onlyRole(SUPER_ADMIN_ROLE) {
        rolePermissions[role][user] = permission;
    }

    // Verificar los permisos de un rol
    function checkRolePermission(bytes32 role, address user) external view returns (bool) {
        return rolePermissions[role][user];
    }

    // Configuración de la firma de múltiples administradores
    function setMultisigAdmin(address admin, bool status) external onlyRole(SUPER_ADMIN_ROLE) {
        multisigAdmins[admin] = status;
    }

    // Configurar el número de firmas requeridas
    function setMultisigSignaturesRequired(uint256 count) external onlyRole(SUPER_ADMIN_ROLE) {
        multisigRequiredSignatures = count;
    }

    // Función de pausa y reanudación del contrato
    function pause() external onlyRole(SUPER_ADMIN_ROLE) {
        _pause();
    }

    function unpause() external onlyRole(SUPER_ADMIN_ROLE) {
        _unpause();
    }

    // Fallback para recibir tokens nativos
    receive() external payable {}

    // Retirar tarifas recaudadas
    function withdrawFees(address recipient) external onlyRole(SUPER_ADMIN_ROLE) {
        uint256 balance = address(this).balance;
        payable(recipient).transfer(balance);

        emit FeeWithdrawal(recipient, balance);
    }

    // Función de consulta de historial de roles
    function getRoleHistory() external view returns (RoleHistory[] memory) {
        return _roleHistory;
    }

    // Consultar el estado de la recuperación de acceso
    function getRecoveryRequestStatus(address user) external view returns (bool) {
        return recoveryRequests[user].isResolved;
    }

    // Consultar la propuesta de votación
    function getProposalVotes(bytes32 proposalId) external view returns (uint256) {
        return proposalVotes[proposalId];
    }
}
