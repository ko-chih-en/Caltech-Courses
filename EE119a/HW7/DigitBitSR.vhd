----------------------------------------------------------------------------
--
--  Digit Bits Shift Registers (DigitBitSR)
--
--  This is an implementation of the Shift Registers of Dividend, Divisor,
--  Quotient, and Remainder for Serial Divider in VHDL. It also outputs the
--  inputs for Full Adder / Subtractor and the DigitBit / HexDigit for XC95108.
--  It uses a multi-process type architecture.
--
--  Revision History:
--     20 Nov 26  Chih-En Ko        Initialization.
--     30 Nov 26  Chih-En Ko        Updated logic.
--      2 Dec 26  Chih-En Ko        Remapped keypad in natural order.
--      4 Dec 26  Chih-En Ko        Updated comments.
--
----------------------------------------------------------------------------


-- bring in the necessary packages
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

--
--  DigitBitSR entity declaration
--

entity DigitBitSR is port(
    Keypad          : in    std_logic_vector(3 downto 0);       -- Keypad input
    CLK             : in    std_logic;                          -- Clock input
    State           : in    std_logic_vector(2 downto 0);       -- State input
    Bits            : in    std_logic_vector(3 downto 0);       -- Bits input
    AddSub          : in    std_logic;                          -- Addition / Subtraction input 
                                                                -- (active low for Addition and active high for Subtraction)
    SumDiff         : in    std_logic;                          -- Sum / Difference input
                                                                -- (active high for Sum and active low for Difference)
    CarryBorrow     : in    std_logic;                          -- Carry Borrow input
                                                                -- (active high for Carry and active low for Borrow)
    Quotient        : in    std_logic;                          -- Quotient input
    AOut            : out   std_logic;                          -- A output
    BOut            : out   std_logic;                          -- B output
    AddSubOut       : out   std_logic;                          -- Addition / Subtraction output 
                                                                -- (active low for Addition and active high for Subtraction)
    CarryBorrowOut  : out   std_logic;                          -- Carry Borrow output
                                                                -- (active high for Carry and active low for Borrow)
    DecoderBits     : out   std_logic_vector(3 downto 0);       -- Decoder Bits output
    DecoderEn       : out   std_logic;                          -- Decoder Enable output
    HexDigit        : out   std_logic_vector(3 downto 0)        -- Hex Digit output
);
end DigitBitSR;

--
--  DigitBitSR multi_process architecture
--

architecture multi_process of DigitBitSR is
    signal  CurrentSR   :   std_logic_vector(64 downto 0)   := (others => '0');     -- Current Shift Register signal
    signal  NextSR      :   std_logic_vector(64 downto 0)   := (others => '0');     -- Next Shift Register signal
begin

    -- Shift Register Transistion
    transition: process (Keypad, State, Bits, AddSub, SumDiff, CarryBorrow, Quotient, CurrentSR)
    begin
        
        if (State = "001") then                             -- In ShiftDisplay State (Right shift)
            --  Right shift the last 64 bits by 4 bits
            NextSR(64)              <=  CurrentSR(64);      
            NextSR(63 downto 60)    <=  CurrentSR(3 downto 0);
            NextSR(59 downto 0)     <=  CurrentSR(63 downto 4);
        elsif (State = "010") then                          -- In KeyIn State
            --  Right shift the last 12 bits by 4 bits
            NextSR(64 downto 16)    <=  CurrentSR(64 downto 16);
            NextSR(15 downto 4)     <=  CurrentSR(11 downto 0);
            --  Key in the last 4 bits (with keypad remapping)
            NextSR(3)               <=  (not(Keypad(1)) and not(Keypad(0))) or
                                        (Keypad(3) and not(Keypad(1))) or
                                        (Keypad(3) and not(Keypad(0)));
            NextSR(2)               <=  (Keypad(3) and not(Keypad(1)) and not(Keypad(0))) or
                                        (Keypad(3) and Keypad(2) and not(Keypad(1))) or 
                                        (not(Keypad(3)) and Keypad(2) and Keypad(0)) or 
                                        (Keypad(2) and Keypad(1) and not(Keypad(0))) or
                                        (Keypad(3) and not(Keypad(2)) and Keypad(1) and Keypad(0));
            NextSR(1)               <=  (not(Keypad(3)) and not(Keypad(1))) or
                                        (Keypad(2) and not(Keypad(1)) and Keypad(0)) or 
                                        (not(Keypad(3)) and not(Keypad(2)) and Keypad(1) and not(Keypad(0))) or
                                        (Keypad(3) and Keypad(2) and Keypad(1) and not(Keypad(0))) or
                                        (Keypad(3) and not(Keypad(2)) and Keypad(1) and Keypad(0));
            NextSR(0)               <=  (not(Keypad(2)) and Keypad(0)) or
                                        (Keypad(2) and not(Keypad(0)));
        elsif (State = "011") then                          -- In Initialization State (Clear remainder)
            --  Left shift remainder by 1 bit and key in the LSB of remainder by 0
            NextSR(64 downto 49)    <=  CurrentSR(63 downto 48);
            NextSR(48)              <=  '0';
            NextSR(47 downto 0)     <=  CurrentSR(47 downto 0);
        elsif (State = "100") then                          -- In Run 1 (Left Shift Dividend, Plug in Dividend)
            -- Left shift dividend by 1 bit and key in the LSB of remainder by the MSB of dividend
            NextSR(64 downto 49)    <=  CurrentSR(63 downto 48);
            NextSR(48)              <=  CurrentSR(15);
            NextSR(47 downto 16)    <=  CurrentSR(47 downto 16);
            NextSR(15 downto 1)     <=  CurrentSR(14 downto 0);
            NextSR(0)               <=  CurrentSR(15);
        elsif (State = "101") then                          -- In Run 2 (Right Shift Devisor, Right Shift Remainder)
            -- Right shift divisor by 1 bit, right shift remainder by 1 bit, and key in the MSB of remainder by SumDiff
            NextSR(64)              <=  SumDiff;
            NextSR(63 downto 48)    <=  CurrentSR(64 downto 49);
            NextSR(47 downto 32)    <=  CurrentSR(47 downto 32);
            NextSR(30 downto 16)    <=  CurrentSR(31 downto 17);
            NextSR(31)              <=  CurrentSR(16);
            NextSR(15 downto 0)     <=  CurrentSR(15 downto 0);
        elsif (State = "110") then                          -- In Run 3 (Left Shift Quotient, Right Shift Remainder)
            -- Left shift quotient by 1 bit, right shift remainder by 1 bit, 
            -- key in the LSB of quotient by Quotient, and key in the MSB of remainder by SumDiff
            NextSR(64)              <=  SumDiff;
            NextSR(63 downto 48)    <=  CurrentSR(64 downto 49);
            NextSR(47 downto 33)    <=  CurrentSR(46 downto 32);
            NextSR(32)              <=  Quotient;
            NextSR(31 downto 0)     <=  CurrentSR(31 downto 0);
        elsif (State = "111") then                          -- In FixRem (Right Shift Devisor, Right Shift Remainder)
            -- Right shift divisor by 1 bit and right shift the last 16 bits of remainder by 1 bit
            NextSR(64)              <=  CurrentSR(64);
            NextSR(63)              <=  SumDiff;
            NextSR(62 downto 48)    <=  CurrentSR(63 downto 49);
            NextSR(47 downto 32)    <=  CurrentSR(47 downto 32);
            NextSR(31)              <=  CurrentSR(16);
            NextSR(30 downto 16)    <=  CurrentSR(31 downto 17);
            NextSR(15 downto 0)     <=  CurrentSR(15 downto 0);
        else                                                -- In ShiftHold
            NextSR                  <=  CurrentSR;              -- Shift register remains the same
        end if;


        if (std_match(State, "1--"))  then                  -- In Run 1, Run 2, Run 3, Fixrem State
            AOut    <=  CurrentSR(48);                          -- A is the LSB of remainder
        else                                                -- Otherwise
            AOut    <=  '0';                                    -- A is 0
        end if;

        if (std_match(State, "1-1")) then                   -- In Run 2, Fixrem State
            BOut    <=  CurrentSR(16);                          -- B is the LSB of divisor
        else                                                -- Otherwise
            BOut    <=  '0';                                    -- B is 0
        end if;

        if (std_match(State, "0--")) then                   -- In ShiftHold, ShiftDisplay, ShiftKeyIn, Initialization
            AddSubOut   <=  '1';                                -- AddSub is 1 (Subtraction)
        elsif (State = "100") then                          -- In Run 1
            AddSubOut   <=  CarryBorrow;                        -- AddSub is CarryBorrow
        elsif (std_match(State, "-11")) then                -- In Fixrem
            AddSubOut   <=  '0';                                -- AddSub is 0 (Addition)
        else                                                -- Otherwise
            AddSubOut   <=  AddSub;                             -- AddSub remains the same
        end if;

        if (std_match(State, "0--")) then                   -- In ShiftHold, ShiftDisplay, ShiftKeyIn, Initialization
            CarryBorrowOut  <=  '1';                            -- CarryBorrow is 1 (Not Borrow)
        else                                                -- Otherwise
            CarryBorrowOut  <=  CarryBorrow;                    -- CarryBorrow remains the same
        end if;

        -- The mapping form Bits to Decoder Bits
        DecoderBits(3)  <=  Bits(3);
        DecoderBits(2)  <=  not(Bits(3)) and Bits(2);
        DecoderBits(1)  <=  not(Bits(1));
        DecoderBits(0)  <=  not(Bits(0));

        if (State = "000") then         -- In ShiftHold
            DecoderEn   <=  '1';            -- Decoder enable is 1
        else                            -- Otherwise
            DecoderEn   <=  '0';            -- Decoder enable is 0
        end if;

        HexDigit    <=  CurrentSR(3 downto 0);  -- Hex Digit is the last 4 bits in the shift register
    end process transition;

    -- Current State Storage
    process (CLK)                       -- output changes on clock edges
    begin
        if  rising_edge(CLK)  then      -- look for rising clock edge
            CurrentSR   <= NextSR;      -- set CurrentSR on rising clock edge
        end if;
    end process;
end multi_process;