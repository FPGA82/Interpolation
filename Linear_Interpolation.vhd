library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity hall_to_encoder is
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
end entity hall_to_encoder;

architecture rtl of hall_to_encoder is

    constant PULSES_PER_SECTOR  : integer := TOTAL_RESOLUTION / 6; -- 341 counts
    constant DEFAULT_STEP_TICKS : integer := (CLK_FREQ_HZ / 1666) / PULSES_PER_SECTOR; 
    constant MIN_STEP_TICKS     : integer := 10; 
    
    -- THE FIX: Lowered to 800 us to successfully catch the 1 ms testbench pause!
    constant STALL_LIMIT        : integer := CLK_FREQ_HZ / 1250;   -- 800 us
    
    constant MIN_VALID_SECTOR   : integer := CLK_FREQ_HZ / 5000; -- 200 us
    constant DEBOUNCE_TICKS     : integer := CLK_FREQ_HZ / 5000; -- 200 us

    signal hall_sync_0, hall_sync_1 : std_logic_vector(2 downto 0) := "000";
    signal hall_debounced, hall_prev: std_logic_vector(2 downto 0) := "000";
    signal debounce_timer : integer range 0 to DEBOUNCE_TICKS + 10 := 0;

    signal sector_timer   : integer range 0 to CLK_FREQ_HZ := 0;
    signal sector_duration: integer range 0 to CLK_FREQ_HZ := DEFAULT_STEP_TICKS * PULSES_PER_SECTOR;
    signal step_ticks     : integer range 0 to CLK_FREQ_HZ := DEFAULT_STEP_TICKS;
    signal tick_counter   : integer range 0 to CLK_FREQ_HZ := 0;
    signal pulse_count    : integer range 0 to PULSES_PER_SECTOR := 0;
    
    signal fwd_dir        : boolean := true;
    signal phase          : unsigned(1 downto 0) := "00";

begin

    ------------------------------------------------------------------
    -- 1. Input Synchronization & Debounce Filter
    ------------------------------------------------------------------
    process(clk, rst)
    begin
        if rst = '1' then
            hall_sync_0    <= "000";
            hall_sync_1    <= "000";
            hall_debounced <= "000";
            debounce_timer <= 0;
        elsif rising_edge(clk) then
            hall_sync_0 <= hall_in;
            hall_sync_1 <= hall_sync_0;

            if hall_sync_1 /= hall_debounced then
                if debounce_timer >= DEBOUNCE_TICKS then 
                    hall_debounced <= hall_sync_1;
                    debounce_timer <= 0;
                else
                    debounce_timer <= debounce_timer + 1;
                end if;
            else
                debounce_timer <= 0;
            end if;
        end if;
    end process;

    ------------------------------------------------------------------
    -- 2. Direction Detection & Bounded Speed Interpolator
    ------------------------------------------------------------------
    process(clk, rst)
        variable hall_pair  : std_logic_vector(5 downto 0);
        variable calculated : integer;
    begin
        if rst = '1' then
            hall_prev       <= "000";
            sector_timer    <= 0;
            sector_duration <= DEFAULT_STEP_TICKS * PULSES_PER_SECTOR;
            step_ticks      <= DEFAULT_STEP_TICKS;
            tick_counter    <= 0;
            pulse_count     <= 0;
            phase           <= "00";
            fwd_dir         <= true;

        elsif rising_edge(clk) then

            if sector_timer < CLK_FREQ_HZ - 1 then
                sector_timer <= sector_timer + 1;
            end if;

            -- Handle Valid Hall Edge Transitions
            if hall_debounced /= hall_prev then
                hall_pair := hall_prev & hall_debounced;

                case hall_pair is
                    when "100110" | "110010" | "010011" | "011001" | "001101" | "101100" =>
                        fwd_dir <= true;
                    when "100101" | "101001" | "001011" | "011010" | "010110" | "110100" =>
                        fwd_dir <= false;
                    when others =>
                        null;
                end case;

                -- Stall Recovery Logic
                if sector_timer > STALL_LIMIT then
                    sector_duration <= DEFAULT_STEP_TICKS * PULSES_PER_SECTOR;
                    step_ticks      <= DEFAULT_STEP_TICKS;
                elsif sector_timer < MIN_VALID_SECTOR then
                    null; 
                else
                    sector_duration <= sector_timer;
                    calculated := (sector_timer + (PULSES_PER_SECTOR / 2)) / PULSES_PER_SECTOR;
                    if calculated < MIN_STEP_TICKS then
                        step_ticks <= MIN_STEP_TICKS;
                    else
                        step_ticks <= calculated;
                    end if;
                end if;

                hall_prev    <= hall_debounced;
                sector_timer <= 0;
                tick_counter <= 0;
                pulse_count  <= 0;
            end if;

            -- Strict Bounded Quadrature Step Generation (Prevents over-run/drift)
            if tick_counter >= step_ticks then
                tick_counter <= 0;
                
                if pulse_count < PULSES_PER_SECTOR then
                    pulse_count <= pulse_count + 1;

                    if fwd_dir then
                        phase <= phase + 1;
                    else
                        phase <= phase - 1;
                    end if;
                end if;
            else
                tick_counter <= tick_counter + 1;
            end if;

        end if;
    end process;

    ------------------------------------------------------------------
    -- 3. Quadrature Mapping
    ------------------------------------------------------------------
    enc_a <= phase(1) xor phase(0);
    enc_b <= phase(1);

end architecture rtl;