// SPDX-License-Identifier: MIT
pragma solidity 0.8.34;

import { Test } from "forge-std/Test.sol";
import { ArxiaAnchor } from "../contracts/anchor/ArxiaAnchor.sol";

contract ArxiaAnchorTest is Test {
    ArxiaAnchor internal anchors;
    bytes32 internal constant HEADER = keccak256("header");
    bytes32 internal constant NETWORK = keccak256("network");
    address internal constant GATEWAY = address(0xA11CE);
    address internal constant OTHER = address(0xB0B);

    event Anchored(
        bytes32 indexed header, bytes32 indexed network, uint64 sequence, address submitter
    );

    function setUp() public {
        anchors = new ArxiaAnchor();
    }

    function test_Anchor_RecordsBlockTimeAndSubmitter() public {
        vm.roll(1234);
        vm.warp(1_800_000_000);
        vm.expectEmit(true, true, false, true);
        emit Anchored(HEADER, NETWORK, 7, GATEWAY);
        vm.prank(GATEWAY);
        anchors.anchor(HEADER, NETWORK, 7);
        (uint64 blockNumber, uint64 timestamp, address submitter) = anchors.anchoredAt(HEADER);
        assertEq(blockNumber, 1234);
        assertEq(timestamp, 1_800_000_000);
        assertEq(submitter, GATEWAY);
    }

    function test_Unknown_IsAllZero() public view {
        (uint64 blockNumber, uint64 timestamp, address submitter) = anchors.anchoredAt(HEADER);
        assertEq(blockNumber, 0);
        assertEq(timestamp, 0);
        assertEq(submitter, address(0));
    }

    function test_ZeroHash_Reverts() public {
        vm.expectRevert(ArxiaAnchor.ZeroHash.selector);
        anchors.anchor(bytes32(0), NETWORK, 1);
    }

    function test_SecondAnchor_RevertsAndKeepsTheFirstRecord() public {
        vm.roll(100);
        vm.prank(GATEWAY);
        anchors.anchor(HEADER, NETWORK, 1);
        vm.roll(200);
        vm.prank(OTHER);
        vm.expectRevert(abi.encodeWithSelector(ArxiaAnchor.AlreadyAnchored.selector, HEADER, 100));
        anchors.anchor(HEADER, keccak256("another network"), 9);
        (uint64 blockNumber,, address submitter) = anchors.anchoredAt(HEADER);
        assertEq(blockNumber, 100);
        assertEq(submitter, GATEWAY);
    }

    function test_Version() public view {
        assertEq(anchors.VERSION(), "0.1.0");
    }

    function testFuzz_AnyNonZeroHash_AnchorsOnce(bytes32 header, uint64 sequence) public {
        vm.assume(header != bytes32(0));
        vm.roll(42);
        anchors.anchor(header, NETWORK, sequence);
        (uint64 blockNumber,,) = anchors.anchoredAt(header);
        assertEq(blockNumber, 42);
        vm.expectRevert(abi.encodeWithSelector(ArxiaAnchor.AlreadyAnchored.selector, header, 42));
        anchors.anchor(header, NETWORK, sequence);
    }
}
