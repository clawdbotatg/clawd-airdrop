//SPDX-License-Identifier: MIT
pragma solidity ^0.8.19;
import "./DeployHelpers.s.sol";
import { DeployCLAWDAirdrop } from "./DeployCLAWDAirdrop.s.sol";
contract DeployScript is ScaffoldETHDeploy {
  function run() external { DeployCLAWDAirdrop d = new DeployCLAWDAirdrop(); d.run(); }
}
