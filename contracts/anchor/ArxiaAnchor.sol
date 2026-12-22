// SPDX-License-Identifier: MIT
pragma solidity 0.8.34;

import { SafeCast } from "@openzeppelin/contracts/utils/math/SafeCast.sol";

/// @title  ArxiaAnchor: when a certified Arxia batch was first seen
/// @notice Records the first block in which each Arxia batch header hash
///         was submitted. Off chain, the witnesses of an Arxia network sign
///         a batch header naming the Merkle root of settled account heads;
///         the header hash is what is anchored here.
/// @dev    This contract checks nothing about the batch: it cannot verify
///         the witnesses' Ed25519 and ML-DSA-44 signatures or recompute the
///         BLAKE3 header hash. Anyone may anchor any non-zero hash. A
///         verifier checks the batch certificate against the network's
///         roster off chain, then uses this contract only for the time the
///         hash was first seen. Anchoring a hash someone else proposed can
///         only fix an earlier time for it, so there is nothing to protect.
///
///         Zero admin surface, as for the ARX token: no owner, no roles, no
///         setters, no upgrade path, no funds. `network` and `sequence` are
///         emitted for indexing only and are not checked.
contract ArxiaAnchor {
    /// @notice Semantic version of this contract source.
    string public constant VERSION = "0.1.0";

    struct Record {
        uint64 blockNumber;
        uint64 timestamp;
        address submitter;
    }

    mapping(bytes32 => Record) private _records;

    /// @notice A batch header hash was anchored for the first time.
    /// @param header    The batch header hash (BLAKE3, 32 bytes).
    /// @param network   The Arxia network identifier the submitter claims.
    /// @param sequence  The batch sequence number the submitter claims.
    /// @param submitter Who submitted it.
    event Anchored(
        bytes32 indexed header, bytes32 indexed network, uint64 sequence, address submitter
    );

    /// @notice The zero hash cannot be anchored.
    error ZeroHash();
    /// @notice The header hash is already anchored; its first record stands.
    error AlreadyAnchored(bytes32 header, uint64 blockNumber);

    /// @notice Anchor a batch header hash.
    function anchor(bytes32 header, bytes32 network, uint64 sequence) external {
        if (header == bytes32(0)) revert ZeroHash();
        Record storage record = _records[header];
        if (record.blockNumber != 0) revert AlreadyAnchored(header, record.blockNumber);
        _records[header] =
            Record(SafeCast.toUint64(block.number), SafeCast.toUint64(block.timestamp), msg.sender);
        emit Anchored(header, network, sequence, msg.sender);
    }

    /// @notice When `header` was first anchored; all zero if never.
    function anchoredAt(bytes32 header)
        external
        view
        returns (uint64 blockNumber, uint64 timestamp, address submitter)
    {
        Record storage record = _records[header];
        return (record.blockNumber, record.timestamp, record.submitter);
    }
}
