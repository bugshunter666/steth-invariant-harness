// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";

interface IWstETH {
    function getStETHByWstETH(uint256) external view returns (uint256);
    function getWstETHByStETH(uint256) external view returns (uint256);
    function stETH() external view returns (address);
}

/// Runs only when RPC_URL and FORK_BLOCK are set:
///   RPC_URL=https://... FORK_BLOCK=26695000 forge test --match-contract StEthFork
contract StEthForkTest is Test {
    IWstETH constant WSTETH = IWstETH(0x7f39C581F595B53c5cb19bD0b3f8dA6c935E2Ca0);
    bool forked;

    function setUp() public {
        try vm.envString("RPC_URL") returns (string memory url) {
            uint256 blockNo = vm.envUint("FORK_BLOCK");
            vm.createSelectFork(url, blockNo);
            forked = true;
        } catch {
            forked = false;
        }
    }

    /// The rounding property an integrator has to live with: a full round trip
    /// never returns more than it took.
    function test_roundTripNeverProfits() public {
        if (!forked) { vm.skip(true); }
        uint256[3] memory amounts = [uint256(1), 1e9, 1e18];
        for (uint256 i = 0; i < amounts.length; i++) {
            uint256 wrapped = WSTETH.getWstETHByStETH(amounts[i]);
            uint256 back = WSTETH.getStETHByWstETH(wrapped);
            assertLe(back, amounts[i], "round trip must not profit");
        }
    }

    /// wstETH is worth more than one stETH, and the two quotes are not
    /// inverses of each other.
    function test_rateAndAsymmetry() public {
        if (!forked) { vm.skip(true); }
        uint256 one = 1e18;
        uint256 stEthPerWst = WSTETH.getStETHByWstETH(one);
        assertGt(stEthPerWst, one, "wstETH should be worth more than 1 stETH");
        uint256 wstPerSt = WSTETH.getWstETHByStETH(one);
        assertLt(wstPerSt, one, "1 stETH should buy less than 1 wstETH");
    }
}
