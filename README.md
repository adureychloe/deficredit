# DeFiCredit

> 📊 链上信用评分系统

**On-chain Credit Scoring for DeFi**

## 为什么需要 DeFiCredit？

- DeFi 借贷缺乏信用评估
- 无抵押借贷风险高
- 优质用户利率优惠不足
- 链上行为未被利用

## 功能特性

- ✅ **链上行为分析** - 交易历史、借贷记录
- ✅ **信用评分算法** - 多维度评分
- ✅ **SBT 信用徽章** - 不可转移的信用证明
- ✅ **利率优惠** - 高分用户享折扣
- ✅ **The Graph 索引** - 高效数据查询
- ✅ **跨协议聚合** - Aave/Compound/Uniswap

## 快速开始

### 部署合约

```bash
npm install
npm run compile
npm run deploy
```

### 查询信用分

```javascript
const score = await deficredit.getCreditScore(userAddress);
console.log("Credit Score:", score);
```

### 铸造 SBT 徽章

```javascript
await deficredit.mintCreditBadge(userAddress);
```

## 信用评分算法

```
Credit Score = 基础分 + 加分项 - 减分项

基础分: 500

加分项:
- 借贷按时还款: +50/次
- 长期持仓: +10/月
- 高交易量: +20/100ETH
- 流动性提供: +30/协议

减分项:
- 逾期还款: -100/次
- 清算: -200/次
- 低活跃度: -10/月
```

## 合约架构

```
contracts/
├── DeFiCreditScore.sol   # 信用评分合约
├── CreditBadge.sol       # SBT 徽章
├── interfaces/
│   └── IDeFiCredit.sol
└── oracles/
    └── CreditOracle.sol  # 外部数据预言机
```

## 核心功能

### 1. 计算信用分

```solidity
function calculateScore(address user) 
    external view returns (uint256) 
{
    uint256 score = BASE_SCORE;
    
    // 借贷历史
    score += lendingBonus(user);
    score -= lendingPenalty(user);
    
    // 交易量
    score += volumeBonus(user);
    
    // 持仓时长
    score += holdingBonus(user);
    
    return bound(score, 0, 1000);
}
```

### 2. SBT 徽章

```solidity
function mintBadge(address to) external {
    uint256 score = calculateScore(to);
    require(score >= 700, "Score too low");
    
    _safeMint(to, tokenId);
    badgeLevel[tokenId] = getLevel(score);
}
```

### 3. 利率折扣

```solidity
function getInterestRate(address user) 
    external view returns (uint256) 
{
    uint256 score = calculateScore(user);
    uint256 discount = (score - 500) / 10; // 0-50%
    return baseRate * (100 - discount) / 100;
}
```

## The Graph 索引

### Schema

```graphql
type User @entity {
  id: ID!
  address: Bytes!
  score: BigInt!
  badgeLevel: String
  lendingEvents: [LendingEvent!]! @derivedFrom(field: "user")
  transactions: [Transaction!]! @derivedFrom(field: "user")
}

type LendingEvent @entity {
  id: ID!
  user: User!
  protocol: String!
  action: String!
  amount: BigInt!
  timestamp: BigInt!
}

type Transaction @entity {
  id: ID!
  user: User!
  from: Bytes!
  to: Bytes!
  value: BigInt!
  timestamp: BigInt!
}
```

### 查询示例

```graphql
{
  user(id: "0x...") {
    score
    badgeLevel
    lendingEvents(first: 10) {
      protocol
      action
      amount
    }
  }
}
```

## 评分等级

| 分数范围 | 等级 | 徽章 | 利率折扣 |
|---------|------|------|---------|
| 850-1000 | 钻石 | 💎 | 50% |
| 750-849 | 铂金 | 🏆 | 30% |
| 650-749 | 黄金 | 🥇 | 15% |
| 550-649 | 白银 | 🥈 | 5% |
| 0-549 | 青铜 | 🥉 | 0% |

## 数据来源

| 协议 | 数据类型 | 权重 |
|------|----------|------|
| Aave | 借贷历史 | 30% |
| Compound | 借贷历史 | 20% |
| Uniswap | 交易量 | 20% |
| 历史持仓 | 时间加权 | 15% |
| 清算记录 | 负面事件 | -15% |

## 前端功能

- 📊 信用分仪表盘
- 🏅 徽章展示
- 📈 评分历史
- 💰 利率计算器
- 🔍 链上数据可视化

## 技术栈

- **合约**: Solidity + Hardhat
- **索引**: The Graph
- **前端**: Next.js + wagmi
- **数据**: Aave/Compound Subgraphs

## 黑客松信息

- **赛道**: DeFi / Identity
- **创新点**: 链上行为信用评估 + SBT 徽章
- **演示**: 查询用户信用分 → 铸造徽章 → 计算利率折扣

## 集成示例

### Aave 利率折扣

```solidity
import "@aave/v3-core/contracts/interfaces/IPool.sol";

contract AaveCreditIntegration {
    function getBorrowRate(address user, address asset) 
        external view returns (uint256) 
    {
        uint256 baseRate = pool.getReserveData(asset).currentBorrowRate;
        uint256 score = deficredit.calculateScore(user);
        uint256 discount = (score - 500) / 10;
        return baseRate * (100 - discount) / 100;
    }
}
```

## License

MIT
