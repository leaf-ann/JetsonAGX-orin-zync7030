library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity xdma_h2c_sink_status is
  generic (
    DATA_WIDTH : positive := 64
  );
  port (
    clk : in std_logic;
    rst_n : in std_logic;

    s_axis_tdata : in std_logic_vector(DATA_WIDTH - 1 downto 0);
    s_axis_tkeep : in std_logic_vector((DATA_WIDTH / 8) - 1 downto 0);
    s_axis_tlast : in std_logic;
    s_axis_tvalid : in std_logic;
    s_axis_tready : out std_logic;

    byte_count : out std_logic_vector(63 downto 0);
    frame_count : out std_logic_vector(31 downto 0);
    last_word : out std_logic_vector(DATA_WIDTH - 1 downto 0)
  );
end entity;

architecture rtl of xdma_h2c_sink_status is
  signal byte_count_r : unsigned(63 downto 0) := (others => '0');
  signal frame_count_r : unsigned(31 downto 0) := (others => '0');
  signal last_word_r : std_logic_vector(DATA_WIDTH - 1 downto 0) := (others => '0');

  function popcount_ones(v : std_logic_vector) return natural is
    variable count : natural := 0;
  begin
    for i in v'range loop
      if v(i) = '1' then
        count := count + 1;
      end if;
    end loop;
    return count;
  end function;
begin
  s_axis_tready <= '1';
  byte_count <= std_logic_vector(byte_count_r);
  frame_count <= std_logic_vector(frame_count_r);
  last_word <= last_word_r;

  process(clk)
  begin
    if rising_edge(clk) then
      if rst_n = '0' then
        byte_count_r <= (others => '0');
        frame_count_r <= (others => '0');
        last_word_r <= (others => '0');
      elsif s_axis_tvalid = '1' then
        last_word_r <= s_axis_tdata;
        byte_count_r <= byte_count_r + to_unsigned(popcount_ones(s_axis_tkeep), byte_count_r'length);

        if s_axis_tlast = '1' then
          frame_count_r <= frame_count_r + 1;
        end if;
      end if;
    end if;
  end process;
end architecture;
