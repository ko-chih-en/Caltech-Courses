----------------------------------------------------------------------------
--
--  XC95108 in Serial Divider (XC95108)
--
--  This is an implementation of the XC95108 for Serial Divider in VHDL.
--  It uses a structural type architecture.
--
--  Revision History:
--     20 Nov 26  Chih-En Ko        Initialization.
--     30 Nov 26  Chih-En Ko        Updated the logic.
--      4 Dec 26  Chih-En Ko        Updated comments.
--
----------------------------------------------------------------------------


-- bring in the necessary packages
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

--
--  XC95108 entity declaration
--

entity XC95108 is port(
    Divisor     : in    std_logic;                      -- Divisor input (in divisor mode or dividend mode)
    nCalculate  : in    std_logic;                      -- Calculate input (active low for calculation)
    Keypad      : in    std_logic_vector(3 downto 0);   -- Keypad input
    KeypadRdy   : in    std_logic;                      -- Keypad Ready input (the keypad is pressed)
    CLK         : in    std_logic;                      -- Clock input
    DecoderBits : out   std_logic_vector(3 downto 0);   -- Decoder Bits output
    DecoderEn   : out   std_logic;                      -- Decoder Enable output
    HexDigit    : out   std_logic_vector(3 downto 0)    -- Hex Digit output
);
end XC95108;

--
--  XC95108 structural architecture
--

architecture Structural of XC95108 is
    component FSM port(
        KeypadRdy       : in      std_logic;                        -- Keypad Ready input (the keypad is pressed)
        Divisor         : in      std_logic;                        -- Divisor input (in divisor mode or dividend mode)
        nCalculate      : in      std_logic;                        -- Calculate input (active low for calculation)
        CarryBorrow     : in      std_logic;                        -- Carry Borrow input
                                                                    -- (active high for Carry and active low for Borrow)
        CLK             : in      std_logic;                        -- Clock input
        StateOut        : out     std_logic_vector(2 downto 0);     -- State output
        BitsOut         : out     std_logic_vector(3 downto 0)      -- Bits output
    );
    end component;
    
    component DigitBitSR port(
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
    end component;

    component FullAddSub port (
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
    end component;

    signal  State           :   std_logic_vector(2 downto 0);       -- State signal (from FSM to DigitBitSR)
    signal  Bits            :   std_logic_vector(3 downto 0);       -- Bits signal (from FSM to DigitBitSR)
    signal  A               :   std_logic;                          -- A signal (from DigitBitSR to FullAddSub)
    signal  B               :   std_logic;                          -- B signal (from DigitBitSR to FullAddSub)
    signal  AddSub1         :   std_logic;                          -- AddSub signal (from FullAddSub to DigitBitSR)
    signal  AddSub2         :   std_logic;                          -- AddSub signal (from DigitBitSR to FullAddSub)
    signal  SumDiff         :   std_logic;                          -- SumDiff signal (from FullAddSub to DigitBitSR)
    signal  CarryBorrow1    :   std_logic;                          -- CarryBorrow signal (from FullAddSub to DigitBitSR)
    signal  CarryBorrow2    :   std_logic;                          -- CarryBorrow signal (from DigitBitSR to FullAddSub)
    signal  Quotient        :   std_logic;                          -- Quotient signal (from FullAddSub to DigitBitSR)

begin

    -- 1st Block: FSM mapping to inputs, outputs, or signals in XC95108
    BLK_1: FSM 
        port map(
            KeypadRdy   =>  KeypadRdy,
            Divisor     =>  Divisor,
            nCalculate  =>  nCalculate,
            CarryBorrow =>  CarryBorrow1,
            CLK         =>  CLK,
            StateOut    =>  State,
            BitsOut     =>  Bits
        );

    -- 2nd Block: DigitBitSR mapping to inputs, outputs, or signals in XC95108
    BLK_2: DigitBitSR
        port map(
            Keypad          =>  Keypad,
            CLK             =>  CLK,
            State           =>  State,
            Bits            =>  Bits,
            AddSub          =>  AddSub1,
            SumDiff         =>  SumDiff,
            CarryBorrow     =>  CarryBorrow1,
            Quotient        =>  Quotient,
            AOut            =>  A,
            BOut            =>  B,
            AddSubOut       =>  AddSub2,
            CarryBorrowOut  =>  CarryBorrow2,
            DecoderBits     =>  DecoderBits,
            DecoderEn       =>  DecoderEn,
            HexDigit        =>  HexDigit
        );

    -- 3rd Block: FullAddSub mapping to inputs, outputs, or signals in XC95108
    BLK_3: FullAddSub
        port map(
            A               =>  A,
            B               =>  B,
            AddSub          =>  AddSub2,
            CarryBorrow     =>  CarryBorrow2,
            State           =>  State,
            CLK             =>  CLK,
            AddSubOut       =>  AddSub1,
            SumDiffOut      =>  SumDiff,
            QuotientOut     =>  Quotient,
            CarryBorrowOut  =>  CarryBorrow1
        );
end Structural;