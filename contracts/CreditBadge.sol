// SPDX-License-Identifier: MIT
pragma solidity ^0.8.20;

import "@openzeppelin/contracts/token/ERC721/ERC721.sol";
import "@openzeppelin/contracts/token/ERC721/extensions/ERC721Burnable.sol";
import "@openzeppelin/contracts/access/Ownable.sol";
import "@openzeppelin/contracts/utils/Counters.sol";

/**
 * @title CreditBadge
 * @dev SBT (Soulbound Token) 信用徽章
 */
contract CreditBadge is ERC721, ERC721Burnable, Ownable {
    using Counters for Counters.Counter;

    Counters.Counter private _tokenIdCounter;

    // 徽章等级
    enum BadgeLevel { Bronze, Silver, Gold, Platinum, Diamond }

    // 徽章数据
    struct BadgeData {
        BadgeLevel level;
        uint256 score;
        uint256 mintedAt;
        bool transferable;
    }

    mapping(uint256 => BadgeData) public badgeData;
    mapping(address => uint256) public userBadge;

    // 信用评分合约
    address public creditScoreContract;

    // SBT 标志
    bool public isSoulbound = true;

    // 事件
    event BadgeMinted(address indexed user, uint256 tokenId, BadgeLevel level, uint256 score);
    event BadgeUpgraded(address indexed user, uint256 tokenId, BadgeLevel oldLevel, BadgeLevel newLevel);

    constructor(address _creditScoreContract) 
        ERC721("DeFiCredit Badge", "DCB") 
        Ownable(msg.sender) 
    {
        creditScoreContract = _creditScoreContract;
    }

    /**
     * @dev 铸造徽章
     */
    function mintBadge(address _to) external returns (uint256) {
        require(userBadge[_to] == 0, "Already has badge");

        // 获取信用分
        uint256 score = IDeFiCredit(creditScoreContract).calculateScore(_to);
        BadgeLevel level = _getLevel(score);

        require(score >= 500, "Score too low for badge");

        _tokenIdCounter.increment();
        uint256 tokenId = _tokenIdCounter.current();

        _safeMint(_to, tokenId);

        badgeData[tokenId] = BadgeData({
            level: level,
            score: score,
            mintedAt: block.timestamp,
            transferable: !isSoulbound
        });

        userBadge[_to] = tokenId;

        emit BadgeMinted(_to, tokenId, level, score);

        return tokenId;
    }

    /**
     * @dev 升级徽章
     */
    function upgradeBadge(address _user) external {
        uint256 tokenId = userBadge[_user];
        require(tokenId != 0, "No badge");

        uint256 newScore = IDeFiCredit(creditScoreContract).calculateScore(_user);
        BadgeLevel newLevel = _getLevel(newScore);

        BadgeData storage badge = badgeData[tokenId];
        BadgeLevel oldLevel = badge.level;

        require(newLevel > oldLevel, "Score not improved");

        badge.level = newLevel;
        badge.score = newScore;

        emit BadgeUpgraded(_user, tokenId, oldLevel, newLevel);
    }

    /**
     * @dev 获取等级
     */
    function _getLevel(uint256 _score) internal pure returns (BadgeLevel) {
        if (_score >= 850) return BadgeLevel.Diamond;
        if (_score >= 750) return BadgeLevel.Platinum;
        if (_score >= 650) return BadgeLevel.Gold;
        if (_score >= 550) return BadgeLevel.Silver;
        return BadgeLevel.Bronze;
    }

    /**
     * @dev 获取徽章等级名称
     */
    function getLevelName(uint256 _tokenId) external view returns (string memory) {
        BadgeLevel level = badgeData[_tokenId].level;
        
        if (level == BadgeLevel.Diamond) return "Diamond";
        if (level == BadgeLevel.Platinum) return "Platinum";
        if (level == BadgeLevel.Gold) return "Gold";
        if (level == BadgeLevel.Silver) return "Silver";
        return "Bronze";
    }

    /**
     * @dev 阻止 SBT 转移
     */
    function _update(address to, uint256 tokenId, address auth)
        internal
        override
        returns (address)
    {
        address from = _ownerOf(tokenId);
        
        if (isSoulbound && from != address(0) && to != address(0)) {
            require(badgeData[tokenId].transferable, "SBT: non-transferable");
        }

        return super._update(to, tokenId, auth);
    }

    // 管理函数
    function setSoulbound(bool _isSoulbound) external onlyOwner {
        isSoulbound = _isSoulbound;
    }

    function setCreditScoreContract(address _contract) external onlyOwner {
        creditScoreContract = _contract;
    }
}

interface IDeFiCredit {
    function calculateScore(address _user) external view returns (uint256);
}
