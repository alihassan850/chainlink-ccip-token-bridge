// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Script, console2} from "forge-std/Script.sol";
import "../src/Assignment.sol";
contract Deploy is Script {
    function run() external {
        vm.startBroadcast();
        ICCIPRouter r;
        uint64 selector;
        if(vm.envOr("LOCAL_MODE",true)){r=new MockRouter();MockToken t=new MockToken();console2.log("Mock token",address(t));selector=123;}
        else{r=ICCIPRouter(vm.envAddress("CCIP_ROUTER"));selector=uint64(vm.envUint("DEST_SELECTOR"));}
        CCIPTokenSender s=new CCIPTokenSender(r,vm.envAddress("ADMIN"));s.setAllowed(selector,true);console2.log("Sender",address(s));console2.log("Router",address(r));
        vm.stopBroadcast();
    }
}
