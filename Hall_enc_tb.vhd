library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity hall_encoder_top_tb is
-- Testbench entity has no ports
end entity hall_encoder_top_tb;

architecture sim of hall_encoder_top_tb is

    -- System Parameters (25 MHz Clock)
    constant CLK_PERIOD : time := 40 ns;

    -- Component Declaration for Top Module
    component hall_encoder_top is
        generic (
            TOTAL_RESOLUTION : integer := 2048;
            CLK_FREQ_HZ      : integer := 25000000
        );
        port (
            clk     : in  std_logic;
            rst     : in  std_logic;
            hall_in : in  std_logic_vector(2 downto 0);
            enc_a   : out std_logic;
            enc_b   : out std_logic;
            dir     : out std_logic;
            pos     : out std_logic_vector(13 downto 0) -- 14-bit output
        );
    end component;

    -- Testbench Signals
    signal clk     : std_logic := '0';
    signal rst     : std_logic := '1';
    signal hall_in : std_logic_vector(2 downto 0) := "100";
    
    -- Output Observation Signals
    signal enc_a   : std_logic;
    signal enc_b   : std_logic;
    signal dir     : std_logic;
    signal pos     : std_logic_vector(13 downto 0);

begin

    ------------------------------------------------------------------
    -- 1. Unit Under Test (UUT) Instantiation
    ------------------------------------------------------------------
    uut : hall_encoder_top
        generic map (
            TOTAL_RESOLUTION => 2048,
            CLK_FREQ_HZ      => 25000000
        )
        port map (
            clk     => clk,
            rst     => rst,
            hall_in => hall_in,
            enc_a   => enc_a,
            enc_b   => enc_b,
            dir     => dir,
            pos     => pos
        );

    ------------------------------------------------------------------
    -- 2. Continuous 25 MHz Clock Generation
    ------------------------------------------------------------------
    clk_process : process
    begin
        clk <= '0';
        wait for CLK_PERIOD / 2;
        clk <= '1';
        wait for CLK_PERIOD / 2;
    end process;

    ------------------------------------------------------------------
    -- 3. Physically Accurate Continuous Stimulus Process
    ------------------------------------------------------------------
    stim_process : process
    begin
        -- Initial Reset Sequence
        rst <= '1';
        hall_in <= "100"; -- Define startup state
        wait for 200 ns;
        rst <= '0';
        wait for 100 ns;

        -- Infinite Loop: Runs 2x Forward, 2x Backward indefinitely
        loop
            ----------------------------------------------------------
            -- FORWARD DIRECTION (2 Revolutions)
            ----------------------------------------------------------
            report "=== Executing 2 Forward Revolutions ===";
            for rev in 1 to 2 loop
                hall_in <= "100"; wait for 600 us;
                hall_in <= "110"; wait for 600 us;
                hall_in <= "010"; wait for 600 us;
                hall_in <= "011"; wait for 600 us;
                hall_in <= "001"; wait for 600 us;
                hall_in <= "101"; wait for 600 us;
            end loop;

            -- Motor stalls/stops at state '101'
            wait for 1 ms;

            ----------------------------------------------------------
            -- BACKWARD / REVERSE DIRECTION (2 Revolutions)
            ----------------------------------------------------------
            report "=== Executing 2 Backward Revolutions ===";
            for rev in 1 to 2 loop
                -- To reverse smoothly and accurately from state '101', 
                -- the motor must step backwards to the previous state ('001').
                hall_in <= "001"; wait for 600 us;
                hall_in <= "011"; wait for 600 us;
                hall_in <= "010"; wait for 600 us;
                hall_in <= "110"; wait for 600 us;
                hall_in <= "100"; wait for 600 us;
                hall_in <= "101"; wait for 600 us;
            end loop;

            -- Motor stalls/stops at state '101' again
            wait for 1 ms;
            
            -- When the loop restarts from the top, moving from '101' 
            -- back to '100' triggers a natural Forward step!

        end loop;
    end process;

end architecture sim;