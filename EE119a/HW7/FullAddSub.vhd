----------------------------------------------------------------------------
--
--  Full Adder / Subtractor in VHDL
--
--  This is an implementation of a full adder and subtractor in VHDL.  
--  It uses a multi_process type architectures.
--
--  Revision History:
--     16 Apr 98  Glen George       Initial revision.
--      7 Nov 99  Glen George       Updated formatting.
--      6 Nov 05  Glen George       Added timing architecture.
--      6 Nov 05  Glen George       Updated comments.
--     20 Nov 26  Chih-En Ko        Changed it into Full Adder / Subtractor.
--      2 Dec 26  Chih-En Ko        Updated logic.
--
----------------------------------------------------------------------------

-- bring in the necessary packages
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

--
--  FullAddSub entity declaration
--

entity  FullAddSub  is port (
    A               :  in   std_logic;      --  Addend / Minuend input
    B               :  in   std_logic;      --  Addend / Subtrahend input
    AddSub          :  in   std_logic;      --  Addition / Subtraction input 
                                            -- (active low for Addition and active high for Subtraction)
    CarryBorrow     :  in   std_logic;      -- Carry Borrow input
                                            -- (active high for Carry and active low for Borrow)
    State           :  in   std_logic_vector(2 downto 0);   -- State input
    CLK             :  in   std_logic;      --  Clock input
    AddSubOut       :  out  std_logic;      --  Addition / Subtraction output 
                                            -- (active low for Addition and active high for Subtraction)
    SumDiffOut      :  out  std_logic;      -- Sum / Difference output
                                            -- (active high for Sum and active low for Difference)
    QuotientOut     :  out  std_logic;      -- Quotient output
    CarryBorrowOut  :  out  std_logic       -- Carry Borrow output
                                            -- (active high for Carry and active low for Borrow)
);
end  FullAddSub;

--
--  FullAddSub multi_process architecture
--

architecture  multi_process  of  FullAddSub  is
    signal  XOR1                :   std_logic   :=  '0';    -- singal for Full Adder / Subtractor Calculation
    signal  XOR2                :   std_logic   :=  '0';    -- singal for Full Adder / Subtractor Calculation
    signal  NAND2               :   std_logic   :=  '0';    -- singal for Full Adder / Subtractor Calculation
    signal  NAND3               :   std_logic   :=  '0';    -- singal for Full Adder / Subtractor Calculation
    signal  NextCarryBorrow     :   std_logic   :=  '0';    -- Next Carry Borrow signal
begin

    transition: process (A, B, AddSub, State, XOR1, XOR2, NAND2, NAND3, CarryBorrow, NextCarryBorrow)
    begin
        -- Gate level implementation for Full Adder / Subtractor Calculation
        XOR1            <=  (B and not(AddSub)) or (not(B) and AddSub);
        XOR2            <=  (A and not(XOR1)) or (not(A) and XOR1);
        NAND2           <=  not(A and XOR1);
        NAND3           <=  not(XOR2 and CarryBorrow);
        SumDiffOut      <=  (XOR2 and not(CarryBorrow)) or (not(XOR2) and CarryBorrow);
        
        if (std_match(State, "0--")) then           -- In ShiftHold, ShiftDisplay, ShiftKeyIn, Initialization
            NextCarryBorrow <=  '1';                    -- Carry Borrow is 1
        elsif (std_match(State, "-00")) then        -- In Run 1
            NextCarryBorrow <=  CarryBorrow;            -- Carry Borrow remains the same
        else                                        -- Othewise
            NextCarryBorrow <=  not(NAND2 and NAND3);   -- Carry Borrow is gained from Full Adder / Subtractor
        end if;
        
        QuotientOut     <=  NextCarryBorrow;        -- Immediately getting quotient from Carry Borrow
    end process transition;

    -- Current State Storage
    process (CLK)                       -- output changes on clock edges
    begin
        if  rising_edge(CLK)  then      -- look for rising clock edge
            CarryBorrowOut  <=  NextCarryBorrow;        -- set CarryBorrowOut on rising clock edge
            AddSubOut       <=  AddSub;                 -- set AddSubOut on rising clock edge
        end if;
    end process;
end multi_process;