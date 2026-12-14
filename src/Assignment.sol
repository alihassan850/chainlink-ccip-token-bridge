// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {IERC20} from "@openzeppelin/contracts/token/ERC20/IERC20.sol";
import {SafeERC20} from "@openzeppelin/contracts/token/ERC20/utils/SafeERC20.sol";
import {ERC20} from "@openzeppelin/contracts/token/ERC20/ERC20.sol";
import {Ownable} from "@openzeppelin/contracts/access/Ownable.sol";
import {ReentrancyGuard} from "@openzeppelin/contracts/utils/ReentrancyGuard.sol";
// ABI-compatible subset of the CCIP EVM router (native fee, token-only messages).
library CCIPClient {
    struct EVMTokenAmount {address token;uint256 amount;}
    struct EVM2AnyMessage {bytes receiver;bytes data;EVMTokenAmount[] tokenAmounts;address feeToken;bytes extraArgs;}
}
interface ICCIPRouter {
    function isChainSupported(uint64 chainSelector) external view returns(bool);
    function getFee(uint64 chainSelector,CCIPClient.EVM2AnyMessage memory message) external view returns(uint256);
    function ccipSend(uint64 chainSelector,CCIPClient.EVM2AnyMessage calldata message) external payable returns(bytes32);
}
contract CCIPTokenSender is Ownable,ReentrancyGuard {
    using SafeERC20 for IERC20;
    ICCIPRouter public immutable router;
    mapping(uint64=>bool) public allowed;
    event TokensSent(bytes32 indexed messageId,uint64 indexed destination,address indexed recipient,address token,uint256 amount,uint256 fee);
    constructor(ICCIPRouter r,address admin) Ownable(admin){require(address(r).code.length>0,"bad router");router=r;}
    function setAllowed(uint64 selector,bool yes) external onlyOwner {allowed[selector]=yes;}
    function buildMessage(address recipient,address token,uint256 amount) public pure returns(CCIPClient.EVM2AnyMessage memory m){
        require(recipient!=address(0)&&token!=address(0)&&amount>0,"invalid transfer");
        CCIPClient.EVMTokenAmount[] memory tokens=new CCIPClient.EVMTokenAmount[](1);tokens[0]=CCIPClient.EVMTokenAmount(token,amount);
        // GenericExtraArgsV2: zero destination callback gas for token-only transfer to an EOA.
        m=CCIPClient.EVM2AnyMessage(abi.encode(recipient),bytes(""),tokens,address(0),abi.encodeWithSelector(bytes4(0x181dcf10),uint256(0),true));
    }
    function quote(uint64 selector,address recipient,address token,uint256 amount) external view returns(uint256){require(allowed[selector]&&router.isChainSupported(selector),"unsupported route");return router.getFee(selector,buildMessage(recipient,token,amount));}
    function send(uint64 selector,address recipient,address token,uint256 amount) external payable nonReentrant returns(bytes32 id){
        require(allowed[selector]&&router.isChainSupported(selector),"unsupported route");CCIPClient.EVM2AnyMessage memory m=buildMessage(recipient,token,amount);uint256 fee=router.getFee(selector,m);require(msg.value==fee,"send exact fee");
        IERC20 t=IERC20(token);uint256 beforeBalance=t.balanceOf(address(this));t.safeTransferFrom(msg.sender,address(this),amount);require(t.balanceOf(address(this))-beforeBalance==amount,"unsupported token");t.forceApprove(address(router),amount);id=router.ccipSend{value:fee}(selector,m);t.forceApprove(address(router),0);require(t.balanceOf(address(this))==beforeBalance,"router did not pull tokens");emit TokensSent(id,selector,recipient,token,amount,fee);
    }
}
contract MockToken is ERC20 {constructor() ERC20("CCIP Local Mock","MOCK"){_mint(msg.sender,1_000_000 ether);}}
// Same-chain simulation only: records message, escrows source tokens and releases them to recipient on deliver.
contract MockRouter is ICCIPRouter {
    using SafeERC20 for IERC20;
    uint256 public constant FEE=0.001 ether;uint256 public nonce;
    struct Pending {address recipient;address token;uint256 amount;bool delivered;}
    mapping(bytes32=>Pending) public pending;
    function isChainSupported(uint64 selector) external pure returns(bool){return selector==123;}
    function getFee(uint64 selector,CCIPClient.EVM2AnyMessage memory) external pure returns(uint256){require(selector==123);return FEE;}
    function ccipSend(uint64 selector,CCIPClient.EVM2AnyMessage calldata m) external payable returns(bytes32 id){require(selector==123&&msg.value==FEE);CCIPClient.EVMTokenAmount calldata t=m.tokenAmounts[0];IERC20(t.token).safeTransferFrom(msg.sender,address(this),t.amount);id=keccak256(abi.encode(++nonce,msg.sender));pending[id]=Pending(abi.decode(m.receiver,(address)),t.token,t.amount,false);}
    function deliver(bytes32 id) external {Pending storage p=pending[id];require(p.recipient!=address(0)&&!p.delivered,"invalid message");p.delivered=true;IERC20(p.token).safeTransfer(p.recipient,p.amount);}
}
