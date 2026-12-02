clc; close all;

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

% Select cooling interval
idx = t_seconds >= 495 & t_seconds <= 700;

t = t_seconds(idx);
T = package(idx);
P = package_power(idx);

t = t(:);
T = T(:);
P = P(:);

% Thermal model parameters
T_amb = 24;

R_manual = 2.8;
C_manual = 30;

R_auto = 3.1036;
C_auto = 85.9529;

% Power interpolation
power = @(time) interp1(t, P, time, 'linear', 'extrap');

% Manual model
ode_manual = @(time, temp) ...
    (power(time) - (temp - T_amb)/R_manual) / C_manual;

[~, T_manual] = ode45(ode_manual, t, T(1));

% Automatic model
ode_auto = @(time, temp) ...
    (power(time) - (temp - T_amb)/R_auto) / C_auto;

[~, T_auto] = ode45(ode_auto, t, T(1));

% Calculate errors
RMSE_manual = sqrt(mean((T_manual - T).^2));
RMSE_auto = sqrt(mean((T_auto - T).^2));

% Print results
fprintf("Cooling analysis:\n");
fprintf("Initial temperature: %.2f °C\n", T(1));
fprintf("Final measured temperature: %.2f °C\n\n", T(end));

fprintf("Manual model:\n");
fprintf("Final temperature: %.2f °C\n", T_manual(end));
fprintf("RMSE = %.4f °C\n\n", RMSE_manual);

fprintf("Automatic model:\n");
fprintf("Final temperature: %.2f °C\n", T_auto(end));
fprintf("RMSE = %.4f °C\n", RMSE_auto);

% Plot results
figure;

plot(t, T, 'y');
hold on;
plot(t, T_manual, 'b', 'LineWidth', 2);
plot(t, T_auto, 'r', 'LineWidth', 2);

xlabel('Time [s]');
ylabel('Temperature [°C]');
title('CPU Thermal Model - Cooling');

legend('Measured', 'Manual', 'Automatic');
grid on;
