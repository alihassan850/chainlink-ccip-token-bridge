// SPDX-License-Identifier: MIT
pragma solidity ^0.8.24;

import {Test} from "forge-std/Test.sol";
import "../src/Assignment.sol";

contract AssignmentTest is Test {
    function testSendAndDeliver() public {
        MockRouter r=new MockRouter();MockToken t=new MockToken();CCIPTokenSender s=new CCIPTokenSender(r,address(this));s.setAllowed(123,true);
        address alice=makeAddr("alice");address recipient=makeAddr("recipient");t.transfer(alice,10 ether);vm.deal(alice,1 ether);
        vm.startPrank(alice);t.approve(address(s),10 ether);uint256 fee=s.quote(123,recipient,address(t),10 ether);vm.expectRevert();s.send(123,recipient,address(t),10 ether);bytes32 id=s.send{value:fee}(123,recipient,address(t),10 ether);vm.stopPrank();
        assertTrue(id!=bytes32(0));assertEq(t.balanceOf(alice),0);assertEq(t.balanceOf(recipient),0);r.deliver(id);assertEq(t.balanceOf(recipient),10 ether);vm.expectRevert();r.deliver(id);
    }
}
