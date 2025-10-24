import { ethers } from "hardhat";

async function main() {
  console.log("🔧 Interacting with deployed contracts...");

  // Read deployment info
  const fs = require('fs');
  let deploymentInfo;
  
  try {
    const data = fs.readFileSync('deployments.json', 'utf8');
    deploymentInfo = JSON.parse(data);
  } catch (error) {
    console.error("❌ Could not read deployments.json. Please run deploy script first.");
    process.exit(1);
  }

  const [deployer] = await ethers.getSigners();
  const { contracts } = deploymentInfo;

  // Get contract instances
  const carbonTracker = await ethers.getContractAt("CarbonFootprintTracker", contracts.CarbonFootprintTracker);
  const nftContract = await ethers.getContractAt("ClimateImpactNFT", contracts.ClimateImpactNFT);
  const paypalIntegration = await ethers.getContractAt("PayPalUSDIntegration", contracts.PayPalUSDIntegration);

  try {
    // Display contract information
    console.log("\n📊 Contract Information:");
    console.log("=" * 40);
    
    // Carbon Tracker info
    const totalActions = await carbonTracker.getTotalActions();
    const contractBalance = await carbonTracker.getContractBalance();
    console.log(`Total Actions: ${totalActions}`);
    console.log(`Contract Balance: ${ethers.formatEther(contractBalance)} tokens`);
    
    // NFT info
    const totalSupply = await nftContract.totalSupply();
    console.log(`Total NFTs Minted: ${totalSupply}`);
    
    // PayPal Integration info
    const totalDonations = await paypalIntegration.getTotalDonations();
    const paypalBalance = await paypalIntegration.getContractBalance();
    console.log(`Total Donations: ${totalDonations}`);
    console.log(`PayPal Integration Balance: ${ethers.formatEther(paypalBalance)} tokens`);

    // Example: Submit a carbon action
    console.log("\n🌱 Submitting example carbon action...");
    const submitTx = await carbonTracker.submitAction(
      "transportation",
      ethers.parseUnits("1000", 0), // 1000 grams
      "Used bicycle instead of car for daily commute",
      "QmExampleEvidenceHash"
    );
    await submitTx.wait();
    console.log("✅ Carbon action submitted");

    // Get the action ID
    const newTotalActions = await carbonTracker.getTotalActions();
    const actionId = newTotalActions;

    // Example: Verify the action
    console.log("\n✅ Verifying carbon action...");
    const verifyTx = await carbonTracker.verifyAction(
      actionId,
      true,
      "Valid evidence provided, action approved"
    );
    await verifyTx.wait();
    console.log("✅ Carbon action verified");

    // Example: Make a donation
    console.log("\n💰 Making example donation...");
    // Note: This would require actual PayPal USD tokens
    console.log("⚠️  Donation requires PayPal USD tokens (skipping for demo)");

    // Display updated information
    console.log("\n📊 Updated Contract Information:");
    console.log("=" * 40);
    
    const updatedTotalActions = await carbonTracker.getTotalActions();
    console.log(`Total Actions: ${updatedTotalActions}`);
    
    const updatedTotalSupply = await nftContract.totalSupply();
    console.log(`Total NFTs Minted: ${updatedTotalSupply}`);

    // Get user actions
    const userActions = await carbonTracker.getUserActions(deployer.address);
    console.log(`User Actions: ${userActions.length}`);

    if (userActions.length > 0) {
      const action = await carbonTracker.getAction(userActions[0]);
      console.log("\n📋 Latest Action Details:");
      console.log(`ID: ${action.id}`);
      console.log(`Type: ${action.actionType}`);
      console.log(`Carbon Saved: ${action.carbonSaved} grams`);
      console.log(`Description: ${action.description}`);
      console.log(`Verified: ${action.verified}`);
      console.log(`Approved: ${action.approved}`);
      console.log(`Reward Amount: ${ethers.formatEther(action.rewardAmount)} tokens`);
    }

    console.log("\n🎉 Interaction completed successfully!");

  } catch (error) {
    console.error("❌ Interaction failed:", error);
    process.exit(1);
  }
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
