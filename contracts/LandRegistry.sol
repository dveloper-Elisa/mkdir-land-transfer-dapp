// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {AccessControl} from "@openzeppelin/contracts/access/AccessControl.sol";

contract LandRegistry is AccessControl {
    bytes32 public constant REGISTRAR_ROLE = keccak256("REGISTRAR_ROLE");

    enum Status { None, Initiated, Accepted }

    struct Parcel {
        address owner;
        address spouse; // zero address if no consent is needed
        bytes32 documentHash;
    }

    struct Transfer {
        address buyer;
        Status status;
        bool spouseConsented;
    }

    mapping(string => Parcel) private parcels;
    mapping(string => Transfer) private transfers;
    mapping(string => address[]) private history;

    error AlreadyRegistered();
    error NotRegistered();
    error InvalidInput();
    error NotParcelOwner();
    error NotSpouse();
    error NotBuyer();
    error TransferAlreadyPending();
    error WrongStatus();
    error SpouseConsentRequired();
    error NotAllowed();

    event LandRegistered(string parcelId, address indexed owner, bytes32 documentHash);
    event TransferInitiated(string parcelId, address indexed seller, address indexed buyer);
    event SpouseConsented(string parcelId, address indexed spouse);
    event TransferAccepted(string parcelId, address indexed buyer);
    event TransferApproved(string parcelId, address indexed from, address indexed to);
    event TransferCancelled(string parcelId, address indexed by);

    constructor() {
        _grantRole(DEFAULT_ADMIN_ROLE, msg.sender);
        _grantRole(REGISTRAR_ROLE, msg.sender);
    }

    function registerLand(string calldata parcelId, address owner, address spouse, bytes32 documentHash)
        external
        onlyRole(REGISTRAR_ROLE)
    {
        if (bytes(parcelId).length == 0 || owner == address(0) || owner == spouse || documentHash == bytes32(0)) {
            revert InvalidInput();
        }
        if (parcels[parcelId].owner != address(0)) revert AlreadyRegistered();

        parcels[parcelId] = Parcel(owner, spouse, documentHash);
        history[parcelId].push(owner);
        emit LandRegistered(parcelId, owner, documentHash);
    }

    function initiateTransfer(string calldata parcelId, address buyer) external {
        Parcel storage p = parcels[parcelId];
        if (msg.sender != p.owner) revert NotParcelOwner();
        if (transfers[parcelId].status != Status.None) revert TransferAlreadyPending();
        if (buyer == address(0) || buyer == p.owner || buyer == p.spouse) revert InvalidInput();

        transfers[parcelId] = Transfer(buyer, Status.Initiated, false);
        emit TransferInitiated(parcelId, msg.sender, buyer);
    }

    function giveSpouseConsent(string calldata parcelId) external {
        if (msg.sender != parcels[parcelId].spouse) revert NotSpouse();
        if (transfers[parcelId].status != Status.Initiated) revert WrongStatus();

        transfers[parcelId].spouseConsented = true;
        emit SpouseConsented(parcelId, msg.sender);
    }

    function acceptTransfer(string calldata parcelId) external {
        Transfer storage t = transfers[parcelId];
        if (t.status != Status.Initiated) revert WrongStatus();
        if (msg.sender != t.buyer) revert NotBuyer();
        if (parcels[parcelId].spouse != address(0) && !t.spouseConsented) revert SpouseConsentRequired();

        t.status = Status.Accepted;
        emit TransferAccepted(parcelId, msg.sender);
    }

    function approveTransfer(string calldata parcelId, address buyerSpouse)
        external
        onlyRole(REGISTRAR_ROLE)
    {
        Transfer memory t = transfers[parcelId];
        if (t.status != Status.Accepted) revert WrongStatus();
        Parcel storage p = parcels[parcelId];
        address seller = p.owner;
        // A registrar cannot approve their own deal
        if (msg.sender == seller || msg.sender == t.buyer) revert NotAllowed();
        if (buyerSpouse == t.buyer) revert InvalidInput();

        p.owner = t.buyer;
        p.spouse = buyerSpouse;
        history[parcelId].push(t.buyer);
        delete transfers[parcelId];
        emit TransferApproved(parcelId, seller, t.buyer);
    }

    function cancelTransfer(string calldata parcelId) external {
        Transfer memory t = transfers[parcelId];
        if (t.status == Status.None) revert WrongStatus();
        if (msg.sender != parcels[parcelId].owner && msg.sender != t.buyer && !hasRole(REGISTRAR_ROLE, msg.sender)) {
            revert NotAllowed();
        }

        delete transfers[parcelId];
        emit TransferCancelled(parcelId, msg.sender);
    }

    function getParcel(string calldata parcelId) external view returns (Parcel memory) {
        if (parcels[parcelId].owner == address(0)) revert NotRegistered();
        return parcels[parcelId];
    }

    function getTransfer(string calldata parcelId) external view returns (Transfer memory) {
        return transfers[parcelId];
    }

    function getHistory(string calldata parcelId) external view returns (address[] memory) {
        return history[parcelId];
    }
}
