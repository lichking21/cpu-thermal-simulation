clc; close all;

% Load data and calibrated parameters
scriptDir = fileparts(mfilename("fullpath"));
run(fullfile(scriptDir, "thermal_fan_setup.m"));

% CPU temperature, radiator temperature, and fan RPM
initial = [T(1); p.T_rad0; rpm(1)];
ode = @(time, state) thermal_fan_ode(time, state, power, fan_command, p);
[~, states] = ode15s(ode, t, initial, options);
T_model = states(:, 1);
rpm_model = states(:, 3);

RMSE_temp = sqrt(mean((T_model - T).^2));
RMSE_rpm = sqrt(mean((rpm_model - rpm).^2));
fprintf("Temperature RMSE = %.4f deg C\n", RMSE_temp);
fprintf("Fan RPM RMSE = %.2f RPM\n", RMSE_rpm);
fprintf("Fan commands and tau_fan are assumptions, not independent measurements.\n");

% One figure for CPU temperature and fan response
figure;
tiledlayout(2, 1);
nexttile;
plot(t, T, 'y'); hold on;
plot(t, T_model, 'r', 'LineWidth', 2);
ylabel('CPU temperature [deg C]');
legend('Measured', 'Fan dynamics model'); grid on;
title('CPU Temperature and Fan Dynamics');

nexttile;
plot(t, rpm, 'y'); hold on;
plot(t, rpm_model, 'b', 'LineWidth', 2);
stairs(fan_times, fan_targets, '--r');
xlabel('Time [s]'); ylabel('Fan speed [RPM]');
legend('Measured RPM', 'Model RPM', 'Assumed command'); grid on;
