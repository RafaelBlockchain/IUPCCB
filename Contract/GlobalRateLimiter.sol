// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC721/IERC721.sol";
import "@openzeppelin/contracts/utils/math/SafeMath.sol";
import "@openzeppelin/contracts/utils/Address.sol";

contract GlobalRateLimiter is Ownable {
    using SafeMath for uint256;
    using Address for address;

    // Definición de las redes soportadas
    address public ethBridge;
    address public polygonBridge;
    address public bscBridge;

    // Tarifa por el uso del contrato (0.07 BNB)
    uint256 public fee = 0.07 ether;

    // Limite global de transacciones (en segundos)
    uint256 public timeLimit = 24 hours;
    uint256 public maxTransactionsPerPeriod = 5;

    // Mapeo de las transacciones de cada usuario
    mapping(address => uint256) public userLastTransactionTime;
    mapping(address => uint256) public userTransactionCount;

    // Auditoría de transacciones
    mapping(address => uint256) public transactionAudit;

    // Gobernanza para cambiar parámetros
    address[] public governors;
    mapping(address => bool) public isGovernor;

    // Funcionalidades de delegación
    mapping(address => address) public delegation;

    // Eventos
    event TransferExecuted(address indexed user, uint256 amount, uint256 targetChain);
    event FeePaid(address indexed user, uint256 feeAmount);
    event RateLimitUpdated(uint256 newTimeLimit, uint256 newMaxTransactions);
    event FeeUpdated(uint256 newFee);
    event EmergencyStop(address indexed owner);
    event DelegateAssigned(address indexed delegator, address indexed delegatee);
    event NotificationSent(address indexed user, string message);
    event PenaltyApplied(address indexed user, uint256 penaltyAmount);
    event RewardIssued(address indexed user, uint256 rewardAmount);

    modifier rateLimit() {
        uint256 currentTime = block.timestamp;
        if (userLastTransactionTime[msg.sender] + timeLimit < currentTime) {
            // Resetear el contador de transacciones después del período de tiempo
            userTransactionCount[msg.sender] = 0;
        }
        require(userTransactionCount[msg.sender] < maxTransactionsPerPeriod, "Transaction limit exceeded");
        _;
    }

    modifier onlyGovernors() {
        require(isGovernor[msg.sender], "Not a governor");
        _;
    }

    constructor(address _ethBridge, address _polygonBridge, address _bscBridge) {
        ethBridge = _ethBridge;
        polygonBridge = _polygonBridge;
        bscBridge = _bscBridge;
        
        // Asignar el creador del contrato como gobernador por defecto
        isGovernor[msg.sender] = true;
        governors.push(msg.sender);
    }

    // Función para pagar la tarifa y realizar la transferencia
    function transferToChain(address token, uint256 amount, uint256 targetChain) external payable rateLimit {
        require(msg.value == fee, "Incorrect fee amount");

        // Pagar la tarifa de uso
        emit FeePaid(msg.sender, msg.value);

        // Actualizar las transacciones del usuario
        userLastTransactionTime[msg.sender] = block.timestamp;
        userTransactionCount[msg.sender] = userTransactionCount[msg.sender].add(1);

        uint256 feeAmount = amount.mul(380).div(10000);
        uint256 amountAfterFee = amount.sub(feeAmount);

        // Auditoría de transacción
        transactionAudit[msg.sender] = transactionAudit[msg.sender].add(amountAfterFee);

        // Ejecutar la transferencia según la cadena de destino
        if (targetChain == 1) {
            // Ethereum
            IERC20(token).transferFrom(msg.sender, ethBridge, amountAfterFee);
        } else if (targetChain == 2) {
            // Polygon
            IERC20(token).transferFrom(msg.sender, polygonBridge, amountAfterFee);
        } else if (targetChain == 3) {
            // BSC
            IERC20(token).transferFrom(msg.sender, bscBridge, amountAfterFee);
        } else {
            revert("Unsupported target chain");
        }

        emit TransferExecuted(msg.sender, amountAfterFee, targetChain);
    }

    // Función para modificar los parámetros del rate limiter (solo gobernadores)
    function updateRateLimit(uint256 newTimeLimit, uint256 newMaxTransactions) external onlyGovernors {
        timeLimit = newTimeLimit;
        maxTransactionsPerPeriod = newMaxTransactions;

        emit RateLimitUpdated(newTimeLimit, newMaxTransactions);
    }

    // Función para modificar la tarifa de transacción (solo gobernadores)
    function updateFee(uint256 newFee) external onlyGovernors {
        fee = newFee;

        emit FeeUpdated(newFee);
    }

    // Función de emergencia para detener el contrato
    function emergencyStop() external onlyOwner {
        emit EmergencyStop(msg.sender);
        selfdestruct(payable(owner()));
    }

    // Función para agregar nuevos gobernadores
    function addGovernor(address newGovernor) external onlyOwner {
        isGovernor[newGovernor] = true;
        governors.push(newGovernor);
    }

    // Función para eliminar gobernadores
    function removeGovernor(address governor) external onlyOwner {
        isGovernor[governor] = false;
    }

    // Función para permitir el reembolso en caso de falla de transacción
    function refund(address user, uint256 amount) external onlyOwner {
        require(address(this).balance >= amount, "Insufficient contract balance");
        payable(user).transfer(amount);
    }

    // Función para permitir la delegación de transacciones
    function delegateTransaction(address delegatee) external {
        require(delegatee != address(0), "Invalid delegatee address");
        delegation[msg.sender] = delegatee;

        emit DelegateAssigned(msg.sender, delegatee);
    }

    // Función para realizar una transacción delegada
    function transferByDelegation(address token, uint256 amount, uint256 targetChain) external payable rateLimit {
        address actualSender = delegation[msg.sender] != address(0) ? delegation[msg.sender] : msg.sender;
        require(msg.value == fee, "Incorrect fee amount");

        // Pagar la tarifa de uso
        emit FeePaid(actualSender, msg.value);

        // Actualizar las transacciones del usuario
        userLastTransactionTime[actualSender] = block.timestamp;
        userTransactionCount[actualSender] = userTransactionCount[actualSender].add(1);

        uint256 feeAmount = amount.mul(380).div(10000);
        uint256 amountAfterFee = amount.sub(feeAmount);

        // Auditoría de transacción
        transactionAudit[actualSender] = transactionAudit[actualSender].add(amountAfterFee);

        // Ejecutar la transferencia según la cadena de destino
        if (targetChain == 1) {
            IERC20(token).transferFrom(actualSender, ethBridge, amountAfterFee);
        } else if (targetChain == 2) {
            IERC20(token).transferFrom(actualSender, polygonBridge, amountAfterFee);
        } else if (targetChain == 3) {
            IERC20(token).transferFrom(actualSender, bscBridge, amountAfterFee);
        } else {
            revert("Unsupported target chain");
        }

        emit TransferExecuted(actualSender, amountAfterFee, targetChain);
    }

    // Función para permitir que los usuarios vean el saldo de sus transacciones
    function getUserTransactionAudit(address user) external view returns (uint256) {
        return transactionAudit[user];
    }

    // Función para enviar notificaciones (puede integrarse con oráculos o sistemas externos)
    function sendNotification(address user, string memory message) external onlyGovernors {
        emit NotificationSent(user, message);
    }

    // Función para aplicar penalización (por ejemplo, si exceden el límite)
    function applyPenalty(address user, uint256 penaltyAmount) external onlyGovernors {
        require(address(this).balance >= penaltyAmount, "Insufficient contract balance for penalty");
        payable(user).transfer(penaltyAmount);

        emit PenaltyApplied(user, penaltyAmount);
    }

    // Función para emitir recompensas (por ejemplo, bonificación por cumplimiento)
    function issueReward(address user, uint256 rewardAmount) external onlyGovernors {
        require(address(this).balance >= rewardAmount, "Insufficient contract balance for reward");
        payable(user).transfer(rewardAmount);

        emit RewardIssued(user, rewardAmount);
    }

    // Soporte para tokens no fungibles (NFTs)
    function transferNFT(address nftContract, uint256 tokenId, uint256 targetChain) external {
        require(IERC721(nftContract).ownerOf(tokenId) == msg.sender, "Not the NFT owner");

        // Ejecutar la transferencia según la cadena de destino
        if (targetChain == 1) {
            // Ethereum
            IERC721(nftContract).safeTransferFrom(msg.sender, ethBridge, tokenId);
        } else if (targetChain == 2) {
            // Polygon
            IERC721(nftContract).safeTransferFrom(msg.sender, polygonBridge, tokenId);
        } else if (targetChain == 3) {
            // BSC
            IERC721(nftContract).safeTransferFrom(msg.sender, bscBridge, tokenId);
        } else {
            revert("Unsupported target chain");
        }

        emit TransferExecuted(msg.sender, tokenId, targetChain);
    }
}
