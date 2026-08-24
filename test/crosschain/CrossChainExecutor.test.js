const { expect } = require("chai");
const { ethers } = require("hardhat");

describe("CrossChainExecutor", function () {
    let executor, owner, governance;

    beforeEach(async function () {
        [owner, governance] = await ethers.getSigners();
        const CrossChainExecutor = await ethers.getContractFactory("CrossChainExecutor");
        executor = await CrossChainExecutor.deploy(ethers.ZeroAddress, owner.address);
        await executor.setGovernance(governance.address);
    });

    it("Should allow governance to execute proposals", async function () {
        const proposalId = 1;
        const payload = "0x";
        
        await expect(executor.connect(governance).executeProposal(proposalId, payload))
            .to.emit(executor, "ProposalExecuted");
    });

    it("Should revert if non-governance tries to execute", async function () {
        const proposalId = 1;
        const payload = "0x";
        
        await expect(executor.connect(owner).executeProposal(proposalId, payload))
            .to.be.revertedWith("Not governance");
    });
});