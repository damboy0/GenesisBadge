// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC1155/ERC1155.sol";
import "@openzeppelin/contracts/access/AccessControl.sol";
import "@openzeppelin/contracts/utils/Pausable.sol";
import "@openzeppelin/contracts/utils/cryptography/MerkleProof.sol";

/**
 * @title GenesisBadge1155
 * @notice Soulbound ERC-1155 activation badge with free Merkle mint and burn-to-activate
 */
contract GenesisBadge1155 is ERC1155, AccessControl, Pausable {
    // Roles
    bytes32 public constant ROOT_SETTER_ROLE = keccak256("ROOT_SETTER_ROLE");

    // Badge configuration per ID
    struct BadgeConfig {
        bytes32 merkleRoot;
        uint256 maxSupply;
        uint256 totalMinted;
        bool mintOpen;
        bool redeemOpen;
    }

    // Storage
    mapping(uint256 => BadgeConfig) public badges;
    mapping(address => mapping(uint256 => uint256)) public claimed;
    mapping(address => uint256) public activationNonceOf;

    // Events
    event RootUpdated(uint256 indexed id, bytes32 oldRoot, bytes32 newRoot);
    event MintOpened(uint256 indexed id, bool isOpen);
    event RedeemOpened(uint256 indexed id, bool isOpen);
    event Minted(address indexed to, uint256 indexed id, uint256 amount, uint256 index);
    event Activated(address indexed account, uint256 indexed id, uint256 amount, uint256 activationNonce);
    event MaxSupplySet(uint256 indexed id, uint256 oldMax, uint256 newMax);

    constructor(string memory uri_) ERC1155(uri_) {
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _grantRole(ROOT_SETTER_ROLE, msg.sender);
    }

    // ============ MINT FUNCTIONS ============

    /**
     * @notice Free mint with Merkle proof
     * @param id Badge token ID
     * @param amount Amount to mint
     * @param index User's index in Merkle tree
     * @param allowedAmount Total amount user is allowed to mint
     * @param proof Merkle proof
     */
    function mintAllowlisted(uint256 id, uint256 amount, uint256 index, uint256 allowedAmount, bytes32[] calldata proof)
        external
        whenNotPaused
    {
        BadgeConfig storage badge = badges[id];

        require(badge.mintOpen, "Mint not open");
        require(claimed[msg.sender][id] + amount <= allowedAmount, "Exceeds allowed amount");
        require(badge.maxSupply == 0 || badge.totalMinted + amount <= badge.maxSupply, "Exceeds max supply");

        // Verify Merkle proof
        bytes32 leaf = keccak256(abi.encodePacked(index, msg.sender, allowedAmount, id));
        require(MerkleProof.verify(proof, badge.merkleRoot, leaf), "Invalid proof");

        // Update state
        claimed[msg.sender][id] += amount;
        badge.totalMinted += amount;

        // Mint
        _mint(msg.sender, id, amount, "");

        emit Minted(msg.sender, id, amount, index);
    }

    // ============ REDEEM/ACTIVATE FUNCTIONS ============

    /**
     * @notice Burn badge to activate (awards preGGP off-chain)
     * @param id Badge token ID
     * @param amount Amount to burn/activate
     */
    function redeem(uint256 id, uint256 amount) external whenNotPaused {
        require(badges[id].redeemOpen, "Redeem not open");
        require(balanceOf(msg.sender, id) >= amount, "Insufficient balance");

        // Burn
        _burn(msg.sender, id, amount);

        // Increment activation nonce
        uint256 nonce = activationNonceOf[msg.sender]++;

        emit Activated(msg.sender, id, amount, nonce);
    }

    // ============ SOULBOUND (NON-TRANSFERABLE) ============

    function setApprovalForAll(address, bool) public pure override {
        revert("SBT: approvals disabled");
    }

    function safeTransferFrom(address, address, uint256, uint256, bytes memory) public pure override {
        revert("SBT: non-transferable");
    }

    function safeBatchTransferFrom(address, address, uint256[] memory, uint256[] memory, bytes memory)
        public
        pure
        override
    {
        revert("SBT: non-transferable");
    }

    // ============ ADMIN FUNCTIONS ============

    function setURI(string memory newUri) external onlyRole(DEFAULT_ADMIN_ROLE) {
        _setURI(newUri);
    }

    function setMerkleRoot(uint256 id, bytes32 root) external onlyRole(ROOT_SETTER_ROLE) {
        bytes32 oldRoot = badges[id].merkleRoot;
        badges[id].merkleRoot = root;
        emit RootUpdated(id, oldRoot, root);
    }

    function setMintOpen(uint256 id, bool open) external onlyRole(DEFAULT_ADMIN_ROLE) {
        badges[id].mintOpen = open;
        emit MintOpened(id, open);
    }

    function setRedeemOpen(uint256 id, bool open) external onlyRole(DEFAULT_ADMIN_ROLE) {
        badges[id].redeemOpen = open;
        emit RedeemOpened(id, open);
    }

    function setMaxSupply(uint256 id, uint256 maxSupply) external onlyRole(DEFAULT_ADMIN_ROLE) {
        uint256 oldMax = badges[id].maxSupply;
        badges[id].maxSupply = maxSupply;
        emit MaxSupplySet(id, oldMax, maxSupply);
    }

    function pause() external onlyRole(DEFAULT_ADMIN_ROLE) {
        _pause();
    }

    function unpause() external onlyRole(DEFAULT_ADMIN_ROLE) {
        _unpause();
    }

    // ============ VIEW FUNCTIONS ============

    function merkleRoot(uint256 id) external view returns (bytes32) {
        return badges[id].merkleRoot;
    }

    function mintOpen(uint256 id) external view returns (bool) {
        return badges[id].mintOpen;
    }

    function redeemOpen(uint256 id) external view returns (bool) {
        return badges[id].redeemOpen;
    }

    function maxSupply(uint256 id) external view returns (uint256) {
        return badges[id].maxSupply;
    }

    function totalMinted(uint256 id) external view returns (uint256) {
        return badges[id].totalMinted;
    }

    // ============ INTERFACE SUPPORT ============

    function supportsInterface(bytes4 interfaceId) public view override(ERC1155, AccessControl) returns (bool) {
        return super.supportsInterface(interfaceId);
    }
}
