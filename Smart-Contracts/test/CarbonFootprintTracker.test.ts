import { expect } from "chai";
import { ethers } from "hardhat";
import { CarbonFootprintTracker, ClimateImpactNFT, PayPalUSDIntegration } from "../typechain-types";

describe("CarbonFootprintTracker", function () {
  let carbonTracker: CarbonFootprintTracker;
  let nftContract: ClimateImpactNFT;
  let paypalIntegration: PayPalUSDIntegration;
  let mockPayPalUSD: any;
  let owner: any;
  let verifier: any;
  let user: any;

  beforeEach(async function () {
    [owner, verifier, user] = await ethers.getSigners();

    // Deploy mock PayPal USD token
    const MockERC20 = await ethers.getContractFactory("MockERC20");
    mockPayPalUSD = await MockERC20.deploy("PayPal USD", "PYUSD", 18);
    await mockPayPalUSD.waitForDeployment();

    // Deploy NFT contract
    const ClimateImpactNFT = await ethers.getContractFactory("ClimateImpactNFT");
    nftContract = await ClimateImpactNFT.deploy();
    await nftContract.waitForDeployment();

    // Deploy PayPal integration
    const PayPalUSDIntegration = await ethers.getContractFactory("PayPalUSDIntegration");
    paypalIntegration = await PayPalUSDIntegration.deploy(
      await mockPayPalUSD.getAddress(),
      owner.address,
      owner.address
    );
    await paypalIntegration.waitForDeployment();

    // Deploy Carbon Tracker
    const CarbonFootprintTracker = await ethers.getContractFactory("CarbonFootprintTracker");
    carbonTracker = await CarbonFootprintTracker.deploy(
      await nftContract.getAddress(),
      await mockPayPalUSD.getAddress()
    );
    await carbonTracker.waitForDeployment();

    // Set Carbon Tracker in NFT contract
    await nftContract.setCarbonTracker(await carbonTracker.getAddress());

    // Add verifier
    await carbonTracker.addVerifier(verifier.address, "Test Verifier");

    // Fund the contract with mock tokens
    await mockPayPalUSD.mint(await carbonTracker.getAddress(), ethers.parseEther("1000"));
  });

  describe("Action Submission", function () {
    it("Should allow users to submit carbon actions", async function () {
      const tx = await carbonTracker.connect(user).submitAction(
        "transportation",
        ethers.parseUnits("1000", 0), // 1000 grams
        "Used bicycle instead of car",
        "QmEvidenceHash"
      );

      await expect(tx)
        .to.emit(carbonTracker, "ActionSubmitted")
        .withArgs(1, user.address, "transportation", ethers.parseUnits("1000", 0), "Used bicycle instead of car", await tx.getBlock().then(b => b!.timestamp));

      const action = await carbonTracker.getAction(1);
      expect(action.submitter).to.equal(user.address);
      expect(action.actionType).to.equal("transportation");
      expect(action.carbonSaved).to.equal(ethers.parseUnits("1000", 0));
    });

    it("Should reject actions with insufficient carbon saved", async function () {
      await expect(
        carbonTracker.connect(user).submitAction(
          "transportation",
          50, // Below minimum
          "Test action",
          "QmEvidenceHash"
        )
      ).to.be.revertedWith("Carbon saved too low");
    });

    it("Should reject actions with excessive carbon saved", async function () {
      await expect(
        carbonTracker.connect(user).submitAction(
          "transportation",
          ethers.parseUnits("2000000", 0), // Above maximum
          "Test action",
          "QmEvidenceHash"
        )
      ).to.be.revertedWith("Carbon saved too high");
    });
  });

  describe("Action Verification", function () {
    beforeEach(async function () {
      // Submit an action first
      await carbonTracker.connect(user).submitAction(
        "transportation",
        ethers.parseUnits("1000", 0),
        "Used bicycle instead of car",
        "QmEvidenceHash"
      );
    });

    it("Should allow verifiers to verify actions", async function () {
      const tx = await carbonTracker.connect(verifier).verifyAction(
        1,
        true,
        "Valid evidence provided"
      );

      await expect(tx)
        .to.emit(carbonTracker, "ActionVerified")
        .withArgs(1, verifier.address, true, "Valid evidence provided", await tx.getBlock().then(b => b!.timestamp));

      const action = await carbonTracker.getAction(1);
      expect(action.verified).to.be.true;
      expect(action.approved).to.be.true;
      expect(action.verifier).to.equal(verifier.address);
    });

    it("Should reject verification from non-verifiers", async function () {
      await expect(
        carbonTracker.connect(user).verifyAction(1, true, "Test")
      ).to.be.revertedWith("Not an active verifier");
    });

    it("Should prevent double verification", async function () {
      await carbonTracker.connect(verifier).verifyAction(1, true, "Valid");
      
      await expect(
        carbonTracker.connect(verifier).verifyAction(1, false, "Double verify")
      ).to.be.revertedWith("Action already verified");
    });
  });

  describe("Reward System", function () {
    beforeEach(async function () {
      // Submit and verify an action
      await carbonTracker.connect(user).submitAction(
        "transportation",
        ethers.parseUnits("1000", 0),
        "Used bicycle instead of car",
        "QmEvidenceHash"
      );
      
      await carbonTracker.connect(verifier).verifyAction(
        1,
        true,
        "Valid evidence"
      );
    });

    it("Should allow users to claim rewards", async function () {
      const initialBalance = await mockPayPalUSD.balanceOf(user.address);
      
      const tx = await carbonTracker.connect(user).claimReward(1);
      
      await expect(tx)
        .to.emit(carbonTracker, "RewardClaimed")
        .withArgs(1, user.address, await carbonTracker.getAction(1).then(a => a.rewardAmount), 1, await tx.getBlock().then(b => b!.timestamp));

      const finalBalance = await mockPayPalUSD.balanceOf(user.address);
      const action = await carbonTracker.getAction(1);
      
      expect(finalBalance).to.be.gt(initialBalance);
      expect(action.rewardClaimed).to.be.true;
    });

    it("Should prevent double reward claims", async function () {
      await carbonTracker.connect(user).claimReward(1);
      
      await expect(
        carbonTracker.connect(user).claimReward(1)
      ).to.be.revertedWith("Reward already claimed");
    });

    it("Should only allow action submitter to claim reward", async function () {
      await expect(
        carbonTracker.connect(verifier).claimReward(1)
      ).to.be.revertedWith("Not the action submitter");
    });
  });

  describe("Access Control", function () {
    it("Should only allow owner to add verifiers", async function () {
      await expect(
        carbonTracker.connect(user).addVerifier(verifier.address, "Test")
      ).to.be.revertedWith("Ownable: caller is not the owner");
    });

    it("Should only allow owner to remove verifiers", async function () {
      await expect(
        carbonTracker.connect(user).removeVerifier(verifier.address)
      ).to.be.revertedWith("Ownable: caller is not the owner");
    });

    it("Should only allow owner to update action type rewards", async function () {
      await expect(
        carbonTracker.connect(user).updateActionTypeReward("transportation", ethers.parseEther("0.02"))
      ).to.be.revertedWith("Ownable: caller is not the owner");
    });
  });

  describe("Data Retrieval", function () {
    beforeEach(async function () {
      // Submit multiple actions
      await carbonTracker.connect(user).submitAction(
        "transportation",
        ethers.parseUnits("1000", 0),
        "Action 1",
        "QmHash1"
      );
      
      await carbonTracker.connect(user).submitAction(
        "energy",
        ethers.parseUnits("2000", 0),
        "Action 2",
        "QmHash2"
      );
    });

    it("Should return user actions", async function () {
      const userActions = await carbonTracker.getUserActions(user.address);
      expect(userActions.length).to.equal(2);
      expect(userActions[0]).to.equal(1);
      expect(userActions[1]).to.equal(2);
    });

    it("Should return total actions count", async function () {
      const totalActions = await carbonTracker.getTotalActions();
      expect(totalActions).to.equal(2);
    });

    it("Should return action details", async function () {
      const action = await carbonTracker.getAction(1);
      expect(action.id).to.equal(1);
      expect(action.submitter).to.equal(user.address);
      expect(action.actionType).to.equal("transportation");
    });
  });
});
