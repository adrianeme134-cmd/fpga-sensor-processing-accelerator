// covergroup = a coverage collector
// @(posedge clk) = when it samples
// coverpoint = the specific signal/expression being measured
// bins = the values/ranges you want to hit




`timescale 1ps / 1ps

class dsp_transaction;

  rand bit [7:0] sample;  // Sample being randomized

  constraint sample_range_c {sample inside {[0 : 255]};}  // restrict to 8 bit sample size

  // if we want to add other constraints we can for example
  //constraint no_15_38_c {
  //!(sample inside {15, 38});
  //}

  function void display();
    $display("sample = %0d", sample);
  endfunction

endclass



module DSP_tb;

  logic clk;
  logic rst_n;
  logic [7:0] data_in;
  logic [15:0] data_out;
  logic data_out_valid;


  // Every posedge clk do this
  // A covergroup defines what signals/expressions I want to measure coverage on, and the sampling event tells SV when to measure them.
  covergroup dsp_cover_group @(posedge clk);
    cp_input: coverpoint data_in {  // bins that define the ranges we hit
      bins low = {[0 : 15]};
      bins mid = {[16 : 127]};
      bins high = {[128 : 255]};  // ranges inside are in decimal
    }  // record input values seen

    cp_valid: coverpoint data_out_valid;  // record whether valid was 0 or 1

    cp_output_valid: coverpoint data_out iff (data_out_valid) {  // record output values only when data is 1
      bins low = {[0 : 15]};
      bins mid = {[16 : 255]};
      bins high = {[256 : 65535]};  // ranges inside are in decimal


    }

  endgroup


  initial begin
    $dumpfile("DSP_tb.vcd");
    $dumpvars(0, DSP_tb);
  end

  // clock generation
  initial begin
    clk = 1'b0;
    forever #5 clk = ~clk;
  end

  DSP_block DUT (
      .clk(clk),
      .rst_n(rst_n),
      .data_in(data_in),
      .data_out(data_out),
      .data_out_valid(data_out_valid)
  );

  dsp_cover_group cp;  // create covergroup handle
  dsp_transaction tr;  // create transaction handle

  initial begin

    cp = new();  // create objects
    tr = new();

    rst_n = 1'b0;
    repeat (2) @(posedge clk);
    rst_n = 1'b1;

    for (int i = 0; i < 1000; i++) begin

      @(negedge clk);  // randomize value on negedge of clk so we can sample on rising edge

      // generate new value with .randomize();
      if (tr.randomize() == 1'b0) begin // we must check if tr.randomize returns 1 or 0 as it could fail
        $fatal("Randomization could not be solved");
      end

      data_in = tr.sample;  // read the random value create with tr.randomize()

    end



    $finish;
  end

endmodule
