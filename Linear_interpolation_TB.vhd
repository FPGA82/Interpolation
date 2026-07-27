library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity hall_to_encoder_tb is
-- Testbench has no external ports
end entity hall_to_encoder_tb;

architecture sim of hall_to_encoder_tb is

    -- System Parameters
    constant CLK_PERIOD : time := 40 ns; -- 25 MHz Clock (1 / 25 MHz = 40 ns)

    -- Component Declaration
    component hall_to_encoder is
        generic (
            TOTAL_RESOLUTION : integer := 2048;
            CLK_FREQ_HZ      : integer := 25000000
        );
        port (
            clk      : in  std_logic;
            rst      : in  std_logic;
            hall_in  : in  std_logic_vector(2 downto 0);
            enc_a    : out std_logic;
            enc_b    : out std_logic
        );
    end component;

    -- Simulation Signals
    signal clk     : std_logic := '0';
    signal rst     : std_logic := '1';
    signal hall_in : std_logic_vector(2 downto 0) := "100";
    signal enc_a   : std_logic;
    signal enc_b   : std_logic;

    -- Signal to stop simulation gracefully
    signal sim_done : boolean := false;

begin

    -- Instantiate the Unit Under Test (UUT)
    uut: hall_to_encoder
        generic map (
            TOTAL_RESOLUTION => 2048,
            CLK_FREQ_HZ      => 25000000
        )
        port map (
            clk      => clk,
            rst      => rst,
            hall_in  => hall_in,
            enc_a    => enc_a,
            enc_b    => enc_b
        );

    ------------------------------------------------------------------
    -- 1. Clock Generation Process (25 MHz)
    ------------------------------------------------------------------
    clk_process : process
    begin
        while not sim_done loop
            clk <= '0';
            wait for CLK_PERIOD / 2;
            clk <= '1';
            wait for CLK_PERIOD / 2;
        end loop;
        wait;
    end process;

    ------------------------------------------------------------------
    -- 2. Stimulus Process
    ------------------------------------------------------------------
    stim_process : process
        -- Helper procedure to simulate a Hall state duration
        procedure feed_hall_state(
            constant state   : in std_logic_vector(2 downto 0);
            constant duration: in time
        ) is
        begin
            hall_in <= state;
            wait for duration;
        end procedure;

    begin
        -- Initial Reset Sequence
        rst <= '1';
        wait for 200 ns;
        rst <= '0';
        wait for 100 ns;

        --------------------------------------------------------------
        -- SIMULATION 1: Forward Rotation at Constant Speed
        -- Sector duration = 1 ms per 60° (6 ms per electrical cycle)
        --------------------------------------------------------------
        report "Starting Forward Direction Test...";
        
        -- Run 2 full electrical revolutions in Forward direction
        for i in 1 to 2 loop
            feed_hall_state("100", 1 ms);
            feed_hall_state("110", 1 ms);
            feed_hall_state("010", 1 ms);
            feed_hall_state("011", 1 ms);
            feed_hall_state("001", 1 ms);
            feed_hall_state("101", 1 ms);
        end loop;

        --------------------------------------------------------------
        -- SIMULATION 2: Acceleration Test (Shorter sector duration)
        -- Sector duration drops to 500 us (2x faster speed)
        --------------------------------------------------------------
        report "Starting Acceleration Test...";
        
        for i in 1 to 2 loop
            feed_hall_state("100", 500 us);
            feed_hall_state("110", 500 us);
            feed_hall_state("010", 500 us);
            feed_hall_state("011", 500 us);
            feed_hall_state("001", 500 us);
            feed_hall_state("101", 500 us);
        end loop;

        --------------------------------------------------------------
        -- SIMULATION 3: Reverse Rotation
        -- Sequence in reverse order: 100 -> 101 -> 001 -> 011 -> 010 -> 110
        --------------------------------------------------------------
        report "Starting Reverse Direction Test...";
        
        for i in 1 to 2 loop
            feed_hall_state("100", 1 ms);
            feed_hall_state("101", 1 ms);
            feed_hall_state("001", 1 ms);
            feed_hall_state("011", 1 ms);
            feed_hall_state("010", 1 ms);
            feed_hall_state("110", 1 ms);
        end loop;

        --------------------------------------------------------------
        -- SIMULATION 4: Motor Stop Timeout
        -- Hold state for longer than timeout limit to verify output freezes
        --------------------------------------------------------------
        report "Starting Motor Stop / Timeout Test...";
        feed_hall_state("100", 700 ms);

        -- End Simulation
        report "Simulation Completed Successfully!";
        sim_done <= true;
        wait;
    end process;

end architecture sim;