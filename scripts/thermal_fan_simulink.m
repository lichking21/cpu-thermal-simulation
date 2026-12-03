clc; close all;

% Load data and parameters
scriptDir = fileparts(mfilename("fullpath"));
run(fullfile(scriptDir, "thermal_fan_setup.m"));

modelPath = fullfile(projectDir, "simulink", "thermal_fan_model.slx");

% Simulink simulation
Simulink.fileGenControl('set', 'CacheFolder', fullfile(tempdir, 'cpu-thermal-simulation-cache'), 'createDir', true);
out_fan = sim(modelPath);
sim_states = out_fan.fan_states;
sim_values = interp1(sim_states.Time, sim_states.Data, t, 'linear');

% Compare against the same three-state model in MATLAB
ode = @(time, state) thermal_fan_ode(time, state, power, fan_command, p);
[~, states] = ode15s(ode, t, [T(1); p.T_rad0; rpm(1)], options);
temp_difference = sim_values(:, 1) - states(:, 1);
rpm_difference = sim_values(:, 3) - states(:, 3);

fprintf("MATLAB vs Simulink temperature RMSE = %.6f deg C\n", ...
    sqrt(mean(temp_difference.^2)));
fprintf("MATLAB vs Simulink fan RMSE = %.6f RPM\n", ...
    sqrt(mean(rpm_difference.^2)));

% Plot temperature and fan RPM
figure;
tiledlayout(2, 1);
nexttile;
plot(t, T, 'y'); hold on;
plot(t, sim_values(:, 1), 'r', 'LineWidth', 2);
ylabel('CPU temperature [deg C]');
title('Simulink - CPU and Fan');
legend('Measured', 'Simulink'); grid on;
nexttile;
plot(t, rpm, 'y'); hold on;
plot(t, sim_values(:, 3), 'b', 'LineWidth', 2);
xlabel('Time [s]'); ylabel('Fan speed [RPM]');
legend('Measured', 'Simulink'); grid on;
