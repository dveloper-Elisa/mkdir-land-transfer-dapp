// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {AccessControl} from "@openzeppelin/contracts/access/AccessControl.sol";

contract LandRegistry is AccessControl {
    bytes32 public constant REGISTRAR_ROLE = keccak256("REGISTRAR_ROLE");

    struct Parcel {
        address owner;
        bytes32 documentHash; // fingerprint of the title document
    }

    mapping(string => Parcel) private parcels;

    error AlreadyRegistered();
    error NotRegistered();
    error InvalidInput();

    event LandRegistered(string parcelId, address indexed owner, bytes32 documentHash);

    constructor() {
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _grantRole(REGISTRAR_ROLE, msg.sender);
    }

    function registerLand(string calldata parcelId, address owner, bytes32 documentHash)
        external
        onlyRole(REGISTRAR_ROLE)
    {
        if (bytes(parcelId).length == 0 || owner == address(0) || documentHash == bytes32(0)) {
            revert InvalidInput();
        }
        if (parcels[parcelId].owner != address(0)) revert AlreadyRegistered();

        parcels[parcelId] = Parcel(owner, documentHash);
        emit LandRegistered(parcelId, owner, documentHash);
    }

    function getParcel(string calldata parcelId) external view returns (Parcel memory) {
        if (parcels[parcelId].owner == address(0)) revert NotRegistered();
        return parcels[parcelId];
    }
}