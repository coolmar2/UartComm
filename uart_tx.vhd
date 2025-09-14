ENTITY uart_tx IS
    PORT(
        rst   : IN BIT;
        clk   : IN BIT;
        send  : IN BIT;
        data  : IN BIT_VECTOR(7 downto 0);
        txd   : OUT BIT;
        cts   : OUT BIT
    );
END uart_tx;

ARCHITECTURE behavioral OF uart_tx IS
    signal busy       : BIT := '0';               -- ensures only one transmission when SEND goes high
    signal parity_bit : BIT;
    signal data_reg   : BIT_VECTOR(10 downto 0);  -- shift register (start bit + 8 data bits + parity bit + stop bit)
BEGIN
    -- Calculate the even parity bit (add a '1' if the number of 1s in the data is odd)
    parity_bit <= not (data(0) xor data(1) xor data(2) xor data(3) xor 
                       data(4) xor data(5) xor data(6) xor data(7));

    process(clk, rst)
        variable bit_counter : integer range 0 to 10 := 0;  -- counts the transmitted bits
    begin
        if rst = '0' then
            -- Initialize signals and variables
            txd <= '1';  -- idle state of UART transmission line
            cts <= '1';  -- UART is ready to accept data
            busy <= '0'; -- no active transmission
            bit_counter := 0;
        elsif (clk'EVENT AND clk = '1') then
            if (send = '1' and busy = '0') then
                -- Load the shift register with start bit, data, parity bit, and stop bit
                data_reg <= '1' & parity_bit & data & '0';  -- stop bit (1), parity, 8 data bits, start bit (0)
                busy <= '1';                               -- set busy during transmission
                cts <= '0';                                -- Clear-To-Send goes low, UART is busy
                bit_counter := 0;
            end if;

            if busy = '1' then
                -- Transmit the current LSB of the shift register
                txd <= data_reg(0); -- Assign the LSB of data_reg to txd
                -- Shift the shift register to the right, introducing a '1' from the left (stop bit)
                data_reg <= '1' & data_reg(10 downto 1); 
                -- Increment the bit counter
                bit_counter := bit_counter + 1;

                -- If all bits (start + 8 data bits + parity + stop) have been transmitted
                if bit_counter = 10 then
                    busy <= '0';  -- transmission complete
                    cts <= '1';   -- UART is ready for new data
                end if;
            end if;
        end if;
    end process;
END behavioral;
