----------------------------------------------------------------------------
--
--  Cordic Calculator Test Bench for Design
--
--  This is the test bench for the design of Cordic Calculator in VHDL.
--
--  Revision History:
--     11 Dec 26  Chih-En Ko        Initialization.
--
----------------------------------------------------------------------------

-- bring in the necessary packages
library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
use ieee.math_real.all;

--
--  Cordic Test Bench entity declaration
--

entity Cordic_DesignTB is
end Cordic_DesignTB;

--
--  Cordic Test Bench architecture
--

architecture TB_ARCHITECTURE of Cordic_DesignTB is
    component Cordic is
        port (
            x       :  in   std_logic_vector(15 downto 0);  -- Q1.14 16-bit X input
            y       :  in   std_logic_vector(15 downto 0);  -- Q1.14 16-bit Y input
            f       :  in   std_logic_vector(4 downto 0);   -- Function input
            CLK     :  in   std_logic;                      -- Clock input

            r       :  out  std_logic_vector(15 downto 0)   -- Q1.14 16-bit R output
        );
    end component;

    signal x   : std_logic_vector(15 downto 0) := (others => '0');  -- X signal
    signal y   : std_logic_vector(15 downto 0) := (others => '0');  -- Y signal
    signal f   : std_logic_vector(4 downto 0)  := (others => '0');  -- Function signal
    signal CLK : std_logic := '0';                                  -- Clock signal
    signal r   : std_logic_vector(15 downto 0);                     -- R signal

    constant CLK_PERIOD : time := 50 ns;        -- Clock period setting
    constant SCALE      : real := 16384.0;      -- 2^14 (Fitting Q1.14 input and output)

    
    signal  END_SIM     : BOOLEAN := FALSE;     -- Signal used to stop clock signal generators

    -- Change real number to Q1.14
    function real_to_q1_14(val : real) return std_logic_vector is
        variable temp : integer;
    begin
        temp := integer(round(val * SCALE));
        if temp > 32767 then
            temp := 32767;
        elsif temp < -32768 then
            temp := -32768;
        end if;
        return std_logic_vector(to_signed(temp, 16));
    end function;

    -- Change Q1.14 to real number
    function q1_14_to_real(vec : std_logic_vector(15 downto 0)) return real is
    begin
        return real(to_integer(signed(vec))) / SCALE;
    end function;

begin
    -- Instantiate the Unit Under Test (UUT)
    UUT: Cordic
        port map (
            x   => x,
            y   => y,
            f   => f,
            CLK => CLK,
            r   => r
        );

    -- Clock Generation Process
    clk_proc: process
    begin
        if END_SIM = FALSE then
            CLK <= '0';
            wait for CLK_PERIOD / 2;
        else
            wait;
        end if;

        if END_SIM = FALSE then
            CLK <= '1';
            wait for CLK_PERIOD / 2;
        else
            wait;
        end if;
    end process;

    -- Stimulus Process
    stim_proc: process

        procedure check_result(
            func_code : in std_logic_vector(4 downto 0);
            in_x      : in real;
            in_y      : in real
        ) is
            variable exp_val    : real;
            variable err        : integer;
        begin

            wait until rising_edge(CLK);
            wait for 2 ns;
            -- Set func_code, in_x, in_y as Q1.14
            f <= func_code;
            x <= real_to_q1_14(in_x);
            y <= real_to_q1_14(in_y);

            wait until rising_edge(CLK);
            wait for 10 ns;
            
            wait until rising_edge(CLK);
            wait for 1 ns;

            -- Computing expected output
            if func_code = "00001" then
                exp_val := cos(q1_14_to_real(x));
            elsif func_code = "00101" then
                exp_val := sin(q1_14_to_real(x));
            elsif func_code = "00100" then
                exp_val := q1_14_to_real(x) * q1_14_to_real(y);
            elsif func_code = "00010" then
                exp_val := cosh(q1_14_to_real(x));
            elsif func_code = "00110" then
                exp_val := sinh(q1_14_to_real(x));
            elsif func_code = "01101" then
                exp_val := arctan(q1_14_to_real(x));
            elsif func_code = "01100" then
                exp_val := q1_14_to_real(y) / q1_14_to_real(x);
            elsif func_code = "01110" then
                exp_val := arctanh(q1_14_to_real(x));
            else
                report "Invalid Function Input" severity failure;
            end if;

            -- Error between actual output and expected output
            err := abs(to_integer(signed(r)) - to_integer(signed(real_to_q1_14(exp_val))));

            if is_x(r) then
                report "[Timing Fail] r is X | x: " & to_hstring(x) & 
                    " | y: " & to_hstring(y) severity failure;
            else
                if (err <= 1) then  -- Tolerable error (+- 1 LSB) for Cordic calculator
                    report  "[Pass] | x: " & to_hstring(x) & 
                        " | y: " & to_hstring(y) & 
                        " | r: " & to_hstring(r) &
                        " | Expected: " & to_hstring(real_to_q1_14(exp_val));
                else
                    report  "[Fail] | x: " & to_hstring(x) & 
                        " | y: " & to_hstring(y) & 
                        " | r: " & to_hstring(r) &
                        " | Expected: " & to_hstring(real_to_q1_14(exp_val)) severity failure;
                end if;
            end if;
        end procedure;

    begin
        wait for 150 ns;

        -- Check for cos x 
        -- Constraints: x in [-1.74, 1.74]
        report  "Check for cos x";
        check_result("00001", 0.26, 0.0);
        check_result("00001", 1.711, 0.0);
        check_result("00001", -0.426, 0.0);
        check_result("00001", 0.75, 0.5);

        -- Check for sin x
        -- Constraints: x in [-1.74, 1.74]
        report  "Check for sin x";
        check_result("00101", 0.26, 0.0);
        check_result("00101", 1.711, 0.0);
        check_result("00101", -0.426, 0.0);
        check_result("00101", 0.75, 0.5);

        -- Check for x * y
        -- Constraints: x in [-1.99, 1.99], y in [-1.99, 1.99], x * y in [-1.99, 1.99]
        report  "Check for x * y";
        check_result("00100", 1.2, 1.6);
        check_result("00100", 1.211, 0.433);
        check_result("00100", -0.426, 1.921);
        check_result("00100", -0.75, -1.25);

        -- Check for cosh x
        -- Constraints: x in [-1.11, 1.11]
        report  "Check for cosh x";
        check_result("00010", 0.26, 0.0);
        check_result("00010", 1.061, 0.0);
        check_result("00010", -0.426, 0.0);
        check_result("00010", 0.75, 0.5);

        -- Check for sinh x
        -- Constraints: x in [-1.11, 1.11]
        report  "Check for sinh x";
        check_result("00110", 0.26, 0.0);
        check_result("00110", 1.061, 0.0);
        check_result("00110", -0.426, 0.0);
        check_result("00110", 0.75, 0.5);

        -- Check for arctan x 
        -- Constraints: x in [-1.99, 1.99]
        report  "Check for arctan x";
        check_result("01101", 0.26, 0.0);
        check_result("01101", 1.911, 0.0);
        check_result("01101", -0.426, 0.0);
        check_result("01101", 0.75, 0.5);

        -- Check for y / x
        -- Constraints: x in [-1.99, 0) or (0, 1.99], y in [-1.99, 1.99], y / x in [-1.99, 1.99]
        report  "Check for y / x";
        check_result("01100", 0.26, 0.5);
        check_result("01100", 0.987, 1.211);
        check_result("01100", -1.921, 0.426);
        check_result("01100", -0.75, -1.25);

        -- Check for arctanh x 
        -- Constraints: x in [-0.8, 0.8]
        report  "Check for arctanh x";
        check_result("01110", 0.26, 0.0);
        check_result("01110", 0.79, 0.0);
        check_result("01110", -0.426, 0.0);
        check_result("01110", 0.5, 0.75);

        report "=== All CORDIC Tests Passed ===";
        
        -- End Simulation
        END_SIM <= TRUE;        -- end of stimulus events
        wait;                   -- wait for simulation to end

    end process;
end architecture TB_ARCHITECTURE;