----------------------------------------------------------------------------
--
--  Full Adder in VHDL
--
--  This is an implementation of a full adder in VHDL.  It uses a dataflow
--  type architectures.  Timing information is for example purposes only, it
--  has no meaning for implementation.
--
--  Revision History:
--     16 Apr 98  Glen George       Initial revision.
--      7 Nov 99  Glen George       Updated formatting.
--      6 Nov 05  Glen George       Added timing architecture.
--      6 Nov 05  Glen George       Updated comments.
--      6 Nov 05  Chih-En Ko        
--
----------------------------------------------------------------------------

-- bring in the necessary packages
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

--
--  FullAdder entity declaration
--

entity  FullAddSub  is port (
    A               :  in   std_logic;      --  addends
    B               :  in   std_logic;      --  addends
    AddSub          :  in   std_logic;      --  addition or subtraction
    CarryBorrow     :  in   std_logic;      --  addition or subtraction
    State           :  in   std_logic_vector(2 downto 0);
    CLK             :  in   std_logic;      --  clock input
    AddSubOut       :  out  std_logic;      --  addends
    SumDiffOut      :  out  std_logic;      --  addends
    QuotientOut     :  out  std_logic;      -- quotient
    CarryBorrowOut  :  out  std_logic       --  carry in input
);
end  FullAddSub;


--
--  FullAddSub architecture definitions
--

--  FullAddSub multi_process architecture

architecture  multi_process  of  FullAddSub  is
    signal  XOR1                :   std_logic   :=  '0';
    signal  XOR2                :   std_logic   :=  '0';
    signal  NAND2               :   std_logic   :=  '0';
    signal  NAND3               :   std_logic   :=  '0';
    signal  NextCarryBorrow     :   std_logic   :=  '0';
begin

    transition: process (A, B, AddSub, State, XOR1, XOR2, NAND2, NAND3, CarryBorrow, NextCarryBorrow)
    begin
        XOR1            <=  (B and not(AddSub)) or (not(B) and AddSub);
        XOR2            <=  (A and not(XOR1)) or (not(A) and XOR1);
        NAND2           <=  not(A and XOR1);
        NAND3           <=  not(XOR2 and CarryBorrow);
        
        if (std_match(State, "0--")) then           -- In ShiftHold, ShiftDisplay, ShiftKeyIn, Initialization
            NextCarryBorrow <=  '1';
        elsif (std_match(State, "-00")) then        -- In Run 1
            NextCarryBorrow <=  CarryBorrow;
        else
            NextCarryBorrow <=  not(NAND2 and NAND3);
        end if;

        SumDiffOut      <=  (XOR2 and not(CarryBorrow)) or (not(XOR2) and CarryBorrow);
        QuotientOut     <=  NextCarryBorrow;
    end process transition;

    -- Current State Storage
    process (CLK)                       -- output changes on clock edges
    begin
        if  rising_edge(CLK)  then      -- look for rising clock edge
            CarryBorrowOut  <=  NextCarryBorrow;        -- set CurrentSR on rising clock edge
            AddSubOut       <=  AddSub;                 -- set CurrentSR on rising clock edge
        end if;
    end process;
end multi_process;