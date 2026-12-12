----------------------------------------------------------------------------
--
--  AddSub24 in VHDL
--
--  This is an implementation of a 24 bits adder and subtractor in VHDL.  
--  It uses a dataflow type architectures.
--
--  Revision History:
--     16 Apr 98  Glen George       Initial revision.
--      7 Nov 99  Glen George       Updated formatting.
--      6 Nov 05  Glen George       Added timing architecture.
--      6 Nov 05  Glen George       Updated comments.
--      7 Dec 26  Chih-En Ko        Changed the design to adder/subtractor. 
--     10 Dec 26  Chih-En Ko        Changed the design to 24 bits.
--     11 Dec 26  Chih-En Ko        Updated comments. 
--
----------------------------------------------------------------------------

-- bring in the necessary packages
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

--
--  AddSub24 entity declaration
--

entity  AddSub24  is port (
    A         :  in   std_logic_vector(23 downto 0);    -- Addend / Minuend input
    B         :  in   std_logic_vector(23 downto 0);    -- Addend / Subtrahend input
    calc      :  in   std_logic_vector(1 downto 0);     -- Calculation mode input
    -- 00: C = A (Keep the same), 01: C = A + B (Addition), 10: C = A - B (Subtraction)
    C         :  out  std_logic_vector(23 downto 0)     -- Sum / Difference output
);
end  AddSub24;


--
--  AddSub24 architecture definitions
--

--  AddSub24 dataflow architecture

architecture  dataflow  of  AddSub24  is
    -- Singals for Full Adder / Subtractor Calculation
    signal  AddSub      :   std_logic                       := '0';
    signal  XOR1        :   std_logic_vector(23 downto 0)   := (others => '0');
    signal  XOR2        :   std_logic_vector(23 downto 0)   := (others => '0');
    signal  NAND2       :   std_logic_vector(23 downto 0)   := (others => '0');
    signal  NAND3       :   std_logic_vector(23 downto 0)   := (others => '0');
    signal  CarryBorrow :   std_logic_vector(24 downto 0)   := (others => '0');
begin

    AddSub          <=  calc(1);    -- Addition (0) or Subtraction (1)
    CarryBorrow(0)  <=  calc(1);    -- No carry (0) or No borrow (1) for the first bit

    -- Implementation of Full Adder / Subtractor in gate level
    Calculation: for i in 0 to 23 generate
        XOR1(i)    <=  (B(i) and not(AddSub)) or (not(B(i)) and AddSub);
        XOR2(i)    <=  (A(i) and not(XOR1(i))) or (not(A(i)) and XOR1(i));
        NAND2(i)   <=  not(A(i) and XOR1(i));
        NAND3(i)   <=  not(XOR2(i) and CarryBorrow(i));

        CarryBorrow(i+1)   <=  not(NAND2(i) and NAND3(i));
        C(i)    <=  A(i)    when (calc = "00") else
                    (XOR2(i) and not(CarryBorrow(i))) or (not(XOR2(i)) and CarryBorrow(i));
    end generate Calculation;
    
end dataflow;