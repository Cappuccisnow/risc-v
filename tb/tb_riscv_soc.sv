`timescale 1ns/1ps

module tb_riscv_soc;
    logic clk;
    logic reset_n;

    tri1 i2c_sda;
    tri1 i2c_scl;
    logic [3:0] spi_cs_n;
    logic spi_clk;
    logic spi_mosi;
    logic spi_miso;

    assign (weak1, weak0) i2c_sda = 1'b1;
    assign (weak1, weak0) i2c_scl = 1'b1;

    riscv_soc_top riscv_soc_top (
        .clk     (clk),
        .reset_n (reset_n),
        .i2c_sda (i2c_sda),
        .i2c_scl (i2c_scl),
        .spi_cs_n(spi_cs_n),
        .spi_clk (spi_clk),
        .spi_mosi(spi_mosi),
        .spi_miso(spi_miso)
    );

    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    //dummy i2c
    logic i2c_active = 0;
    int bit_count = 0;
    logic [7:0] shift_reg = 8'd0;
    //detect start condition
    always @(negedge i2c_sda) begin
        if (i2c_scl !== 1'b0 && $time > 0) begin
            i2c_active <= 1;
            bit_count <= 0;
            $display("\nSTART condition detected on I2C bus");
        end
    end
    //detect stop condition
    always @(posedge i2c_sda) begin
        if (i2c_scl !== 1'b0 && $time > 0) begin
            i2c_active <= 0;
            $display("STOP condition detected on I2C bus\n");

            if (shift_reg == 8'hAB) begin
                $display("============================");
                $display("CPU correctly drove I2C pins");
                $display("============================");
                #50 $finish;
            end
            else begin
                $display("Sensor received 0x%02h instead of 0xAB", shift_reg);
            end
        end
    end
    //shift data in from sda pin
    always @(posedge i2c_scl) begin
        if (i2c_active && ((bit_count >= 1 && bit_count <= 8) || (bit_count >= 10 && bit_count <= 17))) begin
            shift_reg <= {shift_reg[6:0], i2c_sda};
        end
    end
    //track bits
    always @(negedge i2c_scl) begin
        if (i2c_active) begin
            bit_count <= bit_count + 1;
            //if (bit_count == 18) bit_count <= 10;
        end
    end
        

    initial begin
        reset_n = 0;
        spi_miso = 1'b0;

        repeat(5) @(posedge clk);
        $display("--- Booting RISC-V core ---");
        reset_n = 1;
    
        repeat(50000) @(posedge clk);
        $display("FAILED: Timeout"); //terminate if stuck after 100 cycles
        $stop;
    end

endmodule