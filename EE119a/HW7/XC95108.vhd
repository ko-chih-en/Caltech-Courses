----------------------------------------------------------------------------
--
--  XC9572 in PWM Audio Player (XC9572)
--
--  This is an implementation of a PWM Audio Player in VHDL.
--  It uses a structural type architecture.
--
--  Revision History:
--      6 Nov 26  Chih-En Ko        Initialization.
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
    Divisor     : in    std_logic;  
    nCalculate  : in    std_logic;
    Keypad      : in    std_logic_vector(3 downto 0);
    KeypadRdy   : in    std_logic;
    CLK         : in    std_logic;
    DecoderBits : out   std_logic_vector(3 downto 0); 
    DecoderEn   : out   std_logic;
    HexDigit    : out   std_logic_vector(3 downto 0)
);
end XC95108;

--
--  XC95108 structural architecture
--

architecture Structural of XC95108 is
    component FSM port(
        KeypadRdy       : in      std_logic;                        -- bitstream data input
        Divisor         : in      std_logic;                        -- reset input
        nCalculate      : in      std_logic;                        -- reset input
        CarryBorrow     : in      std_logic;
        CLK             : in      std_logic;                        -- clock input
        StateOut        : out     std_logic_vector(2 downto 0);     -- State
        BitsOut         : out     std_logic_vector(3 downto 0)      -- Work
    );
    end component;
    
    component DigitBitSR port(
        Keypad          : in    std_logic_vector(3 downto 0);
        CLK             : in    std_logic;
        State           : in    std_logic_vector(2 downto 0);
        Bits            : in    std_logic_vector(3 downto 0);
        AddSub          : in    std_logic;
        SumDiff         : in    std_logic;
        CarryBorrow     : in    std_logic;
        Quotient        : in    std_logic;
        AOut            : out   std_logic;
        BOut            : out   std_logic;
        AddSubOut       : out   std_logic;
        CarryBorrowOut  : out   std_logic;
        DecoderBits     : out   std_logic_vector(3 downto 0); 
        DecoderEn       : out   std_logic;
        HexDigit        : out   std_logic_vector(3 downto 0)
    );
    end component;

    component FullAddSub port (
        A               :  in   std_logic;      --  addends
        B               :  in   std_logic;      --  addends
        AddSub          :  in   std_logic;      --  addition or subtraction
        CarryBorrow     :  in   std_logic;      --  addition or subtraction
        State           :  in   std_logic_vector(2 downto 0);
        CLK             :  in   std_logic;      --  clock input
        AddSubOut       :  out  std_logic;      --  addends
        SumDiffOut      :  out  std_logic;      --  addends
        QuotientOut     :  out  std_logic;
        CarryBorrowOut  :  out  std_logic       --  carry in input
    );
    end component;

    signal  State           :   std_logic_vector(2 downto 0);
    signal  Bits            :   std_logic_vector(3 downto 0);
    signal  A               :   std_logic;
    signal  B               :   std_logic;
    signal  AddSub1         :   std_logic;
    signal  AddSub2         :   std_logic;
    signal  SumDiff         :   std_logic;
    signal  CarryBorrow1    :   std_logic;
    signal  CarryBorrow2    :   std_logic;
    signal  Quotient        :   std_logic;

begin

    -- 1st Combinational Logic
    CL_1: FSM 
        port map(
            KeypadRdy   =>  KeypadRdy,
            Divisor     =>  Divisor,
            nCalculate  =>  nCalculate,
            CarryBorrow =>  CarryBorrow1,
            CLK         =>  CLK,
            StateOut    =>  State,
            BitsOut     =>  Bits
        );

    -- 2nd Combinational Logic
    CL_2: DigitBitSR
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

    -- 3rd Combinational Logic
    CL_3: FullAddSub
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