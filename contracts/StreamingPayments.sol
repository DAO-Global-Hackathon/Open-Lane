// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import "@openzeppelin/contracts/security/ReentrancyGuard.sol";

contract StreamingPayments is ReentrancyGuard {
    struct Stream {
        address recipient;
        uint256 totalAmount;
        uint256 withdrawnAmount;
        uint256 startTime;
        uint256 stopTime;
        address token;
        bool isActive;
    }

    uint256 public streamCount;
    mapping(uint256 => Stream) public streams;
    
    event StreamCreated(uint256 streamId, address indexed recipient, uint256 totalAmount, uint256 startTime, uint256 stopTime, address token);
    event StreamWithdrawn(uint256 streamId, address indexed recipient, uint256 amount);
    event StreamCancelled(uint256 streamId, address indexed recipient, uint256 senderRefund, uint256 recipientPayout);

    function createStream(
        address recipient,
        uint256 totalAmount,
        address token,
        uint256 startTime,
        uint256 stopTime
    ) external nonReentrant {
        require(recipient != address(0), "Invalid recipient");
        require(totalAmount > 0, "Amount must be > 0");
        require(stopTime > startTime, "Invalid time range");
        
        uint256 duration = stopTime - startTime;
        require(totalAmount % duration == 0, "Amount must be divisible by duration for constant rate");
        
        IERC20(token).transferFrom(msg.sender, address(this), totalAmount);
        
        streamCount++;
        streams[streamCount] = Stream({
            recipient: recipient,
            totalAmount: totalAmount,
            withdrawnAmount: 0,
            startTime: startTime,
            stopTime: stopTime,
            token: token,
            isActive: true
        });
        
        emit StreamCreated(streamCount, recipient, totalAmount, startTime, stopTime, token);
    }

    function withdraw(uint256 streamId) external nonReentrant {
        Stream storage stream = streams[streamId];
        require(stream.isActive, "Stream not active");
        require(msg.sender == stream.recipient, "Not recipient");
        
        uint256 withdrawable = getWithdrawableAmount(streamId);
        require(withdrawable > 0, "Nothing to withdraw");
        
        stream.withdrawnAmount += withdrawable;
        if (stream.withdrawnAmount == stream.totalAmount) {
            stream.isActive = false;
        }
        
        IERC20(stream.token).transfer(stream.recipient, withdrawable);
        emit StreamWithdrawn(streamId, stream.recipient, withdrawable);
    }

    function cancelStream(uint256 streamId) external nonReentrant {
        Stream storage stream = streams[streamId];
        require(stream.isActive, "Stream not active");
        
        uint256 withdrawable = getWithdrawableAmount(streamId);
        uint256 senderRefund = stream.totalAmount - stream.withdrawnAmount - withdrawable;
        
        stream.isActive = false;
        stream.withdrawnAmount += withdrawable;
        
        IERC20(stream.token).transfer(stream.recipient, withdrawable);
        IERC20(stream.token).transfer(msg.sender, senderRefund);
        
        emit StreamCancelled(streamId, stream.recipient, senderRefund, withdrawable);
    }

    function getWithdrawableAmount(uint256 streamId) public view returns (uint256) {
        Stream memory stream = streams[streamId];
        if (!stream.isActive) return 0;
        
        uint256 elapsedTime = block.timestamp - stream.startTime;
        if (block.timestamp < stream.startTime) return 0;
        if (elapsedTime >= (stream.stopTime - stream.startTime)) {
            return stream.totalAmount - stream.withdrawnAmount;
        }
        
        uint256 duration = stream.stopTime - stream.startTime;
        uint256 available = (stream.totalAmount * elapsedTime) / duration;
        return available - stream.withdrawnAmount;
    }
}