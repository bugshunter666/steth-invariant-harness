// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

/// Minimal stand-in for a rebasing token, so the accounting traps can be
/// exercised offline. Balances are shares; the rate moves underneath them.
contract MockStEth {
    mapping(address => uint256) public sharesOf;
    uint256 public totalShares;
    uint256 public rate = 1e18; // wei per share

    function mint(address to, uint256 shares) external {
        sharesOf[to] += shares;
        totalShares += shares;
    }

    function balanceOf(address who) public view returns (uint256) {
        return sharesOf[who] * rate / 1e18;
    }

    function totalSupply() external view returns (uint256) {
        return totalShares * rate / 1e18;
    }

    /// Move the rate, the way a rebase does: every balance changes, no share
    /// count does.
    function setRate(uint256 newRate) external {
        rate = newRate;
    }

    function transfer(address to, uint256 amount) external returns (bool) {
        uint256 shares = amount * 1e18 / rate;
        require(sharesOf[msg.sender] >= shares, "balance");
        sharesOf[msg.sender] -= shares;
        sharesOf[to] += shares;
        return true;
    }

    function transferFrom(address from, address to, uint256 amount) external returns (bool) {
        uint256 shares = amount * 1e18 / rate;
        require(sharesOf[from] >= shares, "balance");
        sharesOf[from] -= shares;
        sharesOf[to] += shares;
        return true;
    }
}
