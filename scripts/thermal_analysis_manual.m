clc; clear all; close all;

% Read .csv file
scriptDir = fileparts(mfilename("fullpath"));
projectDir = fileparts(scriptDir);
csvPath = fullfile(projectDir, "data", "CPU_measures.csv");

cpu_measures = readtable(csvPath);

% Load data
t_seconds = cpu_measures.Time_s;
package = cpu_measures.Temperature_C;
package_power = cpu_measures.Power_W;
rpm = cpu_measures.Fan_RPM;

% Calculate steady temperature, power and fan rotations
idx = t_seconds > 170 & t_seconds < 310;
T_steady = mean(package(idx));
P_steady = mean(package_power(idx));
RPM_steady = mean(rpm(idx));

fprintf("Average temperature: %.2f °C\n" + ...
        "Average power: %.2f W\n" + ...
        "Average fan speed: %.2f RPM\n", ...
        T_steady, P_steady, RPM_steady);

p = polyfit(t_seconds(idx), package(idx), 1);
dT_dt = p(1);
fprintf("Temperature trend: %.5f °C/s\n", dT_dt);