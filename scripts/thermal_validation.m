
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
P = package_power(idx);

t = t(:);
T = T(:);
P = P(:);

% Split data into calibration and validation
train_idx = t <= 270;
test_idx = t > 270;

% Model parameters
T_amb = 24;
P_avg = mean(P(train_idx));

R_manual = 2.8;
C_manual = 30;

% Automatic calibration using training data only
params0 = log([R_manual, C_manual]);

objective = @(params) modelError( ...
    params, t(train_idx), T(train_idx), P_avg, T_amb);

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

% Calculate calibration errors
RMSE_manual_train = sqrt(mean( ...
    (T_manual(train_idx) - T(train_idx)).^2));

RMSE_auto_train = sqrt(mean( ...
    (T_auto(train_idx) - T(train_idx)).^2));

% Calculate validation errors
RMSE_manual_test = sqrt(mean( ...
    (T_manual(test_idx) - T(test_idx)).^2));

RMSE_auto_test = sqrt(mean( ...
    (T_auto(test_idx) - T(test_idx)).^2));

% Print results
fprintf("Manual model:\n");
fprintf("R = %.4f K/W\n", R_manual);
fprintf("C = %.4f J/K\n", C_manual);
fprintf("Calibration RMSE = %.4f °C\n", RMSE_manual_train);
fprintf("Validation RMSE = %.4f °C\n\n", RMSE_manual_test);

fprintf("Automatic model:\n");
fprintf("R = %.4f K/W\n", R_auto);
fprintf("C = %.4f J/K\n", C_auto);
fprintf("Calibration RMSE = %.4f °C\n", RMSE_auto_train);
fprintf("Validation RMSE = %.4f °C\n", RMSE_auto_test);

% Plot results
figure;

plot(t, T, 'y');
hold on;
plot(t, T_manual, 'b', 'LineWidth', 2);
plot(t, T_auto, 'r', 'LineWidth', 2);

xline(270, '--', 'Validation starts');

xlabel('Time [s]');
ylabel('Temperature [°C]');
title('CPU Thermal Model - Validation');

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
