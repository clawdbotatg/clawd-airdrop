// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import "@openzeppelin/contracts/utils/cryptography/MerkleProof.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/ReentrancyGuard.sol";

/**
 * @title CLAWDAirdrop
 * @notice Merkle-proof airdrop. Owner deposits CLAWD + sets root.
 *         Users claim with proof. 1% burned per claim.
 */
contract CLAWDAirdrop is Ownable, ReentrancyGuard {
    using SafeERC20 for IERC20;

    IERC20 public immutable clawd;
    address public constant DEAD = 0x000000000000000000000000000000000000dEaD;

    bytes32 public merkleRoot;
    uint256 public totalClaimed;
    uint256 public totalBurned;
    uint256 public constant BURN_BPS = 100; // 1%

    mapping(address => bool) public hasClaimed;

    event RootSet(bytes32 root);
    event Claimed(address indexed user, uint256 amount, uint256 burned);

    constructor(address _clawd, address _owner) Ownable(_owner) {
        clawd = IERC20(_clawd);
    }

    function setMerkleRoot(bytes32 _root) external onlyOwner {
        merkleRoot = _root;
        emit RootSet(_root);
    }

    function claim(uint256 amount, bytes32[] calldata proof) external nonReentrant {
        require(!hasClaimed[msg.sender], "Already claimed");
        require(merkleRoot != bytes32(0), "No root set");

        bytes32 leaf = keccak256(bytes.concat(keccak256(abi.encode(msg.sender, amount))));
        require(MerkleProof.verify(proof, merkleRoot, leaf), "Invalid proof");

        hasClaimed[msg.sender] = true;

        uint256 burnAmt = (amount * BURN_BPS) / 10000;
        uint256 payout = amount - burnAmt;

        if (burnAmt > 0) { clawd.safeTransfer(DEAD, burnAmt); totalBurned += burnAmt; }
        clawd.safeTransfer(msg.sender, payout);
        totalClaimed += amount;

        emit Claimed(msg.sender, payout, burnAmt);
    }

    function withdraw() external onlyOwner {
        uint256 bal = clawd.balanceOf(address(this));
        require(bal > 0, "Nothing to withdraw");
        clawd.safeTransfer(owner(), bal);
    }
}
