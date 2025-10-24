// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";
import "@openzeppelin/contracts/utils/Counters.sol";

/**
 * @title PayPalUSDIntegration
 * @dev Contract for handling PayPal USD stablecoin transactions and donations
 * @author Climate Impact Tracker Team
 */
contract PayPalUSDIntegration is Ownable, ReentrancyGuard {
    using SafeERC20 for IERC20;
    using Counters for Counters.Counter;

    // Events
    event DonationReceived(
        address indexed donor,
        uint256 amount,
        string purpose,
        uint256 timestamp
    );
    
    event DonationDistributed(
        address indexed recipient,
        uint256 amount,
        string purpose,
        uint256 timestamp
    );
    
    event FiatDonationProcessed(
        address indexed donor,
        uint256 usdAmount,
        uint256 tokenAmount,
        string transactionId,
        uint256 timestamp
    );
    
    event TreasuryUpdated(
        address indexed oldTreasury,
        address indexed newTreasury
    );

    // State variables
    IERC20 public paypalUSD;
    address public treasury;
    address public fiatProcessor; // Address authorized to process fiat donations
    
    Counters.Counter private _donationCounter;
    
    struct Donation {
        uint256 id;
        address donor;
        uint256 amount;
        string purpose;
        uint256 timestamp;
        bool distributed;
    }
    
    mapping(uint256 => Donation) public donations;
    mapping(string => uint256) public fiatDonations; // transactionId => amount
    mapping(address => uint256[]) public userDonations;
    
    // Donation purposes and their allocation percentages
    mapping(string => uint256) public purposeAllocations; // purpose => percentage (basis points)
    
    // Modifiers
    modifier onlyFiatProcessor() {
        require(msg.sender == fiatProcessor, "Only fiat processor authorized");
        _;
    }
    
    modifier validDonation(uint256 amount) {
        require(amount > 0, "Donation amount must be positive");
        require(
            paypalUSD.balanceOf(msg.sender) >= amount,
            "Insufficient PayPal USD balance"
        );
        _;
    }

    constructor(
        address _paypalUSD,
        address _treasury,
        address _fiatProcessor
    ) {
        require(_paypalUSD != address(0), "Invalid PayPal USD address");
        require(_treasury != address(0), "Invalid treasury address");
        require(_fiatProcessor != address(0), "Invalid fiat processor address");
        
        paypalUSD = IERC20(_paypalUSD);
        treasury = _treasury;
        fiatProcessor = _fiatProcessor;
        
        // Initialize default purpose allocations (in basis points - 100 = 1%)
        purposeAllocations["carbon_verification"] = 4000; // 40%
        purposeAllocations["rewards"] = 3000; // 30%
        purposeAllocations["platform_development"] = 2000; // 20%
        purposeAllocations["treasury"] = 1000; // 10%
    }

    /**
     * @dev Make a donation in PayPal USD
     * @param amount Amount of PayPal USD to donate
     * @param purpose Purpose of the donation
     */
    function makeDonation(
        uint256 amount,
        string memory purpose
    ) external nonReentrant validDonation(amount) {
        require(bytes(purpose).length > 0, "Purpose required");
        
        // Transfer tokens from donor to contract
        paypalUSD.safeTransferFrom(msg.sender, address(this), amount);
        
        _donationCounter.increment();
        uint256 donationId = _donationCounter.current();
        
        donations[donationId] = Donation({
            id: donationId,
            donor: msg.sender,
            amount: amount,
            purpose: purpose,
            timestamp: block.timestamp,
            distributed: false
        });
        
        userDonations[msg.sender].push(donationId);
        
        emit DonationReceived(msg.sender, amount, purpose, block.timestamp);
    }

    /**
     * @dev Process a fiat donation (converted to PayPal USD)
     * @param donor Address of the donor
     * @param usdAmount USD amount donated
     * @param tokenAmount PayPal USD tokens to mint/allocate
     * @param transactionId External transaction ID
     * @param purpose Purpose of the donation
     */
    function processFiatDonation(
        address donor,
        uint256 usdAmount,
        uint256 tokenAmount,
        string memory transactionId,
        string memory purpose
    ) external onlyFiatProcessor nonReentrant {
        require(donor != address(0), "Invalid donor address");
        require(usdAmount > 0, "USD amount must be positive");
        require(tokenAmount > 0, "Token amount must be positive");
        require(bytes(transactionId).length > 0, "Transaction ID required");
        require(bytes(purpose).length > 0, "Purpose required");
        require(fiatDonations[transactionId] == 0, "Transaction already processed");
        
        // Record the fiat donation
        fiatDonations[transactionId] = tokenAmount;
        
        // Create donation record
        _donationCounter.increment();
        uint256 donationId = _donationCounter.current();
        
        donations[donationId] = Donation({
            id: donationId,
            donor: donor,
            amount: tokenAmount,
            purpose: purpose,
            timestamp: block.timestamp,
            distributed: false
        });
        
        userDonations[donor].push(donationId);
        
        emit FiatDonationProcessed(donor, usdAmount, tokenAmount, transactionId, block.timestamp);
        emit DonationReceived(donor, tokenAmount, purpose, block.timestamp);
    }

    /**
     * @dev Distribute donations based on purpose allocations
     * @param donationId ID of the donation to distribute
     * @param recipient Address to receive the distribution
     */
    function distributeDonation(
        uint256 donationId,
        address recipient
    ) external onlyOwner nonReentrant {
        require(donationId > 0 && donationId <= _donationCounter.current(), "Invalid donation ID");
        require(recipient != address(0), "Invalid recipient address");
        
        Donation storage donation = donations[donationId];
        require(!donation.distributed, "Donation already distributed");
        
        // Calculate distribution amount based on purpose
        uint256 allocationPercentage = purposeAllocations[donation.purpose];
        require(allocationPercentage > 0, "No allocation for this purpose");
        
        uint256 distributionAmount = (donation.amount * allocationPercentage) / 10000;
        
        // Ensure contract has enough balance
        require(
            paypalUSD.balanceOf(address(this)) >= distributionAmount,
            "Insufficient contract balance"
        );
        
        donation.distributed = true;
        
        // Transfer tokens to recipient
        paypalUSD.safeTransfer(recipient, distributionAmount);
        
        emit DonationDistributed(recipient, distributionAmount, donation.purpose, block.timestamp);
    }

    /**
     * @dev Distribute multiple donations in batch
     * @param donationIds Array of donation IDs to distribute
     * @param recipients Array of recipient addresses
     */
    function batchDistributeDonations(
        uint256[] memory donationIds,
        address[] memory recipients
    ) external onlyOwner nonReentrant {
        require(donationIds.length == recipients.length, "Arrays length mismatch");
        require(donationIds.length > 0, "Empty arrays");
        
        for (uint256 i = 0; i < donationIds.length; i++) {
            distributeDonation(donationIds[i], recipients[i]);
        }
    }

    /**
     * @dev Update treasury address
     * @param newTreasury New treasury address
     */
    function updateTreasury(address newTreasury) external onlyOwner {
        require(newTreasury != address(0), "Invalid treasury address");
        address oldTreasury = treasury;
        treasury = newTreasury;
        emit TreasuryUpdated(oldTreasury, newTreasury);
    }

    /**
     * @dev Update fiat processor address
     * @param newFiatProcessor New fiat processor address
     */
    function updateFiatProcessor(address newFiatProcessor) external onlyOwner {
        require(newFiatProcessor != address(0), "Invalid fiat processor address");
        fiatProcessor = newFiatProcessor;
    }

    /**
     * @dev Update purpose allocation
     * @param purpose Purpose to update
     * @param percentage New allocation percentage (basis points)
     */
    function updatePurposeAllocation(string memory purpose, uint256 percentage) external onlyOwner {
        require(percentage <= 10000, "Percentage cannot exceed 100%");
        purposeAllocations[purpose] = percentage;
    }

    /**
     * @dev Emergency withdrawal of tokens
     * @param amount Amount to withdraw
     * @param to Address to send tokens to
     */
    function emergencyWithdraw(uint256 amount, address to) external onlyOwner {
        require(to != address(0), "Invalid recipient address");
        require(amount > 0, "Amount must be positive");
        require(
            paypalUSD.balanceOf(address(this)) >= amount,
            "Insufficient balance"
        );
        
        paypalUSD.safeTransfer(to, amount);
    }

    /**
     * @dev Get user's donations
     * @param user Address of the user
     * @return Array of donation IDs
     */
    function getUserDonations(address user) external view returns (uint256[] memory) {
        return userDonations[user];
    }

    /**
     * @dev Get donation details
     * @param donationId ID of the donation
     * @return Donation details
     */
    function getDonation(uint256 donationId) external view returns (Donation memory) {
        require(donationId > 0 && donationId <= _donationCounter.current(), "Invalid donation ID");
        return donations[donationId];
    }

    /**
     * @dev Get total donations count
     * @return Total number of donations
     */
    function getTotalDonations() external view returns (uint256) {
        return _donationCounter.current();
    }

    /**
     * @dev Get contract balance
     * @return Contract's PayPal USD balance
     */
    function getContractBalance() external view returns (uint256) {
        return paypalUSD.balanceOf(address(this));
    }

    /**
     * @dev Check if fiat donation was processed
     * @param transactionId External transaction ID
     * @return Whether the transaction was processed
     */
    function isFiatDonationProcessed(string memory transactionId) external view returns (bool) {
        return fiatDonations[transactionId] > 0;
    }

    /**
     * @dev Get fiat donation amount
     * @param transactionId External transaction ID
     * @return Amount of tokens allocated for this fiat donation
     */
    function getFiatDonationAmount(string memory transactionId) external view returns (uint256) {
        return fiatDonations[transactionId];
    }
}
