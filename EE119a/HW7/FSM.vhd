----------------------------------------------------------------------------
--
--  RLL(2, 7) Encoding (FSM)
--
--  This is an implementation of the RLL(2, 7) Encoder in VHDL.
--  It uses a multi-process state machine.
--
--  Revision History:
--      13 Nov 26  Chih-En Ko        Initialization.
--
----------------------------------------------------------------------------


-- bring in the necessary packages
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

--
--  RLLEncoder entity declaration
--

entity FSM is port(
    KeypadRdy       : in      std_logic;                        -- bitstream data input
    Divisor         : in      std_logic;                        -- reset input
    nCalculate      : in      std_logic;                        -- reset input
    CarryBorrow     : in      std_logic;
    CLK             : in      std_logic;                        -- clock input
    StateOut        : out     std_logic_vector(2 downto 0);     -- State
    BitsOut         : out     std_logic_vector(3 downto 0)      -- Bits
);
end FSM;

--
--  RLLEncoder structural architecture
--

architecture multi_process of FSM is
    signal  CurrentState    :   std_logic_vector(2 downto 0)    := (others => '0');     -- ShiftHold, ShiftDisplay, KeyIn, Initialization, Run1, Run2, Run 3, Fixrem      
    signal  CurrentCycle    :   std_logic_vector(3 downto 0)    := (others => '0');     -- Counter for 16 clocks (Add/Sub for a bit)
    signal  CurrentBits     :   std_logic_vector(3 downto 0)    := (others => '0');     -- Counter for 16 clocks (Display or Add/Sub for 16 bits)
    signal  CurrentKeyIn    :   std_logic_vector(1 downto 0)    := (others => '0');
    signal  CurrentCalc     :   std_logic_vector(1 downto 0)    := (others => '0');


    signal  NextState       :   std_logic_vector(2 downto 0)    := (others => '0');     -- RLL encoder output
    signal  NextCycle       :   std_logic_vector(3 downto 0)    := (others => '0');     -- RLL encoder output
    signal  NextBits        :   std_logic_vector(3 downto 0)    := (others => '0');     -- RLL encoder output
    signal  NextKeyIn       :   std_logic_vector(1 downto 0)    := (others => '0');
    signal  NextCalc        :   std_logic_vector(1 downto 0)    := (others => '0');
begin
    
    -- Next State Decoder
    -- Idle: 
    transition:  process (KeypadRdy, Divisor, nCalculate, CarryBorrow, CurrentState, CurrentCycle, CurrentBits, CurrentKeyIn, CurrentCalc)
    begin
        
        if (CurrentState = "000")  then         -- In ShiftHold
            NextState   <=  "001";  
        elsif (CurrentState = "001")  then      -- In ShiftDisplay
            if  ((CurrentKeyIn = "01") and (Divisor = '0') and (CurrentBits = "1111"))  then
                NextState   <=  "010";              -- go to KeyIn (Dividend)
            elsif ((CurrentKeyIn = "01") and (Divisor = '1') and (CurrentBits = "0011")) then
                NextState   <=  "010";              -- go to KeyIn (Divisor)
            elsif ((CurrentCalc = "01") and (CurrentBits = "1111")) then
                NextState   <=  "011";              -- go to Initialization
            elsif ((Divisor = '0') and 
                ((CurrentBits = "1011") or (CurrentBits = "1100") 
                or (CurrentBits = "1101") or (CurrentBits = "1110"))) then     -- show quotient
                NextState   <=  "001";              -- go to ShiftDisplay
            elsif ((Divisor = '1') and
                ((CurrentBits = "0111") or (CurrentBits = "1000") 
                or (CurrentBits = "1001") or (CurrentBits = "1010"))) then     -- show remainder
                NextState   <=  "001";              -- go to ShiftDisplay
            else
                NextState   <=  "000";              -- go to ShiftHold
            end if;
        elsif (CurrentState = "010") then       -- In ShiftKeyIn
            NextState   <=  "000";                  -- go to ShiftHold
        elsif (CurrentState = "011") then       -- In Initialization
            if (CurrentCycle = "1111") then         -- if finish
                NextState    <=  "100";                 -- go to Run 1
            else                                    -- if not  
                NextState    <=  CurrentState;          -- remain the same (go to Initialization)
            end if;
        elsif (CurrentState = "100") then       -- In Run 1
                NextState    <=  "101";             -- go to Run 2
        elsif (CurrentState = "101") then       -- In Run 2
            if (CurrentCycle = "1111") then         -- if finish
                NextState    <=  "110";                 -- go to Run 3
            else                                    -- if not  
                NextState    <=  CurrentState;          -- remain the same (go to Run 2)
            end if;
        elsif (CurrentState = "110") then       -- In Run 3
            if (CurrentBits = "1111") then          -- if finish
                if (CarryBorrow = '0') then             -- if CarryBorrow is 0
                    NextState    <=  "111";                 -- go to FixRem
                else                                    -- if not  
                    NextState    <=  "000";                 -- go to ShiftHold
                end if;
            else                                    -- if not  
                NextState    <=  "100";                 -- go to Run 1
            end if;
        else                                    -- In FixRem
            if (CurrentCycle = "1111") then     -- if finish
                NextState    <=  "000";             -- go to ShiftHold
            else                                -- if not  
                NextState    <=  CurrentState;      -- remain the same (go to FixRem)
            end if;
        end if;
        
        if ((CurrentState = "011") or (CurrentState = "101") 
            or (CurrentState = "111")) then                             -- In Initialization, Run 2, FixRem
            NextCycle   <=  std_logic_vector(unsigned(CurrentCycle) + 1);   -- Cycle += 1
        else                                                            -- In KeyIn, Run 1, Run 3, ShiftHold, ShiftDisplay
            NextCycle   <=  CurrentCycle;                                   -- Cycle remains the same
        end if;

        if ((CurrentState = "001") or (CurrentState = "110")) then      -- In ShiftDisplay, Run 2
            NextBits    <=  std_logic_vector(unsigned(CurrentBits) + 1);    -- Bits += 1
        else                                                            -- In Initialization, KeyIn, ShiftHold, Run 1, Run 3, FixRem
            NextBits    <=  CurrentBits;                                    -- Bits remains the same
        end if;

        if ((CurrentKeyIn = "00") and (std_match(CurrentState, "00-")) and (KeypadRdy = '1')) then
            NextKeyIn   <=  "01";
        elsif ((CurrentKeyIn = "01") and (CurrentState = "001") and (Divisor = '0') and (CurrentBits = "1111")) then
            NextKeyIn   <=  "10";
        elsif ((CurrentKeyIn = "01") and (CurrentState = "001") and (Divisor = '1') and (CurrentBits = "0011")) then
            NextKeyIn   <=  "10";
        elsif (KeypadRdy = '0') then
            NextKeyIn   <=  "00";
        else
            NextKeyIn   <=  CurrentKeyIn;
        end if;

        if ((CurrentCalc = "00") and (std_match(CurrentState, "00-")) and (nCalculate = '1')) then
            NextCalc    <=  "01";
        elsif ((CurrentCalc = "01") and (CurrentState = "001") and (CurrentBits = "1111")) then
            NextCalc    <=  "10";
        elsif (nCalculate = '0') then
            NextCalc    <=  "00";
        else
            NextCalc    <=  CurrentCalc;
        end if;

        StateOut        <=  CurrentState;   -- set CurrentWork on rising clock edge
        BitsOut         <=  CurrentBits;   -- set CurrentWork on rising clock edge

    end process transition;

    -- Current State Storage
    process (CLK)                       -- output changes on clock edges
    begin
        if  rising_edge(CLK)  then      -- look for rising clock edge
            CurrentState    <=  NextState;  -- set CurrentState on rising clock edge
            CurrentCycle    <=  NextCycle;  -- set CurrentCycle on rising clock edge
            CurrentBits     <=  NextBits;   -- set CurrentBits on rising clock edge
            CurrentKeyIn    <=  NextKeyIn;  -- set CurrentKeyIn on rising clock edge
            CurrentCalc     <=  NextCalc;   -- set CurrentCalc on rising clock edge
        end if;
    end process;
end multi_process;