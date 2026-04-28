% one-sided moving average implementation; each output averages a 5-sample window
% starting at index i, matching the numeric output order of a streaming FPGA FIR

clear;
clc;

data_stream = randi(255,1,32); % 8-bit data stream coming in, 32 elements, 1 x 32

output = zeros(1, length(data_stream)-4, 'int16'); % preallocate empty array of zeros, must be 28

for i = 1:(length(data_stream)-4) % for every value in the data stream we must subtract -4 to not go out of bounds
    accumulator = 0;
    for j = 0 : 4 % 5 point moving average
        accumulator = accumulator + data_stream(i + j); % will add up rolling sum
    end

    output(i) = int16(accumulator / 5); % Store the average in the output array div by 5
    % after this interate and calculate again
end



figure; % opens a new plot window

% input signal plot; x-axis is sample index (1→32), y-axis is data_stream values
plot(1:length(data_stream), data_stream); hold on;

% second plot FIR output; output length is (32 - 4) = 28 because a 5-point window
% cannot extend past the signal bounds (valid convolution region only)
% the FIR introduces a group delay because each output depends on multiple samples
% mathematically, the delay is (N - 1)/2; for N = 5 → delay = 2 samples
% X indice is different as the code is a one-sided implementation that must
% get shifted to the middle value of the tap, not symmetric where this does
% not happen
plot(3:(length(data_stream)-2), output);

legend('Input Data', '5-Point Moving Average');
xlabel('Stream index');   % x-axis label
ylabel('Signal Value');   % y-axis label
title('5-Point Moving Average FIR Output'); 
grid on;

% RTL will be 
% 5-sample shift register
% sum = x0 + x1 + x2 + x3 + x4
% avg = sum / 5
% valid_out after 5 samples