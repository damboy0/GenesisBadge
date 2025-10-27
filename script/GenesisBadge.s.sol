// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "forge-std/Script.sol";
import "../src/GenesisBadge.sol";

contract DeployGenesisBadge is Script {
    function run() external {
        uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");

        // Load metadata URI from environment (or set default)
        string memory metadataURI =
            vm.envOr("METADATA_URI", string("ipfs://bafkreifdk3czqinllpngdap633akegtmbqnw53qo6wqgkd2aoooo2hg45a"));

        // Load badge configuration from environment
        uint256 badgeId = vm.envOr("BADGE_ID", uint256(1));
        uint256 maxSupply = vm.envOr("MAX_SUPPLY", uint256(10000));
        uint256 maxPerWallet = vm.envOr("MAX_PER_WALLET", uint256(1));
        uint256 claimPrice = vm.envOr("CLAIM_PRICE", uint256(0)); // 0 = free
        bool useMerkle = vm.envOr("USE_MERKLE", false);
        bool autoOpen = vm.envOr("AUTO_OPEN", true); // Auto-open claim and redeem

        vm.startBroadcast(deployerPrivateKey);

        // Deploy the contract
        GenesisBadge1155 badge = new GenesisBadge1155(metadataURI);

        console.log("====================================");
        console.log("GenesisBadge1155 DEPLOYED");
        console.log("====================================");
        console.log("Contract Address:", address(badge));
        console.log("Deployer/Admin:", vm.addr(deployerPrivateKey));
        console.log("Metadata URI:", metadataURI);
        console.log("");

        // Configure Badge ID
        console.log("====================================");
        console.log("CONFIGURING BADGE ID:", badgeId);
        console.log("====================================");

        // Set claim price (0 = free)
        badge.setClaimPrice(badgeId, claimPrice);
        console.log("Claim Price set to:", claimPrice, "wei");
        if (claimPrice == 0) {
            console.log("-> FREE CLAIM");
        } else {
            console.log("-> PAID CLAIM:", claimPrice / 1 ether, "ETH");
        }

        // Set max supply
        badge.setMaxSupply(badgeId, maxSupply);
        if (maxSupply == 0) {
            console.log("Max Supply: UNLIMITED");
        } else {
            console.log("Max Supply:", maxSupply);
        }

        // Set max per wallet
        badge.setMaxPerWallet(badgeId, maxPerWallet);
        if (maxPerWallet == 0) {
            console.log("Max Per Wallet: UNLIMITED");
        } else {
            console.log("Max Per Wallet:", maxPerWallet);
        }

        // Set Merkle requirement
        badge.setUseMerkle(badgeId, useMerkle);
        if (useMerkle) {
            console.log("Merkle Proof: REQUIRED (whitelist only)");
            console.log("-> Don't forget to set Merkle root!");
        } else {
            console.log("Merkle Proof: NOT REQUIRED (public claim)");
        }

        // Auto-open claim and redeem if enabled
        if (autoOpen) {
            badge.setClaimOpen(badgeId, true);
            badge.setRedeemOpen(badgeId, true);
            console.log("Claim Status: OPEN");
            console.log("Redeem Status: OPEN");
            console.log("-> Users can claim and activate immediately!");
        } else {
            console.log("Claim Status: CLOSED (open manually later)");
            console.log("Redeem Status: CLOSED (open manually later)");
        }

        console.log("");
        console.log("====================================");
        console.log("DEPLOYMENT COMPLETE!");
        console.log("====================================");
        console.log("");
        console.log("Next steps:");
        console.log("1. Users can claim badges at:", address(badge));
        if (useMerkle) {
            console.log("2. Set Merkle root: forge script script/SetMerkleRoot.s.sol");
        }
        console.log("3. Users call claimFree(%s, 1) to get badge", badgeId);
        console.log("4. Users call redeem(%s, 1) to activate", badgeId);
        console.log("");

        vm.stopBroadcast();
    }
}

// contract DeployGenesisBadge is Script {
//     function run() external {
//         uint256 deployerPrivateKey = vm.envUint("PRIVATE_KEY");

//         // Load metadata URI from environment (or set default)
//         string memory metadataURI = vm.envOr(
//             "METADATA_URI", string("http://ipfs.io/ipfs/bafkreifdk3czqinllpngdap633akegtmbqnw53qo6wqgkd2aoooo2hg45a")
//         );

//         vm.startBroadcast(deployerPrivateKey);

//         // Deploy the contract
//         GenesisBadge1155 badge = new GenesisBadge1155(metadataURI);

//         console.log("GenesisBadge1155 deployed to:", address(badge));
//         console.log("Metadata URI:", metadataURI);
//         console.log("Deployer/Admin:", vm.addr(deployerPrivateKey));

//         vm.stopBroadcast();
//     }
// }
