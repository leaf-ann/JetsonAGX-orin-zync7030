library ieee;
use ieee.std_logic_1164.all;

entity xdma_stream_user_top is
  generic (
    DATA_WIDTH : positive := 64;
    C2H_PACKET_WORDS : positive := 1024
  );
  port (
    user_clk : in std_logic;
    user_resetn : in std_logic;

    c2h_enable : in std_logic;

    -- Connect to XDMA AXI4-Stream C2H input.
    m_axis_c2h_tdata : out std_logic_vector(DATA_WIDTH - 1 downto 0);
    m_axis_c2h_tkeep : out std_logic_vector((DATA_WIDTH / 8) - 1 downto 0);
    m_axis_c2h_tlast : out std_logic;
    m_axis_c2h_tvalid : out std_logic;
    m_axis_c2h_tready : in std_logic;

    -- Connect to XDMA AXI4-Stream H2C output.
    s_axis_h2c_tdata : in std_logic_vector(DATA_WIDTH - 1 downto 0);
    s_axis_h2c_tkeep : in std_logic_vector((DATA_WIDTH / 8) - 1 downto 0);
    s_axis_h2c_tlast : in std_logic;
    s_axis_h2c_tvalid : in std_logic;
    s_axis_h2c_tready : out std_logic;

    h2c_byte_count : out std_logic_vector(63 downto 0);
    h2c_frame_count : out std_logic_vector(31 downto 0);
    h2c_last_word : out std_logic_vector(DATA_WIDTH - 1 downto 0)
  );
end entity;

architecture rtl of xdma_stream_user_top is
begin
  c2h_source_i : entity work.xdma_c2h_counter_source
    generic map (
      DATA_WIDTH => DATA_WIDTH,
      PACKET_WORDS => C2H_PACKET_WORDS
    )
    port map (
      clk => user_clk,
      rst_n => user_resetn,
      enable => c2h_enable,
      m_axis_tdata => m_axis_c2h_tdata,
      m_axis_tkeep => m_axis_c2h_tkeep,
      m_axis_tlast => m_axis_c2h_tlast,
      m_axis_tvalid => m_axis_c2h_tvalid,
      m_axis_tready => m_axis_c2h_tready
    );

  h2c_sink_i : entity work.xdma_h2c_sink_status
    generic map (
      DATA_WIDTH => DATA_WIDTH
    )
    port map (
      clk => user_clk,
      rst_n => user_resetn,
      s_axis_tdata => s_axis_h2c_tdata,
      s_axis_tkeep => s_axis_h2c_tkeep,
      s_axis_tlast => s_axis_h2c_tlast,
      s_axis_tvalid => s_axis_h2c_tvalid,
      s_axis_tready => s_axis_h2c_tready,
      byte_count => h2c_byte_count,
      frame_count => h2c_frame_count,
      last_word => h2c_last_word
    );
end architecture;
