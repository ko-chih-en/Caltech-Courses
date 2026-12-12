----------------------------------------------------------------------------
--
--  Cordic Calculator in VHDL
--
--  This is an implementation of a Cordic Calculator in VHDL.  
--  It uses a structural type architectures.
--
--  Functions Avaliable in this Calculator:
--      Rotation mode:  cos x       (f = 00001)
--                      sin x       (f = 00101)
--                      x * y       (f = 00100)
--                      cosh x      (f = 00010)
--                      sinh x      (f = 00110)
--      Vectoring mode: atan x      (f = 01101)
--                      y / x       (f = 01100)
--                      atanh x     (f = 01110)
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
--  Cordic entity declaration
--

entity  Cordic  is port (
    x       :  in   std_logic_vector(15 downto 0);  -- Q1.14 16-bit X input
    y       :  in   std_logic_vector(15 downto 0);  -- Q1.14 16-bit Y input
    f       :  in   std_logic_vector(4 downto 0);   -- Function input
    CLK     :  in   std_logic;                      -- Clock input

    r       :  out  std_logic_vector(15 downto 0)   -- Q1.14 16-bit R output
);
end  Cordic;


--
--  Cordic architecture definitions
--

--  Cordic Structural architecture

architecture  Structural  of  Cordic  is
    component AddSub24 port (
        A         :  in   std_logic_vector(23 downto 0);    -- Addend / Minuend input
        B         :  in   std_logic_vector(23 downto 0);    -- Addend / Subtrahend input
        calc      :  in   std_logic_vector(1 downto 0);     -- Calculation mode input
        -- 00: C = A (Keep the same), 01: C = A + B (Addition), 10: C = A - B (Subtraction)
        C         :  out  std_logic_vector(23 downto 0)     -- Sum / Difference output
    );
    end component;
    
    component CordicLayer port (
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
    end component;

    -- Constants ROM for Cordic calculation (Counting by Matlab)
    signal  Ktrig       :   std_logic_vector(23 downto 0)   :=  x"09B74E";  -- K for trigonometric function
    signal  Khyper      :   std_logic_vector(23 downto 0)   :=  x"1351E8";  -- K for hyperbolic function
    signal  consttrig   :   std_logic_vector(503 downto 0)  
            :=  x"00000300000700000F00001F00003F00000000007F0000FF0001FF0003FF0007FF000FFF001FFF003FFE007FF500000000FFAA01FD5B03EB6E076B190C90FD";
            -- constants for trigonometric function
    signal  consthyper  :   std_logic_vector(503 downto 0)  
            :=  x"00000400000800001000002000004000008000008000010000020000040000080000100000200000400100800A0100550100550202B104162B08C9F5000000";
            -- constants for hyperbolic function
    signal  constlinear :   std_logic_vector(503 downto 0)  
            :=  x"000004000008000010000020000040000000000080000100000200000400000800001000002000004000008000000000010000020000040000080000100000";
            -- constants for linear function
    
    --  Signals for revisions of X and Y when counting linear function
    signal  xrev        :   std_logic_vector(23 downto 0)  := (others => '0');      -- Revised X Signal
    signal  yrev        :   std_logic_vector(23 downto 0)  := (others => '0');      -- Revised Y Signal
    
    --  Signals for inputs and outputs for CordicLayer Calculation
    signal  xtable      :   std_logic_vector(527 downto 0)  := (others => '0');     -- X table signal in Q3.20
    signal  ytable      :   std_logic_vector(527 downto 0)  := (others => '0');     -- Y table signal in Q3.20
    signal  ztable      :   std_logic_vector(527 downto 0)  := (others => '0');     -- Z table signal in Q3.20
    signal  const       :   std_logic_vector(503 downto 0)  := (others => '0');     -- Constant signal in Q3.20
    signal  mtable      :   std_logic_vector(41 downto 0)   := (others => '0');     -- M table signal
    signal  dtable      :   std_logic_vector(21 downto 0)   := (others => '0');     -- D table signal

    -- The number of bit shift array
    type t_shift_array is array (0 to 20) of integer;
    constant SHAMT : t_shift_array := (
        0,  1,  2,  3,  4,  -- stages 0 to 4
        4,                  -- stage 5 (repeats shift 4)
        5,  6,  7,  8,  9,  -- stages 6 to 10
        10, 11, 12, 13,     -- stages 11 to 14
        13,                 -- stage 15 (repeats shift 13)
        14, 15, 16, 17, 18  -- stage 16 to 20
    );
begin
    -- Revisions for X < 0 when counting linear function (but we should compute it at first as always)
    -- Comput 1's complement for X
    REV_X: AddSub24
    port map (
        A       =>  x"000000",                      -- A = 0
        B       =>  x(15) & x(15) & x & "000000",   -- B = X
        calc    =>  "10",                           -- Subtraction
        C       =>  xrev                            -- C = 1's complement for X
    );

    -- Comput 1's complement for Y
    REV_Y: AddSub24
    port map (
        A       =>  x"000000",                      -- A = 0
        B       =>  y(15) & y(15) & y & "000000",   -- B = Y
        calc    =>  "10",                           -- Subtraction
        C       =>  yrev                            -- C = 1's complement for Y
    );

    -- X0, Y0, Z0 determination
    xtable(23 downto 0) <=  Ktrig when ((f(3) = '0') and (f(0) = '1')) else
                            --  X0 = Ktrig when counting cos x and sin x (Rotation mode, Trigonometric function)
                            Khyper when ((f(3) = '0') and (f(1) = '1')) else
                            --  X0 = Khyper when counting cosh x and sinh x (Rotation mode, Hyperbolic function)
                            x(15) & x(15) & x & "000000" when ((f(1 downto 0) = "00") and (x(15) = '0')) else
                            --  X0 = X (in Q3.20) when counting x * y and y / x (Linear function) and X >= 0
                            xrev when (f(1 downto 0) = "00") else
                            --  X0 = Xrev (in Q3.20) when counting x * y and y / x (Linear function) and X < 0
                            x"100000";
                            --  X0 = 1 (in Q3.20) when counting atan x and atanh x
                            --  (Vectoring mode, Trigonometric and Hyperbolic function)
    
    ytable(23 downto 0) <=  y(15) & y(15) & y & "000000" when ((f(3) = '1') and (f(1 downto 0) = "00") and (x(15) = '0')) else
                            --  Y0 = Y (in Q3.20) when counting y / x (Vectoring mode, Linear function) and X >= 0
                            yrev when ((f(3) = '1') and (f(1 downto 0) = "00")) else
                            --  Y0 = Yrev (in Q3.20) when counting y / x (Vectoring mode, Linear function) and X < 0
                            x(15) & x(15) & x & "000000" when (f(3) = '1') else
                            --  Y0 = X (in Q3.20) when counting atan x and atanh x
                            --  (Vectoring mode, Trigonometric and Hyperbolic function)
                            x"000000";
                            --  Y0 = 0 (in Q3.20) when counting cos x, sin x, x * y, cosh x, sinh x
                            --  (Rotation mode)

    ztable(23 downto 0) <=  y(15) & y(15) & y & "000000" when ((f(3) = '0') and (f(1 downto 0) = "00") and (x(15) = '0')) else
                            --  Z0 = Y (in Q3.20) when counting x * y (Rotation mode, Linear function) and X >= 0
                            yrev when ((f(3) = '0') and (f(1 downto 0) = "00")) else
                            --  Z0 = Yrev (in Q3.20) when counting x * y (Rotation mode, Linear function) and X >= 0
                            x(15) & x(15) & x & "000000" when (f(3) = '0') else
                            --  Z0 = X (in Q3.20) when counting cos x, sin x, cosh x, sinh x
                            --  (Rotation mode, Trigonometric and Hyperbolic function)
                            x"000000";
                            --  Z0 = 0 (in Q3.20) when counting atan x, y / x, atanh x (Vectoring mode)
    
    -- Getting Constant signal from ROM of constant
    const   <=  consttrig   when (f(0) = '1') else  -- Trigonometric function
                consthyper  when (f(1) = '1') else  -- Hyperbolic function
                constlinear;                        -- Linear function

    -- Initializing M table signal
    gen_mtable : for i in 0 to 20 generate
        mtable(2*i + 1 downto 2*i) <= 
            "11"         when (i = 0 and f(1) = '1') else
            -- No calculation for Layer 0 for Hyperbolic function
            "11"         when ((i = 5 or i = 15) and f(1) = '0') else
            -- No calculation for Layer 5, 15 for Trigonometric and Linear functions
            f(1 downto 0);
    end generate;

    -- D0 determination
    dtable(0)   <=  not(ztable(23)) when (f(3) = '0') else  -- Rotation mode
                    -- MSB of Z = '0' (Z > 0): dout = '1' (Subtraction) 
                    -- MSB of Z = '1' (Z < 0): dout = '0' (Addition) 
                    ytable(23);                             -- Vectoring mode
                    -- MSB of Y = '0' (Y > 0): dout = '0' (Addition) 
                    -- MSB of Y = '1' (Y < 0): dout = '1' (Subtraction)
    
    -- Cordic Layer Calculation
    CORDIC_0_16: for i in 0 to 20 generate
        constant S : integer := SHAMT(i);   -- Bit Shift for Shifted X and Shifted Y
        signal   xshift_s : std_logic_vector(23 downto 0);
        signal   yshift_s : std_logic_vector(23 downto 0);
    begin

        gen_no_shift: if S = 0 generate
            xshift_s <= xtable((24*i+23) downto (24*i));
            yshift_s <= ytable((24*i+23) downto (24*i));
        end generate gen_no_shift;

        gen_shift: if S > 0 generate
            xshift_s <= (S-1 downto 0 => xtable(24*i+23)) & xtable((24*i+23) downto (24*i+S));
            yshift_s <= (S-1 downto 0 => ytable(24*i+23)) & ytable((24*i+23) downto (24*i+S));
        end generate gen_shift;

        CORDIC_INST: CordicLayer
            port map (
                x         => xtable((24*i+23) downto (24*i)),       -- Get X input from Y table signal
                xshift    => xshift_s,                              -- Shift X for S bits
                y         => ytable((24*i+23) downto (24*i)),       -- Get Y input from Y table signal
                yshift    => yshift_s,                              -- Shift Y for S bits
                z         => ztable((24*i+23) downto (24*i)),       -- Get Z input from Z table signal
                const     => const((24*i+23) downto (24*i)),        -- Get Constant input from Constant signal
                m         => mtable((2*i+1) downto (2*i)),          -- Get M input from M table signal
                din       => dtable(i),                             -- Get D input from D table signal
                mode      => f(3),                                  -- Get Mode input from f(3)

                xout      => xtable((24*i+47) downto (24*i+24)),    -- Output X to X table signal (next position)
                yout      => ytable((24*i+47) downto (24*i+24)),    -- Output Y to Y table signal (next position)
                zout      => ztable((24*i+47) downto (24*i+24)),    -- Output Z to Z table signal (next position)
                dout      => dtable(i+1)                            -- Output D to D table signal (next position)
            );
    end generate CORDIC_0_16;

    -- Output R on the rising edge clock
    process (CLK)                       -- Output changes on clock edges
    begin
        if  rising_edge(CLK)  then      -- Look for rising clock edge
            if (f(3 downto 2) = "00") then                      -- When counting cos x, cosh x
                r   <=  xtable(527) & xtable(524 downto 510);       -- Output X
            elsif (f(3 downto 2) = "01") then                   -- When counting sin x, x * y, sinh x
                r   <=  ytable(527) & ytable(524 downto 510);       -- Output Y
            else                                                -- When counting atan x, y / x, atanh x
                r   <=  ztable(527) & ztable(524 downto 510);       -- Output Z
            end if;
        end if;
    end process;
end Structural;