clc; close all;

% Load data and parameters
scriptDir = fileparts(mfilename("fullpath"));
run(fullfile(scriptDir, "thermal_fan_setup.m"));

% Calibrate only air conductance; hold out the tail after 570 s
train_idx = t <= 570;
test_idx = t > 570;
params0 = log([0.1, 0.4]);
objective = @(params) modelError(params, t(train_idx), T(train_idx), ...
    power, measured_rpm, p);
fit_options = optimset('Display', 'off', 'MaxIter', 300, ...
    'MaxFunEvals', 600, 'TolX', 1e-3, 'TolFun', 1e-4);
[params_opt, ~, exitflag] = fminsearch(objective, params0, fit_options);

G0 = exp(params_opt(1));
G_fan = exp(params_opt(2));
p.G0 = G0;
p.G_fan = G_fan;
exponent = p.exponent;
save(parameterPath, 'G0', 'G_fan', 'exponent');

% Simulate using measured RPM
ode = @(time, state) thermal_fan_ode(time, state, power, measured_rpm, p);
[~, states] = ode15s(ode, t, [T(1); p.T_rad0], options);
T_model = states(:, 1);
RMSE_train = sqrt(mean((T_model(train_idx) - T(train_idx)).^2));
RMSE_test = sqrt(mean((T_model(test_idx) - T(test_idx)).^2));

fprintf("G0 = %.4f W/K, G_fan = %.4f W/K\n", G0, G_fan);
fprintf("Calibration RMSE = %.4f deg C\n", RMSE_train);
fprintf("Held-out tail RMSE = %.4f deg C\n", RMSE_test);
if exitflag <= 0 || min(G0, G_fan) < 0.001
    fprintf("Conductance split is uncertain; do not interpret it as a measured fan law.\n");
end

% Plot cooling comparison
cooling_idx = t >= 495;
figure;
plot(t(cooling_idx), T(cooling_idx), 'y'); hold on;
plot(t(cooling_idx), T_model(cooling_idx), 'r', 'LineWidth', 2);
xlabel('Time [s]'); ylabel('CPU temperature [deg C]');
title('CPU Cooling - Measured RPM');
legend('Measured temperature', 'Model with measured RPM'); grid on;

function error = modelError(params, t, T, power, measured_rpm, p)

G = exp(params);
if any(~isfinite(G)) || any(G > 5) || any(G < 1e-4)
    error = 1e6;
    return;
end
p.G0 = G(1);
p.G_fan = G(2);
ode = @(time, state) thermal_fan_ode(time, state, power, measured_rpm, p);
options = odeset('RelTol', 1e-5, 'AbsTol', 1e-6, 'MaxStep', 1);
[~, states] = ode15s(ode, t, [T(1); p.T_rad0], options);
weights = ones(size(t));
weights(t >= 495) = sum(t < 495)/sum(t >= 495);
error = mean(weights .* (states(:, 1) - T).^2);

end
