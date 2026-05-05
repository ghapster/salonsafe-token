// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

interface IERC20 {
  function transferFrom(address sender, address recipient, uint256 amount) external returns (bool);
  function transfer(address recipient, uint256 amount) external returns (bool);
}

contract PledgeVault {
  IERC20 public immutable token;

  struct Pledge {
    uint256 amount;
    uint256 unlockTimestamp;
    bool claimed;
  }

  mapping(address => Pledge) public pledges;

  event Pledged(address indexed user, uint256 amount, uint256 durationDays);
  event Claimed(address indexed user, uint256 amount);

  constructor(address _token) {
    token = IERC20(_token);
  }

  function pledge(uint256 amount, uint256 durationDays) external {
    require(amount > 0, "Must pledge something");
    require(durationDays == 30 || durationDays == 60 || durationDays == 90, "Invalid duration");
    require(pledges[msg.sender].amount == 0, "Already pledged");

    uint256 unlockTime = block.timestamp + durationDays * 1 days;

    token.transferFrom(msg.sender, address(this), amount);
    pledges[msg.sender] = Pledge({
      amount: amount,
      unlockTimestamp: unlockTime,
      claimed: false
    });

    emit Pledged(msg.sender, amount, durationDays);
  }

  function claim() external {
    Pledge storage p = pledges[msg.sender];
    require(p.amount > 0, "No pledge");
    require(block.timestamp >= p.unlockTimestamp, "Still locked");
    require(!p.claimed, "Already claimed");

    p.claimed = true;
    uint256 reward = calculateReward(p.amount, p.unlockTimestamp - (block.timestamp - (p.unlockTimestamp - block.timestamp)));

    token.transfer(msg.sender, p.amount + reward);

    emit Claimed(msg.sender, p.amount + reward);
  }

  function calculateReward(uint256 base, uint256 duration) public pure returns (uint256) {
    if (duration == 30 days) return base / 20;    // +5%
    if (duration == 60 days) return base / 10;    // +10%
    if (duration == 90 days) return base * 15 / 100; // +15%
    return 0;
  }

  function getPledge(address user) external view returns (Pledge memory) {
    return pledges[user];
  }
}
