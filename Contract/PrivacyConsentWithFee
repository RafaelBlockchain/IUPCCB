// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

contract PrivacyConsentWithFee {
    address public creator = 0x37ecD018805ac8b0D34a535EC5C62A5C136F2265;  // Dirección del creador
    uint256 public feeAmount = 0.1 * 10**18; // 0.1 BNB

    modifier onlyAdmin() {
        require(msg.sender == creator, "Not authorized");
        _;
    }

    constructor() {}

    // Función para establecer el consentimiento del usuario con el pago de fee
    function setConsent(address user) external payable {
        require(msg.value == feeAmount, "Incorrect fee");

        // Lógica para gestionar el consentimiento de usuario
        // ...

        payable(creator).transfer(msg.value);  // El fee se transfiere al creador
    }

    // Función para establecer el fee
    function setFee(uint256 newFee) external onlyAdmin {
        feeAmount = newFee;
    }
}
