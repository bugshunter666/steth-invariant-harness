# stETH/wstETH integration invariant harness

The first slice of the harness described in the LEGO Pebble proposal: one handler,
one invariant, and a fork run against the real contracts.

## What runs offline (no RPC, no key)

```
git clone https://github.com/bugshunter666/steth-invariant-harness
cd steth-invariant-harness
forge install foundry-rs/forge-std
forge test --no-match-contract StEthFork
```

Three tests, all passing:

- `test_naiveVaultBreaksOnRebase` - a vault that credits the amount deposited is
  wrong the moment the rate moves. After a +10% rebase it holds 110 stETH and
  owes 100, and the extra 10 belongs to nobody. The test asserts the break, so
  the trap is a failing property rather than a paragraph.
- `test_shareVaultTracksRebase` - the same deposit into a vault that credits
  shares: the value moves to 110 and the depositor keeps it.
- `test_shareVaultRoundTrip` - deposit and withdraw returns no more than it took.

## What runs against mainnet

```
RPC_URL=<any ethereum rpc> FORK_BLOCK=26695000 forge test --match-contract StEthFork -vv
```

Two tests, both passing at block 26695000:

- `test_roundTripNeverProfits` - `getStETHByWstETH(getWstETHByStETH(x)) <= x` for
  1 wei, 1 gwei and 1 ether, on the deployed wstETH at
  0x7f39C581F595B53c5cb19bD0b3f8dA6c935E2Ca0.
- `test_rateAndAsymmetry` - wstETH is worth more than one stETH, and the two
  quote functions are not inverses.

The fork suite skips itself when `RPC_URL` is unset, so the offline run never
needs the network.

## What is not here yet

The handler set and the invariant list in the proposal are broader than this:
wrap and unwrap as stateful actions under a rebasing balance, approvals, and a
contract that keeps stETH as internal accounting across a negative rebase. This
repo is the shape of the thing, not the finished harness.
