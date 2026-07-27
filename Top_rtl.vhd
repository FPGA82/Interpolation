library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity hall_encoder_top is
    generic (
        TOTAL_RESOLUTION : integer := 2048;     -- Quad counts per elec cycle
        CLK_FREQ_HZ      : integer := 25000000  -- 25 MHz System Clock
    );
    port (
        clk     : in  std_logic;                    -- 25 MHz System Clock
        rst     : in  std_logic;                    -- Active-high Reset
        hall_in : in  std_logic_vector(2 downto 0); -- Hall Inputs (U, V, W)
        
        -- Outputs
        enc_a   : out std_logic;                    -- Generated Quadrature A
        enc_b   : out std_logic;                    -- Generated Quadrature B
        dir     : out std_logic;                    -- Direction ('1' = FWD, '0' = REV)
        pos     : out std_logic_vector(13 downto 0) -- Decoded 14-bit Position
    );
end entity hall_encoder_top;

architecture rtl of hall_encoder_top is

    ------------------------------------------------------------------
    -- Component Declarations
    ------------------------------------------------------------------
    
    -- 1. Interpolator Module (Hall -> Inc Encoder A/B)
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

    -- 2. Incremental Encoder Decoder Module (A/B -> 14-Bit Position & Dir)
    component inc_encoder_14bit is
        port (
            clk   : in  std_logic;
            rst   : in  std_logic;
            enc_a : in  std_logic;
            enc_b : in  std_logic;
            dir   : out std_logic;
            pos   : out std_logic_vector(13 downto 0)
        );
    end component;

    ------------------------------------------------------------------
    -- Internal Interconnect Signals
    ------------------------------------------------------------------
    signal internal_enc_a : std_logic;
    signal internal_enc_b : std_logic;

begin

    ------------------------------------------------------------------
    -- 1. Interpolator Instantiation
    ------------------------------------------------------------------
    u_interpolator : hall_to_encoder
        generic map (
            TOTAL_RESOLUTION => TOTAL_RESOLUTION,
            CLK_FREQ_HZ      => CLK_FREQ_HZ
        )
        port map (
            clk      => clk,
            rst      => rst,
            hall_in  => hall_in,
            enc_a    => internal_enc_a,
            enc_b    => internal_enc_b
        );

    ------------------------------------------------------------------
    -- 2. 14-Bit Encoder Decoder Instantiation
    ------------------------------------------------------------------
    u_decoder : inc_encoder_14bit
        port map (
            clk   => clk,
            rst   => rst,
            enc_a => internal_enc_a,
            enc_b => internal_enc_b,
            dir   => dir,
            pos   => pos
        );

    ------------------------------------------------------------------
    -- Direct Signal Output Routing
    ------------------------------------------------------------------
    enc_a <= internal_enc_a;
    enc_b <= internal_enc_b;

end architecture rtl;