`timescale 1ps / 1ps

module DSP_block (
    input logic clk,
    input logic rst_n,
    input logic [7:0] data_in,  // every cycle new byte will come in from DMA
    output logic [15:0] data_out,
    output logic data_out_valid
);

  logic [ 7:0] data_input_reg;  // Register to hold input data
  logic [16:0] sum;  // Intermediate sum for averaging
  logic [ 2:0] counter;

  logic [7:0] x0, x1, x2, x3, x4;  // shiftregister window

  assign data_input_reg = data_in;  // Register the input data, will change every cycle, making a moving window of 5 samples


  always_ff @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
      counter <= 3'b0;
      x0 <= 8'b0;  // data_in starts feeding data in
      x1 <= 8'b0;  // all assignments shift the data through
      x3 <= 8'b0;
      x2 <= 8'b0;
      x4 <= 8'b0;
      sum <= 16'b0;
    end else begin

      counter <= counter + 1'b1;

      // Shift registers
      // new values go to x0, older values shift to x4
      x0 <= data_input_reg;  // data_in starts feeding data in
      x1 <= x0;  // all assignments shift the data through
      x2 <= x1;
      x3 <= x2;
      x4 <= x3;

      if (counter == 3'd4) begin
        counter <= counter;  // stop the counter

      end

      sum <= (x0 + x1 + x2 + x3 + x4) / 3'd5;

    end

  end

  assign data_out_valid = (counter == 3'd4);
  assign data_out = sum;  // output the average of the 5 most recent inputs






endmodule
