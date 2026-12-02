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

% Select time interval
idx = t_seconds >= 170 & t_seconds <= 310;

t = t_seconds(idx);
T = package(idx);

t = t(:);
T = T(:);

P_avg = mean(package_power(idx));
T_amb = 24;

% Manual parameters
R_manual = 2.8;
C_manual = 30;

% Automatic parameter estimation
params0 = log([R_manual, C_manual]);

objective = @(params) modelError(params, t, T, P_avg, T_amb);

params_opt = fminsearch(objective, params0);

R_auto = exp(params_opt(1));
C_auto = exp(params_opt(2));

% Simulate manual model
ode_manual = @(time, temp) ...
    (P_avg - (temp - T_amb)/R_manual) / C_manual;

[~, T_manual] = ode45(ode_manual, t, T(1));

% Simulate automatic model
ode_auto = @(time, temp) ...
    (P_avg - (temp - T_amb)/R_auto) / C_auto;

[~, T_auto] = ode45(ode_auto, t, T(1));

% Calculate errors
RMSE_manual = sqrt(mean((T_manual - T).^2));
RMSE_auto = sqrt(mean((T_auto - T).^2));

% Print results
fprintf("Manual model:\n");
fprintf("R = %.4f K/W\n", R_manual);
fprintf("C = %.4f J/K\n", C_manual);
fprintf("RMSE = %.4f °C\n\n", RMSE_manual);

fprintf("Automatic model:\n");
fprintf("R = %.4f K/W\n", R_auto);
fprintf("C = %.4f J/K\n", C_auto);
fprintf("RMSE = %.4f °C\n", RMSE_auto);

% Plot comparison
figure;

plot(t, T, 'y');
hold on;
plot(t, T_manual, 'b', 'LineWidth', 2);
plot(t, T_auto, 'r', 'LineWidth', 2);

xlabel('Time [s]');
ylabel('Temperature [°C]');
title('CPU Thermal Model - Comparison');

legend('Measured', 'Manual', 'Automatic');
grid on;

% Error function
function error = modelError(params, t, T, P, T_amb)

R = exp(params(1));
C = exp(params(2));

ode = @(time, temp) (P - (temp - T_amb)/R) / C;

[~, T_model] = ode45(ode, t, T(1));

error = mean((T_model - T).^2);

end
