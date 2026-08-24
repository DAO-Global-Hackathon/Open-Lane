// SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;

interface ICrossChainExecutor {
    event ProposalExecuted(uint256 proposalId, bytes payload);
    event ProposalFailed(uint256 proposalId, bytes reason);

    function executeProposal(uint256 proposalId, bytes calldata payload) external;
}