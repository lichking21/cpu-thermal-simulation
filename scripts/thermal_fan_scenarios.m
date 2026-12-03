clc; close all;

% Load data and parameters
scriptDir = fileparts(mfilename("fullpath"));
run(fullfile(scriptDir, "thermal_fan_setup.m"));

% Change one factor at a time
fan_speeds = [2050; 2450; 2700; 2450; 2450];
ambient = [24; 24; 24; 20; 28];
T_max = zeros(5, 1);
T_final = zeros(5, 1);
time_to_55 = nan(5, 1);
time_to_50 = nan(5, 1);
temperatures = zeros(numel(t), 5);

for k = 1:5
    p.T_amb = ambient(k);
    command = @(time) fan_speeds(k);

    % Identical initial temperatures and RPM isolate scenario effects
    initial = [T(1); p.T_rad0; rpm(1)];
    ode = @(time, state) thermal_fan_ode(time, state, power, command, p);
    [~, states] = ode15s(ode, t, initial, options);
    temperatures(:, k) = states(:, 1);
    T_max(k) = max(states(:, 1));
    T_final(k) = states(end, 1);
    
    % First sampled crossing of 55 deg C after load removal at 496 s
    crossing = find(t >= 496 & states(:, 1) <= 55, 1);
    if ~isempty(crossing)
        time_to_55(k) = t(crossing) - 496;
    end
    crossing = find(t >= 496 & states(:, 1) <= 50, 1);
    if ~isempty(crossing)
        time_to_50(k) = t(crossing) - 496;
    end
end

results = table(fan_speeds, ambient, T_max, T_final, time_to_55, time_to_50, ...
    'VariableNames', {'Fan_RPM', 'Ambient_C', 'Maximum_C', 'Final_C', ...
    'TimeTo55_s', 'TimeTo50_s'});
disp(results);
fprintf("Cooling times: first sampled crossing, not settling; NaN means not reached.\n");
p.T_amb = 24;
outputDir = fullfile(projectDir, 'results', 'scenarios');
if ~isfolder(outputDir), mkdir(outputDir); end
writetable(results, fullfile(outputDir, 'scenario_metrics.csv'));
save(fullfile(outputDir, 'fan_scenarios.mat'), ...
    't', 'temperatures', 'results', 'fan_speeds', 'ambient', 'p');

% One figure: RPM effect and ambient-temperature effect
cooling_idx = t >= 495;
figure;
tiledlayout(2, 1);
nexttile;
plot(t(cooling_idx), temperatures(cooling_idx, 1:3), 'LineWidth', 2);
ylabel('CPU temperature [deg C]');
title('Fan Speed Effect - Ambient 24 deg C');
legend('2050 RPM', '2450 RPM', '2700 RPM'); grid on;
nexttile;
plot(t(cooling_idx), temperatures(cooling_idx, [4 2 5]), 'LineWidth', 2);
xlabel('Time [s]'); ylabel('CPU temperature [deg C]');
title('Ambient Temperature Effect - Fan Command 2450 RPM');
legend('20 deg C', '24 deg C', '28 deg C'); grid on;
