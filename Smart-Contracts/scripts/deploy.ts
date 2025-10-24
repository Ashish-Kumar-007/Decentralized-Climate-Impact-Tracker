import { ethers } from "hardhat";
import { Contract } from "ethers";

async function main() {
  console.log("🚀 Starting deployment of Decentralized Climate Impact Tracker...\n");

  // Get the deployer account
  const [deployer] = await ethers.getSigners();
  console.log("Deploying contracts with account:", deployer.address);
  console.log("Account balance:", (await deployer.provider.getBalance(deployer.address)).toString());

  // PayPal USD token address (this would be the actual PayPal USD token address on the network)
  const PAYPAL_USD_ADDRESS = process.env.PAYPAL_USD_ADDRESS || "0x0000000000000000000000000000000000000000";
  
  if (PAYPAL_USD_ADDRESS === "0x0000000000000000000000000000000000000000") {
    console.log("⚠️  Warning: PayPal USD address not set. Using zero address for testing.");
  }

  try {
    // Deploy ClimateImpactNFT
    console.log("\n📦 Deploying ClimateImpactNFT...");
    const ClimateImpactNFT = await ethers.getContractFactory("ClimateImpactNFT");
    const nftContract = await ClimateImpactNFT.deploy();
    await nftContract.waitForDeployment();
    const nftAddress = await nftContract.getAddress();
    console.log("✅ ClimateImpactNFT deployed to:", nftAddress);

    // Deploy PayPalUSDIntegration
    console.log("\n💰 Deploying PayPalUSDIntegration...");
    const PayPalUSDIntegration = await ethers.getContractFactory("PayPalUSDIntegration");
    const paypalIntegration = await PayPalUSDIntegration.deploy(
      PAYPAL_USD_ADDRESS,
      deployer.address, // Treasury address (using deployer for now)
      deployer.address  // Fiat processor address (using deployer for now)
    );
    await paypalIntegration.waitForDeployment();
    const paypalAddress = await paypalIntegration.getAddress();
    console.log("✅ PayPalUSDIntegration deployed to:", paypalAddress);

    // Deploy CarbonFootprintTracker
    console.log("\n🌱 Deploying CarbonFootprintTracker...");
    const CarbonFootprintTracker = await ethers.getContractFactory("CarbonFootprintTracker");
    const carbonTracker = await CarbonFootprintTracker.deploy(
      nftAddress,
      PAYPAL_USD_ADDRESS
    );
    await carbonTracker.waitForDeployment();
    const trackerAddress = await carbonTracker.getAddress();
    console.log("✅ CarbonFootprintTracker deployed to:", trackerAddress);

    // Set the Carbon Tracker address in the NFT contract
    console.log("\n🔗 Setting Carbon Tracker address in NFT contract...");
    const setTrackerTx = await nftContract.setCarbonTracker(trackerAddress);
    await setTrackerTx.wait();
    console.log("✅ Carbon Tracker address set in NFT contract");

    // Add some initial verifiers
    console.log("\n👥 Adding initial verifiers...");
    const addVerifierTx1 = await carbonTracker.addVerifier(
      deployer.address,
      "Initial Verifier"
    );
    await addVerifierTx1.wait();
    console.log("✅ Initial verifier added");

    // Update purpose allocations in PayPal integration
    console.log("\n⚙️  Configuring donation allocations...");
    const updateAllocationTx = await paypalIntegration.updatePurposeAllocation(
      "carbon_verification",
      5000 // 50%
    );
    await updateAllocationTx.wait();
    console.log("✅ Donation allocations updated");

    // Display deployment summary
    console.log("\n🎉 Deployment completed successfully!");
    console.log("=" * 50);
    console.log("📋 Contract Addresses:");
    console.log("ClimateImpactNFT:", nftAddress);
    console.log("PayPalUSDIntegration:", paypalAddress);
    console.log("CarbonFootprintTracker:", trackerAddress);
    console.log("=" * 50);

    // Save deployment info to file
    const deploymentInfo = {
      network: await ethers.provider.getNetwork(),
      deployer: deployer.address,
      contracts: {
        ClimateImpactNFT: nftAddress,
        PayPalUSDIntegration: paypalAddress,
        CarbonFootprintTracker: trackerAddress,
        PayPalUSD: PAYPAL_USD_ADDRESS
      },
      timestamp: new Date().toISOString()
    };

    const fs = require('fs');
    fs.writeFileSync(
      'deployments.json',
      JSON.stringify(deploymentInfo, null, 2)
    );
    console.log("📄 Deployment info saved to deployments.json");

    // Verify contracts on Etherscan (if not on local network)
    const network = await ethers.provider.getNetwork();
    if (network.chainId !== 31337n) {
      console.log("\n🔍 Verifying contracts on Etherscan...");
      
      try {
        await new Promise(resolve => setTimeout(resolve, 30000)); // Wait 30 seconds
        
        console.log("Verifying ClimateImpactNFT...");
        await carbonTracker.run("verify:verify", {
          address: nftAddress,
          constructorArguments: []
        });
        console.log("✅ ClimateImpactNFT verified");

        console.log("Verifying PayPalUSDIntegration...");
        await carbonTracker.run("verify:verify", {
          address: paypalAddress,
          constructorArguments: [PAYPAL_USD_ADDRESS, deployer.address, deployer.address]
        });
        console.log("✅ PayPalUSDIntegration verified");

        console.log("Verifying CarbonFootprintTracker...");
        await carbonTracker.run("verify:verify", {
          address: trackerAddress,
          constructorArguments: [nftAddress, PAYPAL_USD_ADDRESS]
        });
        console.log("✅ CarbonFootprintTracker verified");
      } catch (error) {
        console.log("⚠️  Contract verification failed:", error);
      }
    }

  } catch (error) {
    console.error("❌ Deployment failed:", error);
    process.exit(1);
  }
}

// We recommend this pattern to be able to use async/await everywhere
// and properly handle errors.
main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
