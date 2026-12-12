----------------------------------------------------------------------------
--
--  CordicLayer in VHDL
--
--  This is an implementation of a single layer of cordic calculation in VHDL.
--   It uses a dataflow type architectures.
--
--  Revision History:
--      7 Dec 26  Chih-En Ko       Initialization.
--     10 Dec 26  Chih-En Ko       Changed the design to 24 bits.  
--     11 Dec 26  Chih-En Ko       Updated comments. 
--
----------------------------------------------------------------------------

-- bring in the necessary packages
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

--
--  CordicLayer entity declaration
--

entity  CordicLayer  is port (
    x         :  in   std_logic_vector(23 downto 0);    -- X input
    xshift    :  in   std_logic_vector(23 downto 0);    -- Shifted X input
    y         :  in   std_logic_vector(23 downto 0);    -- Y input
    yshift    :  in   std_logic_vector(23 downto 0);    -- Shifted Y input
    z         :  in   std_logic_vector(23 downto 0);    -- Z input
    const     :  in   std_logic_vector(23 downto 0);    -- Constant input
    m         :  in   std_logic_vector(1 downto 0);     -- M input (for calculation of X)
    -- 00: Linear , 01: Trigonometric, 10: Hyperbolic, 11: Remain the same
    din       :  in   std_logic;                        -- D input
    -- 1: Subtraction (previous Z > 0 in rotation mode or Y < 0 in vectoring mode)
    -- 0: Addition (previous Z < 0 in rotation mode or Y > 0 in vectoring mode)
    mode      :  in   std_logic;                        -- Mode input
    -- 1: Vectoring mode, 0: Rotation mode

    xout      :  out  std_logic_vector(23 downto 0);    -- X output
    yout      :  out  std_logic_vector(23 downto 0);    -- Y output
    zout      :  out  std_logic_vector(23 downto 0);    -- Z output
    dout      :  out  std_logic                         -- D output
    -- 1: Subtraction (current Z > 0 in rotation mode or Y < 0 in vectoring mode)
    -- 0: Addition (current Z < 0 in rotation mode or Y > 0 in vectoring mode)
);
end  CordicLayer;


--
--  CordicLayer architecture definitions
--

--  CordicLayer dataflow architecture

architecture  dataflow  of  CordicLayer  is
    component AddSub24 port (
        A         :  in   std_logic_vector(23 downto 0);    -- Addend / Minuend input
        B         :  in   std_logic_vector(23 downto 0);    -- Addend / Subtrahend input
        calc      :  in   std_logic_vector(1 downto 0);     -- Calculation mode input
        -- 00: C = A (Keep the same), 01: C = A + B (Addition), 10: C = A - B (Subtraction)
        C         :  out  std_logic_vector(23 downto 0)     -- Sum / Difference output
    );
    end component;

    -- Signals for CordicLayer calculation
    signal  x_calc_mode :   std_logic_vector(1 downto 0)    :=  "00";   -- Calculation mode for X
    signal  y_calc_mode :   std_logic_vector(1 downto 0)    :=  "00";   -- Calculation mode for Y
    signal  z_calc_mode :   std_logic_vector(1 downto 0)    :=  "00";   -- Calculation mode for Z

    signal  ynew        :   std_logic_vector(23 downto 0)   := (others => '0');     -- Y signal for determining D output
    signal  znew        :   std_logic_vector(23 downto 0)   := (others => '0');     -- Z signal for determining D output
begin

    -- Calculation mode for X
    x_calc_mode <=  "00" when ((m = "00") or (m = "11")) else   
                    -- X = X when m = "00" (Linear) or "11" (Remain the same)
                    "01" when (((m(0) = '1') and (din = '0')) or ((m(0) = '0') and (din = '1'))) else
                    -- X = X + delta when m = "01" (Trigonometric) and din = '0' (Addition) or
                    -- when m = "10" (Hyperbolic) and din = '1' (Subtraction)
                    "10";
                    -- X = X - delta when m = "01" (Trigonometric) and din = '1' (Subtraction) or
                    -- when m = "10" (Hyperbolic) and din = '0' (Addiion)

    -- Mapping for 24 bits calculation for X
    x_calc: AddSub24
        port map (
            A    => x,              -- Addend / Minuend is is X
            B    => yshift,         -- Addend / Subtrahend is Shifted Y
            calc => x_calc_mode,    -- Calculation mode for X
            C    => xout            -- Sum / Difference is X output
        );

    -- Calculation mode for Y
    y_calc_mode <=  "00" when (m = "11") else   -- Y = Y when "11" (Remain the same)
                    "01" when (din = '1') else  -- Y = Y + delta when din = '1' (Subtraction)
                    "10";                       -- Y = Y - delta when din = '0' (Addition)

    -- Mapping for 24 bits calculation for Y
    y_calc: AddSub24
        port map (
            A    => y,              -- Addend / Minuend is is Y
            B    => xshift,         -- Addend / Subtrahend is Shifted X
            calc => y_calc_mode,    -- Calculation mode for Y
            C    => ynew            -- Sum / Difference is Y output
        );
    
    -- Calculation mode for Z
    z_calc_mode <=  "00" when (m = "11") else   -- Z = Z when "11" (Remain the same)
                    "01" when (din = '0') else  -- Z = Z + delta when din = '0' (Addition)
                    "10";                       -- Z = Z - delta when din = '1' (Subtraction)

    -- Mapping for 24 bits calculation for Z
    z_calc: AddSub24
        port map (
            A    => z,              -- Addend / Minuend is is Z
            B    => const,          -- Addend / Subtrahend is Constant
            calc => z_calc_mode,    -- Calculation mode for Z
            C    => znew            -- Sum / Difference is Z output
        );
    
    -- Mapping for outputs
    yout    <=  ynew;
    zout    <=  znew;
    dout    <=  not(znew(23)) when (mode = '0') else    -- Rotation mode
                -- MSB of Z = '0' (Z > 0): dout = '1' (Subtraction) 
                -- MSB of Z = '1' (Z < 0): dout = '0' (Addition) 
                ynew(23);                               -- Vectoring mode
                -- MSB of Y = '0' (Y > 0): dout = '0' (Addition) 
                -- MSB of Y = '1' (Y < 0): dout = '1' (Subtraction)
end dataflow;