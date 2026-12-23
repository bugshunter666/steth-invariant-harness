// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

interface IMock {
    function balanceOf(address) external view returns (uint256);
    function sharesOf(address) external view returns (uint256);
    function rate() external view returns (uint256);
    function transfer(address, uint256) external returns (bool);
    function transferFrom(address, address, uint256) external returns (bool);
}

/// The trap: credits the amount that came in. A rebase moves the balance and
/// the book stops matching the money.
contract NaiveVault {
    IMock public immutable token;
    mapping(address => uint256) public credit;
    uint256 public totalCredit;

    constructor(IMock _token) { token = _token; }

    function deposit(uint256 amount) external {
        require(token.transferFrom(msg.sender, address(this), amount), "transferFrom");
        credit[msg.sender] += amount;
        totalCredit += amount;
    }

    function withdraw(uint256 amount) external {
        require(credit[msg.sender] >= amount, "credit");
        credit[msg.sender] -= amount;
        totalCredit -= amount;
        require(token.transfer(msg.sender, amount), "transfer");
    }
}

/// The fix: credits shares, so a rebase moves everyone's value and nobody's
/// claim. The rate is read only when a value is quoted.
contract ShareVault {
    IMock public immutable token;
    mapping(address => uint256) public shares;
    uint256 public totalSharesHeld;

    constructor(IMock _token) { token = _token; }

    function deposit(uint256 amount) external {
        uint256 s = amount * 1e18 / token.rate();
        require(token.transferFrom(msg.sender, address(this), amount), "transferFrom");
        shares[msg.sender] += s;
        totalSharesHeld += s;
    }

    function withdraw(uint256 shareAmount) external {
        require(shares[msg.sender] >= shareAmount, "shares");
        shares[msg.sender] -= shareAmount;
        totalSharesHeld -= shareAmount;
        require(token.transfer(msg.sender, shareAmount * token.rate() / 1e18), "transfer");
    }

    function valueOf(address who) external view returns (uint256) {
        return shares[who] * token.rate() / 1e18;
    }

    function totalValue() external view returns (uint256) {
        return token.balanceOf(address(this));
    }
}
