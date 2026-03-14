// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/Counters.sol";

/**
 * @title DeFiCreditScore
 * @dev 链上信用评分系统
 */
contract DeFiCreditScore is Ownable {
    using Counters for Counters.Counter;

    // 常量
    uint256 public constant BASE_SCORE = 500;
    uint256 public constant MAX_SCORE = 1000;
    uint256 public constant MIN_SCORE = 0;

    // 评分权重
    uint256 public lendingWeight = 30;      // 30%
    uint256 public volumeWeight = 25;       // 25%
    uint256 public holdingWeight = 20;      // 20%
    uint256 public liquidationPenalty = 25; // -25%

    // 用户数据
    struct UserData {
        uint256 score;
        uint256 lastUpdated;
        uint256 totalBorrowed;
        uint256 totalRepaid;
        uint256 totalLiquidated;
        uint256 totalVolume;
        uint256 holdingDays;
        uint256 onTimeRepayments;
        uint256 lateRepayments;
    }

    // 状态变量
    mapping(address => UserData) public users;
    mapping(address => bool) public authorizedOracles;
    
    Counters.Counter private _userCount;

    // 事件
    event ScoreUpdated(address indexed user, uint256 oldScore, uint256 newScore);
    event LendingEventRecorded(address indexed user, string action, uint256 amount);
    event VolumeRecorded(address indexed user, uint256 amount);
    event LiquidationRecorded(address indexed user, uint256 amount);

    modifier onlyOracle() {
        require(authorizedOracles[msg.sender], "Not authorized oracle");
        _;
    }

    constructor() Ownable(msg.sender) {}

    /**
     * @dev 计算信用分
     */
    function calculateScore(address _user) public view returns (uint256) {
        UserData memory data = users[_user];
        
        if (data.lastUpdated == 0) {
            return BASE_SCORE;
        }

        int256 score = int256(BASE_SCORE);

        // 借贷历史加分
        if (data.totalBorrowed > 0) {
            uint256 repaymentRatio = (data.totalRepaid * 100) / data.totalBorrowed;
            if (repaymentRatio >= 100) {
                score += int256(repaymentRatio * lendingWeight / 10);
            } else {
                score -= int256((100 - repaymentRatio) * lendingWeight / 5);
            }
        }

        // 准时还款加分
        score += int256(data.onTimeRepayments * 5);
        score -= int256(data.lateRepayments * 10);

        // 交易量加分
        uint256 volumeBonus = (data.totalVolume / 100 ether) * volumeWeight;
        score += int256(volumeBonus);

        // 持仓时长加分
        score += int256(data.holdingDays * holdingWeight / 30);

        // 清算惩罚
        score -= int256(data.totalLiquidated * liquidationPenalty / 100);

        // 边界检查
        if (score < 0) score = 0;
        if (score > int256(MAX_SCORE)) score = int256(MAX_SCORE);

        return uint256(score);
    }

    /**
     * @dev 更新用户信用分
     */
    function updateScore(address _user) external {
        uint256 oldScore = users[_user].score;
        uint256 newScore = calculateScore(_user);

        users[_user].score = newScore;
        users[_user].lastUpdated = block.timestamp;

        if (oldScore == 0) {
            _userCount.increment();
        }

        emit ScoreUpdated(_user, oldScore, newScore);
    }

    /**
     * @dev 记录借贷事件（Oracle 调用）
     */
    function recordLendingEvent(
        address _user,
        string calldata _action,
        uint256 _amount
    ) external onlyOracle {
        UserData storage data = users[_user];

        if (keccak256(bytes(_action)) == keccak256("borrow")) {
            data.totalBorrowed += _amount;
        } else if (keccak256(bytes(_action)) == keccak256("repay")) {
            data.totalRepaid += _amount;
            data.onTimeRepayments++;
        } else if (keccak256(bytes(_action)) == keccak256("late_repay")) {
            data.totalRepaid += _amount;
            data.lateRepayments++;
        }

        emit LendingEventRecorded(_user, _action, _amount);
    }

    /**
     * @dev 记录交易量（Oracle 调用）
     */
    function recordVolume(address _user, uint256 _amount) external onlyOracle {
        users[_user].totalVolume += _amount;
        emit VolumeRecorded(_user, _amount);
    }

    /**
     * @dev 记录清算（Oracle 调用）
     */
    function recordLiquidation(address _user, uint256 _amount) external onlyOracle {
        users[_user].totalLiquidated += _amount;
        emit LiquidationRecorded(_user, _amount);
    }

    /**
     * @dev 更新持仓天数
     */
    function updateHoldingDays(address _user, uint256 _days) external onlyOracle {
        users[_user].holdingDays = _days;
    }

    /**
     * @dev 获取信用等级
     */
    function getCreditLevel(address _user) external view returns (string memory) {
        uint256 score = calculateScore(_user);

        if (score >= 850) return "Diamond";
        if (score >= 750) return "Platinum";
        if (score >= 650) return "Gold";
        if (score >= 550) return "Silver";
        return "Bronze";
    }

    /**
     * @dev 获取利率折扣
     */
    function getInterestDiscount(address _user) external view returns (uint256) {
        uint256 score = calculateScore(_user);
        
        if (score < 500) return 0;
        
        // 500-1000 → 0-50% 折扣
        return (score - 500) / 10;
    }

    /**
     * @dev 获取用户完整数据
     */
    function getUserData(address _user) external view returns (UserData memory) {
        return users[_user];
    }

    /**
     * @dev 获取用户总数
     */
    function getUserCount() external view returns (uint256) {
        return _userCount.current();
    }

    // 管理函数
    function setAuthorizedOracle(address _oracle, bool _authorized) external onlyOwner {
        authorizedOracles[_oracle] = _authorized;
    }

    function setWeights(
        uint256 _lendingWeight,
        uint256 _volumeWeight,
        uint256 _holdingWeight,
        uint256 _liquidationPenalty
    ) external onlyOwner {
        lendingWeight = _lendingWeight;
        volumeWeight = _volumeWeight;
        holdingWeight = _holdingWeight;
        liquidationPenalty = _liquidationPenalty;
    }
}
