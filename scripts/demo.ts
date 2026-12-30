import { network } from "hardhat";

const { ethers } = await network.connect();
const [registrar, seller, spouse, buyer] = await ethers.getSigners();

const registry = await ethers.deployContract("LandRegistry");
await registry.waitForDeployment();
console.log("Contract:", await registry.getAddress());

const id = "PARCEL-001";
const doc = ethers.id("sample title document");

await (await registry.registerLand(id, seller.address, spouse.address, doc)).wait();
await (await registry.connect(seller).initiateTransfer(id, buyer.address)).wait();
await (await registry.connect(spouse).giveSpouseConsent(id)).wait();
await (await registry.connect(buyer).acceptTransfer(id)).wait();
await (await registry.connect(registrar).approveTransfer(id, ethers.ZeroAddress)).wait();

console.log("New owner:", (await registry.getParcel(id)).owner);
console.log("Buyer:    ", buyer.address);
console.log("History:  ", await registry.getHistory(id));
