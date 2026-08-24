// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

import "@layerzerolabs/lz-evm-oapp-v2/contracts/oapp/OApp.sol";
import "@layerzerolabs/lz-evm-oapp-v2/contracts/oapp/OAppOptionsType3.sol";
import "./ICrossChainExecutor.sol";

contract CrossChainExecutor is OApp, OAppOptionsType3, ICrossChainExecutor {
    address public governance;
    mapping(uint256 => bool) public executedProposals;

    constructor(address _endpoint, address _delegate) OApp(_endpoint, _delegate) {}

    modifier onlyGovernance() {
        require(msg.sender == governance, "Not governance");
        _;
    }

    function setGovernance(address _governance) external onlyGovernance {
        governance = _governance;
    }

    function _lzReceive(
        Origin calldata _origin,
        bytes32 _guid,
        bytes calldata _message,
        address _executor,
        bytes calldata _extraData
    ) internal override {
        (uint256 proposalId, bytes memory payload) = abi.decode(_message, (uint256, bytes));
        
        require(!executedProposals[proposalId], "Already executed");
        executedProposals[proposalId] = true;
        
        (bool success, bytes memory returnData) = address(this).delegatecall(payload);
        if (success) {
            emit ProposalExecuted(proposalId, payload);
        } else {
            emit ProposalFailed(proposalId, returnData);
        }
    }

    function executeProposal(uint256 proposalId, bytes calldata payload) external override onlyGovernance {
        require(!executedProposals[proposalId], "Already executed");
        executedProposals[proposalId] = true;
        
        (bool success, bytes memory returnData) = address(this).delegatecall(payload);
        require(success, string(returnData));
        emit ProposalExecuted(proposalId, payload);
    }
}