// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/token/ERC721/extensions/ERC721URIStorage.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/Counters.sol";
import "@openzeppelin/contracts/utils/Strings.sol";

/**
 * @title ClimateImpactNFT
 * @dev NFT contract for minting climate impact milestone achievements
 * @author Climate Impact Tracker Team
 */
contract ClimateImpactNFT is ERC721, ERC721URIStorage, Ownable {
    using Counters for Counters.Counter;
    using Strings for uint256;

    // Events
    event MilestoneNFTMinted(
        uint256 indexed tokenId,
        address indexed to,
        string actionType,
        uint256 carbonSaved,
        string milestone,
        string ipfsHash,
        uint256 timestamp
    );
    
    event BaseURIUpdated(string newBaseURI);
    event IPFSGatewayUpdated(string newGateway);

    // State variables
    Counters.Counter private _tokenIdCounter;
    
    string private _baseTokenURI;
    string private _ipfsGateway = "https://gateway.lighthouse.storage/ipfs/";
    
    mapping(uint256 => string) private _tokenActionTypes;
    mapping(uint256 => uint256) private _tokenCarbonSaved;
    mapping(uint256 => string) private _tokenMilestones;
    mapping(address => uint256[]) private _userTokens;
    
    // Milestone thresholds (in grams of CO2)
    mapping(string => uint256[]) public milestoneThresholds;
    
    // Modifiers
    modifier onlyCarbonTracker() {
        require(msg.sender == carbonTracker, "Only Carbon Tracker can mint");
        _;
    }

    address public carbonTracker;

    constructor() ERC721("Climate Impact Milestones", "CLIMATE") {
        _baseTokenURI = "https://gateway.lighthouse.storage/ipfs/";
        
        // Initialize milestone thresholds for different action types
        milestoneThresholds["transportation"] = [1000, 5000, 10000, 25000, 50000, 100000]; // 1kg, 5kg, 10kg, 25kg, 50kg, 100kg
        milestoneThresholds["energy"] = [2000, 10000, 20000, 50000, 100000, 200000];
        milestoneThresholds["waste"] = [500, 2500, 5000, 12500, 25000, 50000];
        milestoneThresholds["food"] = [1500, 7500, 15000, 37500, 75000, 150000];
        milestoneThresholds["other"] = [1000, 5000, 10000, 25000, 50000, 100000];
    }

    /**
     * @dev Set the Carbon Tracker contract address
     * @param _carbonTracker Address of the Carbon Tracker contract
     */
    function setCarbonTracker(address _carbonTracker) external onlyOwner {
        require(_carbonTracker != address(0), "Invalid address");
        carbonTracker = _carbonTracker;
    }

    /**
     * @dev Mint a milestone NFT for a climate action
     * @param to Address to mint the NFT to
     * @param actionType Type of climate action
     * @param carbonSaved Amount of carbon saved in grams
     * @param description Description of the action
     * @return tokenId The minted token ID
     */
    function mintMilestoneNFT(
        address to,
        string memory actionType,
        uint256 carbonSaved,
        string memory description
    ) external onlyCarbonTracker returns (uint256) {
        require(to != address(0), "Invalid recipient");
        require(bytes(actionType).length > 0, "Action type required");
        require(carbonSaved > 0, "Carbon saved must be positive");
        
        _tokenIdCounter.increment();
        uint256 tokenId = _tokenIdCounter.current();
        
        // Determine milestone level
        string memory milestone = _determineMilestone(actionType, carbonSaved);
        
        // Generate metadata and IPFS hash
        string memory metadata = _generateMetadata(actionType, carbonSaved, description, milestone);
        string memory ipfsHash = _uploadToIPFS(metadata);
        
        // Store token data
        _tokenActionTypes[tokenId] = actionType;
        _tokenCarbonSaved[tokenId] = carbonSaved;
        _tokenMilestones[tokenId] = milestone;
        _userTokens[to].push(tokenId);
        
        // Mint the NFT
        _safeMint(to, tokenId);
        _setTokenURI(tokenId, ipfsHash);
        
        emit MilestoneNFTMinted(
            tokenId,
            to,
            actionType,
            carbonSaved,
            milestone,
            ipfsHash,
            block.timestamp
        );
        
        return tokenId;
    }

    /**
     * @dev Determine the milestone level based on carbon saved
     * @param actionType Type of action
     * @param carbonSaved Amount of carbon saved
     * @return milestone The milestone level achieved
     */
    function _determineMilestone(string memory actionType, uint256 carbonSaved) internal view returns (string memory) {
        uint256[] memory thresholds = milestoneThresholds[actionType];
        require(thresholds.length > 0, "Invalid action type");
        
        for (uint256 i = thresholds.length; i > 0; i--) {
            if (carbonSaved >= thresholds[i - 1]) {
                return string(abi.encodePacked("Level ", i.toString()));
            }
        }
        
        return "Starter";
    }

    /**
     * @dev Generate metadata JSON for the NFT
     * @param actionType Type of action
     * @param carbonSaved Amount of carbon saved
     * @param description Description of the action
     * @param milestone Milestone achieved
     * @return metadata JSON metadata string
     */
    function _generateMetadata(
        string memory actionType,
        uint256 carbonSaved,
        string memory description,
        string memory milestone
    ) internal pure returns (string memory) {
        return string(abi.encodePacked(
            '{"name": "Climate Impact Milestone - ',
            milestone,
            '", "description": "',
            description,
            '", "image": "https://gateway.lighthouse.storage/ipfs/QmYourDefaultImageHash", ',
            '"attributes": [',
            '{"trait_type": "Action Type", "value": "',
            actionType,
            '"}, ',
            '{"trait_type": "Carbon Saved (grams)", "value": ',
            carbonSaved.toString(),
            '}, ',
            '{"trait_type": "Milestone", "value": "',
            milestone,
            '"}, ',
            '{"trait_type": "Date", "value": "',
            block.timestamp.toString(),
            '"}]}'
        ));
    }

    /**
     * @dev Upload metadata to IPFS using Lighthouse
     * @param metadata JSON metadata string
     * @return ipfsHash The IPFS hash of the uploaded metadata
     */
    function _uploadToIPFS(string memory metadata) internal pure returns (string memory) {
        // In a real implementation, this would interact with Lighthouse API
        // For now, we'll return a placeholder hash
        // The actual implementation would use the Lighthouse SDK
        return "QmPlaceholderHashForMetadata";
    }

    /**
     * @dev Get user's NFT tokens
     * @param user Address of the user
     * @return Array of token IDs owned by the user
     */
    function getUserTokens(address user) external view returns (uint256[] memory) {
        return _userTokens[user];
    }

    /**
     * @dev Get token details
     * @param tokenId ID of the token
     * @return actionType, carbonSaved, milestone
     */
    function getTokenDetails(uint256 tokenId) external view returns (
        string memory actionType,
        uint256 carbonSaved,
        string memory milestone
    ) {
        require(_exists(tokenId), "Token does not exist");
        return (
            _tokenActionTypes[tokenId],
            _tokenCarbonSaved[tokenId],
            _tokenMilestones[tokenId]
        );
    }

    /**
     * @dev Get total supply
     * @return Total number of tokens minted
     */
    function totalSupply() external view returns (uint256) {
        return _tokenIdCounter.current();
    }

    /**
     * @dev Set base URI for token metadata
     * @param baseURI New base URI
     */
    function setBaseURI(string memory baseURI) external onlyOwner {
        _baseTokenURI = baseURI;
        emit BaseURIUpdated(baseURI);
    }

    /**
     * @dev Set IPFS gateway
     * @param gateway New IPFS gateway URL
     */
    function setIPFSGateway(string memory gateway) external onlyOwner {
        _ipfsGateway = gateway;
        emit IPFSGatewayUpdated(gateway);
    }

    /**
     * @dev Get base URI
     * @return Current base URI
     */
    function _baseURI() internal view override returns (string memory) {
        return _baseTokenURI;
    }

    /**
     * @dev Override tokenURI to use IPFS gateway
     * @param tokenId ID of the token
     * @return Full URI for the token
     */
    function tokenURI(uint256 tokenId) public view override(ERC721, ERC721URIStorage) returns (string memory) {
        string memory uri = super.tokenURI(tokenId);
        if (bytes(uri).length > 0) {
            return string(abi.encodePacked(_ipfsGateway, uri));
        }
        return "";
    }

    /**
     * @dev Override supportsInterface
     * @param interfaceId Interface ID to check
     * @return Whether the interface is supported
     */
    function supportsInterface(bytes4 interfaceId) public view override(ERC721, ERC721URIStorage) returns (bool) {
        return super.supportsInterface(interfaceId);
    }

    /**
     * @dev Override _burn
     * @param tokenId ID of the token to burn
     */
    function _burn(uint256 tokenId) internal override(ERC721, ERC721URIStorage) {
        super._burn(tokenId);
    }
}
