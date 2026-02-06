// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;
import "forge-std/Test.sol";
import "../contracts/CLAWDAirdrop.sol";
import "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import "@openzeppelin/contracts/utils/cryptography/MerkleProof.sol";

contract MockCLAWD is ERC20 {
    constructor() ERC20("CLAWD","CLAWD") { _mint(msg.sender, 100e27); }
}

contract CLAWDAirdropTest is Test {
    CLAWDAirdrop public airdrop;
    MockCLAWD public clawd;
    address owner = address(0xBEEF);
    address alice = address(0xA11CE);
    address bob = address(0xB0B);
    address constant DEAD = 0x000000000000000000000000000000000000dEaD;
    uint256 constant AMT = 100_000 * 1e18;

    // Build a simple 2-leaf Merkle tree
    bytes32 leafAlice;
    bytes32 leafBob;
    bytes32 root;

    function setUp() public {
        clawd = new MockCLAWD();
        airdrop = new CLAWDAirdrop(address(clawd), owner);
        clawd.transfer(address(airdrop), 10e24);

        leafAlice = keccak256(bytes.concat(keccak256(abi.encode(alice, AMT))));
        leafBob = keccak256(bytes.concat(keccak256(abi.encode(bob, AMT * 2))));

        if (leafAlice <= leafBob) {
            root = keccak256(abi.encodePacked(leafAlice, leafBob));
        } else {
            root = keccak256(abi.encodePacked(leafBob, leafAlice));
        }

        vm.prank(owner);
        airdrop.setMerkleRoot(root);
    }

    function test_Claim() public {
        bytes32[] memory proof = new bytes32[](1);
        proof[0] = leafBob;
        uint256 deadBefore = clawd.balanceOf(DEAD);
        vm.prank(alice); airdrop.claim(AMT, proof);
        uint256 burn = AMT / 100;
        assertEq(clawd.balanceOf(alice), AMT - burn);
        assertEq(clawd.balanceOf(DEAD), deadBefore + burn);
    }

    function test_RevertDoubleClaim() public {
        bytes32[] memory proof = new bytes32[](1);
        proof[0] = leafBob;
        vm.prank(alice); airdrop.claim(AMT, proof);
        vm.prank(alice);
        vm.expectRevert("Already claimed");
        airdrop.claim(AMT, proof);
    }

    function test_RevertBadProof() public {
        bytes32[] memory proof = new bytes32[](1);
        proof[0] = bytes32(uint256(1234));
        vm.prank(alice);
        vm.expectRevert("Invalid proof");
        airdrop.claim(AMT, proof);
    }

    function test_OwnerWithdraw() public {
        uint256 bal = clawd.balanceOf(address(airdrop));
        vm.prank(owner); airdrop.withdraw();
        assertEq(clawd.balanceOf(owner), bal);
    }

    function test_RevertNotOwnerSetRoot() public {
        vm.prank(alice);
        vm.expectRevert();
        airdrop.setMerkleRoot(bytes32(0));
    }

    function test_Stats() public {
        bytes32[] memory proof = new bytes32[](1);
        proof[0] = leafBob;
        vm.prank(alice); airdrop.claim(AMT, proof);
        assertEq(airdrop.totalClaimed(), AMT);
        assertEq(airdrop.totalBurned(), AMT / 100);
    }
}
