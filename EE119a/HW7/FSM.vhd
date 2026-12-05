----------------------------------------------------------------------------
--
--  Controller Finite State Machine for Serial Divider (FSM)
--
--  This is an implementation of the Controller Finite State Machine for 
--  Serial Divider in VHDL.
--  It uses a multi-process tr=ype architecture.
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
--  FSM entity declaration
--

entity FSM is port(
    KeypadRdy       : in      std_logic;                        -- Keypad Ready input (the keypad is pressed)
    Divisor         : in      std_logic;                        -- Divisor input (in divisor mode or dividend mode)
    nCalculate      : in      std_logic;                        -- Calculate input (active low for calculation)
    CarryBorrow     : in      std_logic;                        -- Carry Borrow input
                                                                -- (active high for Carry and active low for Borrow)
    CLK             : in      std_logic;                        -- Clock input
    StateOut        : out     std_logic_vector(2 downto 0);     -- State output
    BitsOut         : out     std_logic_vector(3 downto 0)      -- Bits output
);
end FSM;

--
--  FSM multi_process architecture
--

architecture multi_process of FSM is
    signal  CurrentState    :   std_logic_vector(2 downto 0)    := (others => '0');     -- Current State signal
    -- 8 States in total:
    -- ShiftHold (000), ShiftDisplay (001), KeyIn (010), Initialization (011), 
    -- Run 1 (100), Run 2 (101), Run 3 (110), Fixrem (111)    
    signal  CurrentCycle    :   std_logic_vector(3 downto 0)    := (others => '0');     -- Current Cycle signal
    -- Counter for:
    -- Initialization (runs 16 times for initialization)
    -- Run 2 (runs 16 times for first 16 bits addition or subtraction)
    -- Fixrem (runs 16 times for first 16 bits addition or subtraction)
    signal  CurrentBits     :   std_logic_vector(3 downto 0)    := (others => '0');     -- Current Bits signal
    -- Counter for:
    -- ShiftHold/ShiftDisplay (run 16 times for shifting the bits in SR)
    -- Run3 (runs 16 times for 16 different dividends for serial divisionc calculation)
    signal  CurrentKeyIn    :   std_logic_vector(1 downto 0)    := (others => '0');     -- Current Key in signal
    -- No Key (00), Have Key but have not be keyed in (01), Keyed in but Keyin is still pressed (10)
    signal  CurrentCalc     :   std_logic_vector(1 downto 0)    := (others => '0');     -- Current Calculate signal
    -- No Calculation (00), In Calculation but nCalculate is still pressed (01), Can do Calculation (10)


    signal  NextState       :   std_logic_vector(2 downto 0)    := (others => '0');     -- Next State signal
    signal  NextCycle       :   std_logic_vector(3 downto 0)    := (others => '0');     -- Next Cycle signal
    signal  NextBits        :   std_logic_vector(3 downto 0)    := (others => '0');     -- Next Bits signal
    signal  NextKeyIn       :   std_logic_vector(1 downto 0)    := (others => '0');     -- Next Key in signal
    signal  NextCalc        :   std_logic_vector(1 downto 0)    := (others => '0');     -- Next Calculate signal
begin
    
    -- Next State Trasition 
    transition:  process (KeypadRdy, Divisor, nCalculate, CarryBorrow, CurrentState, CurrentCycle, CurrentBits, CurrentKeyIn, CurrentCalc)
    begin
        
        if (CurrentState = "000")  then         -- In ShiftHold State
            NextState   <=  "001";                  -- go to ShiftDisplay
        elsif (CurrentState = "001")  then      -- In ShiftDisplay State
            if  ((CurrentKeyIn = "01") and (Divisor = '0') and (CurrentBits = "1111"))  then
                -- if have key and in dividend mode and the last four bits of SR are going to be the last four bits of dividned
                NextState   <=  "010";              -- go to KeyIn
            elsif ((CurrentKeyIn = "01") and (Divisor = '1') and (CurrentBits = "0011")) then
                -- if have key and in divisor mode and the last four bits of SR are going to be the last four bits of diviosr
                NextState   <=  "010";              -- go to KeyIn
            elsif ((CurrentCalc = "10") and (CurrentBits = "1111")) then
                -- if can do calculation and in divisor mode and the last four bits of SR are going to be the last four bits of diviosr
                NextState   <=  "011";              -- go to Initialization
            elsif ((Divisor = '0') and 
                ((CurrentBits = "1011") or (CurrentBits = "1100") or (CurrentBits = "1101") or (CurrentBits = "1110"))) then
                -- if showing quotient but the last four bits of SR are going to be the remainder (do not ShiftHold)
                NextState   <=  "001";              -- go to ShiftDisplay
            elsif ((Divisor = '1') and
                ((CurrentBits = "0111") or (CurrentBits = "1000") or (CurrentBits = "1001") or (CurrentBits = "1010"))) then 
                -- if showing remainder but the last four bits of SR are going to be the quotient (do not ShiftHold)
                NextState   <=  "001";              -- go to ShiftDisplay
            else
                NextState   <=  "000";              -- go to ShiftHold
            end if;
        elsif (CurrentState = "010") then       -- In ShiftKeyIn State
            NextState   <=  "000";                  -- go to ShiftHold
        elsif (CurrentState = "011") then       -- In Initialization State
            if (CurrentCycle = "1111") then         -- if finish initialization
                NextState    <=  "100";                 -- go to Run 1
            else                                    -- if not  
                NextState    <=  CurrentState;          -- remain the same (go to Initialization)
            end if;
        elsif (CurrentState = "100") then       -- In Run 1 State
                NextState    <=  "101";             -- go to Run 2
        elsif (CurrentState = "101") then       -- In Run 2 State
            if (CurrentCycle = "1111") then         -- if finish Run2
                NextState    <=  "110";                 -- go to Run 3
            else                                    -- if not  
                NextState    <=  CurrentState;          -- remain the same (go to Run 2)
            end if;
        elsif (CurrentState = "110") then       -- In Run 3 State 
            if (CurrentBits = "1111") then          -- if finish divison
                if (CarryBorrow = '0') then             -- if Carry is 0 or Borrow is 1
                    NextState    <=  "111";                 -- go to FixRem
                else                                    -- if not  
                    NextState    <=  "000";                 -- go to ShiftHold
                end if;
            else                                    -- if not  
                NextState    <=  "100";                 -- go to Run 1
            end if;
        else                                    -- In FixRem State
            if (CurrentCycle = "1111") then         -- if finish remainder calculation
                NextState    <=  "000";                 -- go to ShiftHold
            else                                    -- if not  
                NextState    <=  CurrentState;          -- remain the same (go to FixRem)
            end if;
        end if;
        
        if ((CurrentState = "011") or (CurrentState = "101") or (CurrentState = "111")) then
                                                                        -- In Initialization, Run 2, FixRem
            NextCycle   <=  std_logic_vector(unsigned(CurrentCycle) + 1);   -- Cycle += 1
        else                                                            -- In KeyIn, Run 1, Run 3, ShiftHold, ShiftDisplay
            NextCycle   <=  CurrentCycle;                                   -- Cycle remains the same
        end if;

        if ((CurrentState = "001") or (CurrentState = "110")) then      -- In ShiftDisplay, Run 3
            NextBits    <=  std_logic_vector(unsigned(CurrentBits) + 1);    -- Bits += 1
        else                                                            -- In Initialization, KeyIn, ShiftHold, Run 1, Run 2, FixRem
            NextBits    <=  CurrentBits;                                    -- Bits remains the same
        end if;

        if ((CurrentKeyIn = "00") and (std_match(CurrentState, "00-")) and (KeypadRdy = '1')) then
            -- if (1) CurrentKeyIn is 00 and (2) ShiftHold / ShiftDisplay and (3) Have key
            NextKeyIn   <=  "01";               -- go to 01 (Have Key but have not be keyed in)
        elsif ((CurrentKeyIn = "01") and (CurrentState = "001") and (Divisor = '0') and (CurrentBits = "1111")) then
            -- if (1) CurrentKeyIn is 01 and (2) In ShiftDisplay state and
            -- (3) In dividend mode and (4) The last four bits of SR are going to be the last four bits of dividend
            NextKeyIn   <=  "10";               -- go to 10 (Keyed in but Keyin is still pressed)
        elsif ((CurrentKeyIn = "01") and (CurrentState = "001") and (Divisor = '1') and (CurrentBits = "0011")) then
            -- if (1) CurrentKeyIn is 01 and (2) In ShiftDisplay state and
            -- (3) In divisor mode and (4) The last four bits of SR are going to be the last four bits of diviosr
            NextKeyIn   <=  "10";               -- go to 10 (Keyed in but Keyin is still pressed)
        elsif (KeypadRdy = '0') then        -- if no key
            NextKeyIn   <=  "00";               -- go to 00 (No Key)
        else
            NextKeyIn   <=  CurrentKeyIn;       -- remain the same
        end if;

        if ((CurrentCalc = "00") and (std_match(CurrentState, "00-")) and (nCalculate = '0')) then
            -- if (1) CurrentCalc is 00 and (2) ShiftHold / ShiftDisplay and (3) In Calculation
            NextCalc    <=  "01";                -- go to 01 (In Calculation but nCalculate is still pressed)
        elsif ((CurrentCalc = "01") and (nCalculate = '1')) then
            -- if (1) CurrentCalc is 01 and (2) Not in Calculation
            NextCalc    <=  "10";               -- go to 10 (Can do Calculation)
        elsif ((CurrentCalc = "10") and (CurrentState = "001") and (CurrentBits = "1111")) then
            -- if CurrentCalc is 10
            NextCalc    <=  "00";               -- go to 00 (No Calculation)
        else
            NextCalc    <=  CurrentCalc;        -- remain the same
        end if;

        StateOut        <=  CurrentState;   -- set State output
        BitsOut         <=  CurrentBits;    -- set Bits output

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