import { ethers } from "hardhat";

async function main() {
  console.log("🔍 Verifying contracts...");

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

  const { contracts } = deploymentInfo;

  try {
    // Verify ClimateImpactNFT
    console.log("\n📦 Verifying ClimateImpactNFT...");
    await ethers.run("verify:verify", {
      address: contracts.ClimateImpactNFT,
      constructorArguments: []
    });
    console.log("✅ ClimateImpactNFT verified");

    // Verify PayPalUSDIntegration
    console.log("\n💰 Verifying PayPalUSDIntegration...");
    await ethers.run("verify:verify", {
      address: contracts.PayPalUSDIntegration,
      constructorArguments: [
        contracts.PayPalUSD,
        deploymentInfo.deployer,
        deploymentInfo.deployer
      ]
    });
    console.log("✅ PayPalUSDIntegration verified");

    // Verify CarbonFootprintTracker
    console.log("\n🌱 Verifying CarbonFootprintTracker...");
    await ethers.run("verify:verify", {
      address: contracts.CarbonFootprintTracker,
      constructorArguments: [
        contracts.ClimateImpactNFT,
        contracts.PayPalUSD
      ]
    });
    console.log("✅ CarbonFootprintTracker verified");

    console.log("\n🎉 All contracts verified successfully!");

  } catch (error) {
    console.error("❌ Verification failed:", error);
    process.exit(1);
  }
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
