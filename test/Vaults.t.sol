// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import {MockStEth} from "../src/MockStEth.sol";
import {IMock, NaiveVault, ShareVault} from "../src/Vaults.sol";

/// Offline: no RPC, no fork. A rebase is a rate change here.
contract VaultsTest is Test {
    MockStEth token;
    NaiveVault naive;
    ShareVault shareVault;
    address alice = address(0xA11CE);

    function setUp() public {
        token = new MockStEth();
        naive = new NaiveVault(IMock(address(token)));
        shareVault = new ShareVault(IMock(address(token)));
        token.mint(alice, 200e18);
    }

    /// What the vault owes must equal what it holds. After a rebase the naive
    /// vault breaks that property: the money grew and the book did not.
    function test_naiveVaultBreaksOnRebase() public {
        vm.startPrank(alice);
        naive.deposit(100e18);
        vm.stopPrank();

        assertEq(token.balanceOf(address(naive)), 100e18, "before rebase");
        assertEq(naive.totalCredit(), 100e18, "before rebase");

        token.setRate(1.1e18); // +10%

        assertEq(token.balanceOf(address(naive)), 110e18, "rebase raises the balance");
        assertEq(naive.totalCredit(), 100e18, "the book did not move");
        assertGt(token.balanceOf(address(naive)), naive.totalCredit(), "10 ether unaccounted for");
    }

    /// The share-based vault keeps the property: value moves, claims do not.
    function test_shareVaultTracksRebase() public {
        vm.startPrank(alice);
        shareVault.deposit(100e18);
        vm.stopPrank();

        token.setRate(1.1e18);

        assertEq(shareVault.totalValue(), 110e18, "value follows the rate");
        assertEq(shareVault.valueOf(alice), 110e18, "the depositor keeps the yield");
    }

    /// And it still returns what it took, with no rounding profit.
    function test_shareVaultRoundTrip() public {
        vm.startPrank(alice);
        shareVault.deposit(100e18);
        uint256 s = shareVault.shares(alice);
        shareVault.withdraw(s);
        vm.stopPrank();
        assertLe(token.balanceOf(alice), 200e18, "round trip must not profit");
    }
}
