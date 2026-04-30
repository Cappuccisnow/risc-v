`timescale 1ns / 1ps

module tb_apb_i2c_bridge;

  logic PCLK;
  logic PRESETn;

  logic [31:0] PADDR;
  logic PWRITE;
  logic PSEL;
  logic PENABLE;
  logic [31:0] PWDATA;
  logic [31:0] PRDATA;
  logic PREADY;

  tri1 sda;
  tri1 scl;

  logic i2c_interrupt;

  assign (weak1, weak0) sda = 1'b1;
  assign (weak1, weak0) scl = 1'b1;  

  apb_i2c_bridge u_dut (
    .PCLK         (PCLK),
    .PRESETn      (PRESETn),
    .PADDR        (PADDR),
    .PWRITE       (PWRITE),
    .PSEL         (PSEL),
    .PENABLE      (PENABLE),
    .PWDATA       (PWDATA),
    .PRDATA       (PRDATA),
    .PREADY       (PREADY),
    .sda          (sda),
    .scl          (scl),
    .i2c_interrupt(i2c_interrupt)
  );

  initial begin
    PCLK = 0;
    forever #5 PCLK = ~PCLK; // 100MHz clock (10ns period)
  end

  // drives SDA low on the 9th clock tick (ACK)
  logic slave_drive_sda = 0;
  logic i2c_active = 0;
  int bit_count;
  logic [7:0] shift_reg = 8'd0;
  
  // open drain assignment
  assign sda = slave_drive_sda ? 1'b0 : 1'bz;

  // Detect Start Condition
  always @(negedge sda) begin
    if (scl !== 1'b0 && $time > 0) begin
      i2c_active <= 1;
      bit_count <= 0;
      slave_drive_sda <= 1'b0;
      $display("\n[I2C monitor] START condition detected at time %0t\n", $time);
    end
  end

  // Detect Stop Condition
  always @(posedge sda) begin
    if (scl !== 1'b0 && $time > 0) begin
      i2c_active <= 0;
      $display("\n[I2C monitor] STOP condition detected at time %0t\n", $time);
    end
  end

  logic is_read_txn = 0;
  logic [7:0] dummy_sensor_data = 8'hAB;

  // read the data line
  always @(posedge scl) begin
    if (i2c_active) begin 
      if ((bit_count >= 1 && bit_count <= 8) || (bit_count >= 10 && bit_count <= 17 && !is_read_txn)) begin
        shift_reg <= {shift_reg[6:0], sda};
      end
    end
  end
  
  //fsm
  always @(negedge scl) begin
    if (i2c_active) begin
      bit_count <= bit_count + 1;

      if (bit_count == 8) begin
        slave_drive_sda <= 1'b1;
        is_read_txn <= shift_reg[0];
      end
      else if (bit_count == 9) begin
        $display("[I2C slave] ACK address complete. Read mode: %b", is_read_txn);
        if (shift_reg[0]) begin
          slave_drive_sda <= ~dummy_sensor_data[7];
        end
        else begin
          slave_drive_sda <= 1'b0;
        end
      end
      else if (bit_count >= 10 && bit_count <= 16) begin
        if (is_read_txn) begin
          slave_drive_sda <= ~dummy_sensor_data[16 - bit_count];
        end      
      end
      else if (bit_count == 17) begin
        slave_drive_sda <= 1'b0;
        if (!is_read_txn) begin
          slave_drive_sda <= 1'b1;
        end 
        else begin
          slave_drive_sda <= 1'b0;
        end
      end
      else if (bit_count == 18) begin
        if (!is_read_txn) $display("[I2C slave] Master wrote data: 0x%h", shift_reg);
        slave_drive_sda <= 1'b0;
        bit_count <= 10;
      end
    end
  end

  task write_apb (input [31:0] addr, input [31:0] data);
    begin
      
      @(posedge PCLK);
      PADDR <= addr;
      PWDATA <= data;
      PSEL <= 1'b1;
      PENABLE <= 1'b0;
      PWRITE <= 1'b1;

      @(posedge PCLK);
      PENABLE <= 1'b1;

      wait(PREADY);
      @(posedge PCLK);
      PSEL <= 1'b0;
      PENABLE <= 1'b0;
    end
  endtask

  task read_apb (input [31:0] addr);
    begin
      @(posedge PCLK);

      PADDR <= addr;
      PSEL <= 1'b1;
      PWRITE <= 1'b0;
      PENABLE <= 1'b0;

      @(posedge PCLK);
      PENABLE <= 1'b1;

      wait(PREADY);
      @(posedge PCLK);
      PSEL <= 1'b0;
      PENABLE <= 1'b0;
    end
  endtask

  initial begin
    
    PRESETn = 0;
    PSEL = 0; PENABLE = 0; PADDR = 0; PWDATA = 0;

    repeat(10) @(posedge PCLK);
    PRESETn = 1;
    repeat(5) @(posedge PCLK);


    $display("--- Starting APB Write Tests ---");

    // write i2c address to 0x50
    write_apb(32'h00, 32'h00000050); 
    
    // blast 3 bytes into tx fifo
    write_apb(32'h04, 32'h000000A1); 
    write_apb(32'h04, 32'h000000A2); 
    write_apb(32'h04, 32'h000000A3); 

    // write start bit
    write_apb(32'h08, 32'h00000001); 
    
    $display("--- Wait for IRQ (burst write) ---");
    //Wait for slow I2C
    wait(i2c_interrupt == 1'b1);
    @(posedge PCLK);

    $display("--- Starting APB Read Test ---");
    // read new data from 0x50, last bit is set to 1 (0x51) to indicate read transaction
    write_apb(32'h00, 32'h00000051);
    // write start bit
    write_apb(32'h08, 32'h00000001);

    $display("--- Wait for IRQ ---");
    wait(i2c_interrupt == 1'b1);
    @(posedge PCLK);

    $display("--- Popping data from RX FIFO ---");
    read_apb(32'h10);
    $display("Received from I2C slave: 0x%h (expected 0xAB)", PRDATA[7:0]);

    repeat(100) @(posedge PCLK);
    $display("--- Simulation Finished ---");
    $finish;
  end
endmodule

