----------------------------------------------------------------------------
--
--  RLL(2, 7) Encoding (RLLEncoder)
--
--  This is an implementation of the RLL(2, 7) Encoder in VHDL.
--  It uses a multi-process state machine.
--
--  Revision History:
--      13 Nov 26  Chih-En Ko        Initialization.
--      30 Nov 26  Chih-En Ko        Write basic logic for DigitBitSR.
--      2  Dec 26  Chih-En Ko        Remap in natural order.
--
----------------------------------------------------------------------------


-- bring in the necessary packages
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

--
--  RLLEncoder entity declaration
--

entity DigitBitSR is port(
    Keypad          : in    std_logic_vector(3 downto 0);
    CLK             : in    std_logic;
    State           : in    std_logic_vector(2 downto 0);
    Bits            : in    std_logic_vector(3 downto 0);
    AddSub          : in    std_logic;
    SumDiff         : in    std_logic;
    CarryBorrow     : in    std_logic;
    AOut            : out   std_logic;
    BOut            : out   std_logic;
    AddSubOut       : out   std_logic;
    CarryBorrowOut  : out   std_logic;
    DecoderBits     : out   std_logic_vector(3 downto 0); 
    DecoderEn       : out   std_logic;
    HexDigit        : out   std_logic_vector(3 downto 0)
);
end DigitBitSR;

--
--  RLLEncoder structural architecture
--

architecture multi_process of DigitBitSR is
    signal  CurrentSR   :   std_logic_vector(64 downto 0)   := (others => '0');
    signal  NextSR      :   std_logic_vector(64 downto 0)   := (others => '0');
begin

    -- Next State Decoder
    transition: process (Keypad, State, Bits, AddSub, SumDiff, CarryBorrow, CurrentSR)
    begin
        
        if (State = "001") then                             -- In ShiftDisplay
            NextSR(64)              <=  CurrentSR(64);
            NextSR(63 downto 60)    <=  CurrentSR(3 downto 0);
            NextSR(59 downto 0)     <=  CurrentSR(63 downto 4);
        elsif (State = "010") then                          -- In KeyIn
            NextSR(64 downto 16)    <=  CurrentSR(64 downto 16);
            NextSR(15 downto 4)     <=  CurrentSR(11 downto 0);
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
        elsif (State = "011") then                          -- In Initialization (Clear Remainder)
            NextSR(64 downto 49)    <=  CurrentSR(63 downto 48);
            NextSR(48)              <=  '0';
            NextSR(47 downto 0)     <=  CurrentSR(47 downto 0);
        elsif (State = "100") then                          -- In Run 1 (Left Shift Dividend, Plug in Dividend)
            NextSR(64 downto 49)    <=  CurrentSR(63 downto 48);
            NextSR(48)              <=  CurrentSR(15);
            NextSR(47 downto 16)    <=  CurrentSR(47 downto 16);
            NextSR(15 downto 1)     <=  CurrentSR(14 downto 0);
            NextSR(0)               <=  CurrentSR(15);
        elsif (State = "101") then                          -- In Run 2 (Right Shift Devisor, Right Shift Remainder)
            NextSR(64)              <=  SumDiff;
            NextSR(63 downto 48)    <=  CurrentSR(64 downto 49);
            NextSR(47 downto 32)    <=  CurrentSR(47 downto 32);
            NextSR(30 downto 16)    <=  CurrentSR(31 downto 17);
            NextSR(31)              <=  CurrentSR(16);
            NextSR(15 downto 0)     <=  CurrentSR(15 downto 0);
        elsif (State = "110") then                          -- In Run 3 (Left Shift Quotient, Right Shift Remainder)
            NextSR(64)              <=  SumDiff;
            NextSR(63 downto 48)    <=  CurrentSR(64 downto 49);
            NextSR(47 downto 33)    <=  CurrentSR(46 downto 32);
            NextSR(32)              <=  CarryBorrow;
            NextSR(31 downto 0)     <=  CurrentSR(31 downto 0);
        elsif (State = "111") then                          -- In FixRem (Right Shift Devisor, Right Shift Remainder)
            NextSR(64)              <=  CurrentSR(64);
            NextSR(63)              <=  SumDiff;
            NextSR(62 downto 48)    <=  CurrentSR(63 downto 49);
            NextSR(47 downto 32)    <=  CurrentSR(47 downto 32);
            NextSR(31)              <=  CurrentSR(16);
            NextSR(30 downto 16)    <=  CurrentSR(31 downto 17);
            NextSR(15 downto 0)     <=  CurrentSR(15 downto 0);
        else                                                -- In ShiftHold
            NextSR                  <=  CurrentSR;
        end if;


        if (std_match(State, "1--"))  then
            AOut    <=  CurrentSR(48);
        else
            AOut    <=  '0';
        end if;

        if (std_match(State, "1-1")) then
            BOut    <=  CurrentSR(16);
        else
            BOut    <=  '0';
        end if;

        if (std_match(State, "0--")) then
            AddSubOut   <=  '1';
        elsif (std_match(State, "111")) then
            AddSubOut   <=  '0';
        elsif (State = "100") then
            AddSubOut   <=  CarryBorrow;
        else
            AddSubOut   <=  AddSub;
        end if;

        if (std_match(State, "0--")) then
            CarryBorrowOut  <=  '1';
        else
            CarryBorrowOut  <=  CarryBorrow;
        end if;

        DecoderBits(3)  <=  Bits(3);
        DecoderBits(2)  <=  not(Bits(3)) and Bits(2);
        DecoderBits(1)  <=  not(Bits(1));
        DecoderBits(0)  <=  not(Bits(0));

        if (State = "000") then
            DecoderEn   <=  '1';
        else
            DecoderEn   <=  '0';
        end if;

        HexDigit    <=  CurrentSR(3 downto 0);
    end process transition;

    -- Current State Storage
    process (CLK)                       -- output changes on clock edges
    begin
        if  rising_edge(CLK)  then      -- look for rising clock edge
            CurrentSR   <= NextSR;      -- set CurrentSR on rising clock edge
        end if;
    end process;
end multi_process;