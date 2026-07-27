library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity inc_encoder_14bit is
    generic (
        MAX_COUNT : integer := 2048
    );
    port (
        clk   : in  std_logic;
        rst   : in  std_logic;
        enc_a : in  std_logic;
        enc_b : in  std_logic;
        dir   : out std_logic;
        pos   : out std_logic_vector(13 downto 0)
    );
end entity inc_encoder_14bit;

architecture rtl of inc_encoder_14bit is

    signal a_sync_0, a_sync_1 : std_logic := '0';
    signal b_sync_0, b_sync_1 : std_logic := '0';
    signal a_prev, b_prev     : std_logic := '0';

    signal count_enable : std_logic;
    signal dir_internal : std_logic;

    signal pos_counter : integer range 0 to MAX_COUNT - 1 := 0;
    signal dir_reg     : std_logic := '1';

begin

    process(clk, rst)
    begin
        if rst = '1' then
            a_sync_0 <= '0';
            a_sync_1 <= '0';
            b_sync_0 <= '0';
            b_sync_1 <= '0';
            a_prev   <= '0';
            b_prev   <= '0';
        elsif rising_edge(clk) then
            a_sync_0 <= enc_a;
            a_sync_1 <= a_sync_0;
            b_sync_0 <= enc_b;
            b_sync_1 <= b_sync_0;

            a_prev   <= a_sync_1;
            b_prev   <= b_sync_1;
        end if;
    end process;

    -- Detect any edge on A or B
    count_enable <= a_sync_1 xor a_prev xor b_sync_1 xor b_prev;

    -- Direction decoded via XOR: Current A xor Previous B
    dir_internal <= a_sync_1 xor b_prev;

    process(clk, rst)
    begin
        if rst = '1' then
            pos_counter <= 0;
            dir_reg     <= '1';
        elsif rising_edge(clk) then
            if count_enable = '1' then
                dir_reg <= dir_internal;

                if dir_internal = '1' then
                    -- Forward: Increment 0 -> 2047
                    if pos_counter = MAX_COUNT - 1 then
                        pos_counter <= 0;
                    else
                        pos_counter <= pos_counter + 1;
                    end if;
                else
                    -- Reverse: Decrement 2047 -> 0
                    if pos_counter = 0 then
                        pos_counter <= MAX_COUNT - 1;
                    else
                        pos_counter <= pos_counter - 1;
                    end if;
                end if;

            end if;
        end if;
    end process;

    pos <= std_logic_vector(to_unsigned(pos_counter, 14));
    dir <= dir_reg;

end architecture rtl;