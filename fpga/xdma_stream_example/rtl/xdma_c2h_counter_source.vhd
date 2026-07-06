library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity xdma_c2h_counter_source is
  generic (
    DATA_WIDTH : positive := 64;
    PACKET_WORDS : positive := 1024
  );
  port (
    clk : in std_logic;
    rst_n : in std_logic;

    enable : in std_logic;

    m_axis_tdata : out std_logic_vector(DATA_WIDTH - 1 downto 0);
    m_axis_tkeep : out std_logic_vector((DATA_WIDTH / 8) - 1 downto 0);
    m_axis_tlast : out std_logic;
    m_axis_tvalid : out std_logic;
    m_axis_tready : in std_logic
  );
end entity;

architecture rtl of xdma_c2h_counter_source is
  signal word_count : unsigned(31 downto 0) := (others => '0');
  signal packet_count : natural range 0 to PACKET_WORDS - 1 := 0;
  signal valid_r : std_logic := '0';
  signal last_r : std_logic := '0';
  signal data_r : std_logic_vector(DATA_WIDTH - 1 downto 0) := (others => '0');
begin
  assert DATA_WIDTH mod 32 = 0
    report "DATA_WIDTH must be a multiple of 32"
    severity failure;

  m_axis_tdata <= data_r;
  m_axis_tkeep <= (others => '1');
  m_axis_tlast <= last_r;
  m_axis_tvalid <= valid_r;

  process(clk)
    variable next_data : std_logic_vector(DATA_WIDTH - 1 downto 0);
    variable lane_count : natural;
  begin
    if rising_edge(clk) then
      if rst_n = '0' then
        word_count <= (others => '0');
        packet_count <= 0;
        valid_r <= '0';
        last_r <= '0';
        data_r <= (others => '0');
      else
        if enable = '0' then
          valid_r <= '0';
          last_r <= '0';
        elsif valid_r = '0' or m_axis_tready = '1' then
          lane_count := DATA_WIDTH / 32;
          next_data := (others => '0');

          for i in 0 to (DATA_WIDTH / 32) - 1 loop
            next_data((i * 32) + 31 downto i * 32) :=
              std_logic_vector(word_count + to_unsigned(i, word_count'length));
          end loop;

          data_r <= next_data;
          valid_r <= '1';

          if packet_count = PACKET_WORDS - 1 then
            packet_count <= 0;
            last_r <= '1';
          else
            packet_count <= packet_count + 1;
            last_r <= '0';
          end if;

          word_count <= word_count + to_unsigned(lane_count, word_count'length);
        end if;
      end if;
    end if;
  end process;
end architecture;
