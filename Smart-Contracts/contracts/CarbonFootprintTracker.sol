// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";
import "@openzeppelin/contracts/utils/Counters.sol";
import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "./ClimateImpactNFT.sol";

/**
 * @title CarbonFootprintTracker
 * @dev Core contract for tracking and verifying carbon footprint actions
 * @author Climate Impact Tracker Team
 */
contract CarbonFootprintTracker is Ownable, ReentrancyGuard {
    using Counters for Counters.Counter;

    // Events
    event ActionSubmitted(
        uint256 indexed actionId,
        address indexed submitter,
        string actionType,
        uint256 carbonSaved,
        string description,
        uint256 timestamp
    );
    
    event ActionVerified(
        uint256 indexed actionId,
        address indexed verifier,
        bool approved,
        string reason,
        uint256 timestamp
    );
    
    event RewardClaimed(
        uint256 indexed actionId,
        address indexed user,
        uint256 rewardAmount,
        uint256 nftTokenId,
        uint256 timestamp
    );

    // Structs
    struct CarbonAction {
        uint256 id;
        address submitter;
        string actionType;
        uint256 carbonSaved; // in grams
        string description;
        string evidence; // IPFS hash or URL
        uint256 timestamp;
        bool verified;
        bool approved;
        address verifier;
        string verificationReason;
        uint256 rewardAmount;
        bool rewardClaimed;
    }

    struct Verifier {
        address verifierAddress;
        string name;
        bool isActive;
        uint256 verificationCount;
        uint256 successfulVerifications;
    }

    // State variables
    Counters.Counter private _actionCounter;
    Counters.Counter private _verifierCounter;
    
    mapping(uint256 => CarbonAction) public actions;
    mapping(address => Verifier) public verifiers;
    mapping(address => uint256[]) public userActions;
    mapping(string => uint256) public actionTypeRewards; // reward per gram of CO2 saved
    
    ClimateImpactNFT public nftContract;
    IERC20 public paypalUSD;
    
    uint256 public constant MIN_CARBON_SAVED = 100; // 100 grams minimum
    uint256 public constant MAX_CARBON_SAVED = 1000000; // 1 ton maximum per action
    uint256 public constant VERIFICATION_DEADLINE = 7 days;
    
    // Modifiers
    modifier onlyVerifier() {
        require(verifiers[msg.sender].isActive, "Not an active verifier");
        _;
    }
    
    modifier actionExists(uint256 actionId) {
        require(actionId > 0 && actionId <= _actionCounter.current(), "Action does not exist");
        _;
    }

    constructor(
        address _nftContract,
        address _paypalUSD
    ) {
        nftContract = ClimateImpactNFT(_nftContract);
        paypalUSD = IERC20(_paypalUSD);
        
        // Initialize default action type rewards (in wei per gram of CO2)
        actionTypeRewards["transportation"] = 0.01 ether; // 0.01 USD per gram
        actionTypeRewards["energy"] = 0.015 ether;
        actionTypeRewards["waste"] = 0.02 ether;
        actionTypeRewards["food"] = 0.012 ether;
        actionTypeRewards["other"] = 0.01 ether;
    }

    /**
     * @dev Submit a new carbon footprint action
     * @param actionType Type of action (transportation, energy, waste, food, other)
     * @param carbonSaved Amount of carbon saved in grams
     * @param description Description of the action
     * @param evidence IPFS hash or URL to evidence
     */
    function submitAction(
        string memory actionType,
        uint256 carbonSaved,
        string memory description,
        string memory evidence
    ) external {
        require(carbonSaved >= MIN_CARBON_SAVED, "Carbon saved too low");
        require(carbonSaved <= MAX_CARBON_SAVED, "Carbon saved too high");
        require(bytes(actionType).length > 0, "Action type required");
        require(bytes(description).length > 0, "Description required");
        require(bytes(evidence).length > 0, "Evidence required");
        
        _actionCounter.increment();
        uint256 actionId = _actionCounter.current();
        
        actions[actionId] = CarbonAction({
            id: actionId,
            submitter: msg.sender,
            actionType: actionType,
            carbonSaved: carbonSaved,
            description: description,
            evidence: evidence,
            timestamp: block.timestamp,
            verified: false,
            approved: false,
            verifier: address(0),
            verificationReason: "",
            rewardAmount: 0,
            rewardClaimed: false
        });
        
        userActions[msg.sender].push(actionId);
        
        emit ActionSubmitted(
            actionId,
            msg.sender,
            actionType,
            carbonSaved,
            description,
            block.timestamp
        );
    }

    /**
     * @dev Verify a carbon action
     * @param actionId ID of the action to verify
     * @param approved Whether the action is approved
     * @param reason Reason for approval/rejection
     */
    function verifyAction(
        uint256 actionId,
        bool approved,
        string memory reason
    ) external onlyVerifier actionExists(actionId) {
        CarbonAction storage action = actions[actionId];
        require(!action.verified, "Action already verified");
        require(block.timestamp <= action.timestamp + VERIFICATION_DEADLINE, "Verification deadline passed");
        
        action.verified = true;
        action.approved = approved;
        action.verifier = msg.sender;
        action.verificationReason = reason;
        
        if (approved) {
            // Calculate reward based on carbon saved and action type
            uint256 rewardPerGram = actionTypeRewards[action.actionType];
            action.rewardAmount = action.carbonSaved * rewardPerGram;
            
            verifiers[msg.sender].verificationCount++;
            verifiers[msg.sender].successfulVerifications++;
        } else {
            verifiers[msg.sender].verificationCount++;
        }
        
        emit ActionVerified(actionId, msg.sender, approved, reason, block.timestamp);
    }

    /**
     * @dev Claim reward for a verified action
     * @param actionId ID of the action to claim reward for
     */
    function claimReward(uint256 actionId) external nonReentrant actionExists(actionId) {
        CarbonAction storage action = actions[actionId];
        require(action.submitter == msg.sender, "Not the action submitter");
        require(action.verified, "Action not verified");
        require(action.approved, "Action not approved");
        require(!action.rewardClaimed, "Reward already claimed");
        require(action.rewardAmount > 0, "No reward available");
        
        // Check if contract has enough tokens
        require(
            paypalUSD.balanceOf(address(this)) >= action.rewardAmount,
            "Insufficient contract balance"
        );
        
        action.rewardClaimed = true;
        
        // Transfer reward tokens
        require(
            paypalUSD.transfer(msg.sender, action.rewardAmount),
            "Token transfer failed"
        );
        
        // Mint NFT for milestone achievement
        uint256 nftTokenId = nftContract.mintMilestoneNFT(
            msg.sender,
            action.actionType,
            action.carbonSaved,
            action.description
        );
        
        emit RewardClaimed(actionId, msg.sender, action.rewardAmount, nftTokenId, block.timestamp);
    }

    /**
     * @dev Add a new verifier
     * @param verifierAddress Address of the verifier
     * @param name Name of the verifier
     */
    function addVerifier(address verifierAddress, string memory name) external onlyOwner {
        require(verifierAddress != address(0), "Invalid verifier address");
        require(!verifiers[verifierAddress].isActive, "Verifier already exists");
        
        verifiers[verifierAddress] = Verifier({
            verifierAddress: verifierAddress,
            name: name,
            isActive: true,
            verificationCount: 0,
            successfulVerifications: 0
        });
    }

    /**
     * @dev Remove a verifier
     * @param verifierAddress Address of the verifier to remove
     */
    function removeVerifier(address verifierAddress) external onlyOwner {
        require(verifiers[verifierAddress].isActive, "Verifier not found");
        verifiers[verifierAddress].isActive = false;
    }

    /**
     * @dev Update reward rate for an action type
     * @param actionType Type of action
     * @param rewardPerGram New reward per gram of CO2 saved
     */
    function updateActionTypeReward(string memory actionType, uint256 rewardPerGram) external onlyOwner {
        require(rewardPerGram > 0, "Reward must be positive");
        actionTypeRewards[actionType] = rewardPerGram;
    }

    /**
     * @dev Fund the contract with PayPal USD tokens
     * @param amount Amount of tokens to fund
     */
    function fundContract(uint256 amount) external onlyOwner {
        require(amount > 0, "Amount must be positive");
        require(
            paypalUSD.transferFrom(msg.sender, address(this), amount),
            "Token transfer failed"
        );
    }

    /**
     * @dev Get user's actions
     * @param user Address of the user
     * @return Array of action IDs
     */
    function getUserActions(address user) external view returns (uint256[] memory) {
        return userActions[user];
    }

    /**
     * @dev Get action details
     * @param actionId ID of the action
     * @return Action details
     */
    function getAction(uint256 actionId) external view actionExists(actionId) returns (CarbonAction memory) {
        return actions[actionId];
    }

    /**
     * @dev Get total actions count
     * @return Total number of actions submitted
     */
    function getTotalActions() external view returns (uint256) {
        return _actionCounter.current();
    }

    /**
     * @dev Get verifier statistics
     * @param verifierAddress Address of the verifier
     * @return Verifier statistics
     */
    function getVerifierStats(address verifierAddress) external view returns (Verifier memory) {
        return verifiers[verifierAddress];
    }

    /**
     * @dev Get contract balance
     * @return Contract's PayPal USD balance
     */
    function getContractBalance() external view returns (uint256) {
        return paypalUSD.balanceOf(address(this));
    }
}
