% Read .csv file
scriptDir = fileparts(mfilename("fullpath"));
addpath(scriptDir);
projectDir = fileparts(scriptDir);
cpu_measures = readtable(fullfile(projectDir, "data", "CPU_measures.csv"));

% Load data
idx = cpu_measures.Time_s >= 0 & cpu_measures.Time_s <= 700;
t = cpu_measures.Time_s(idx);
T = cpu_measures.Temperature_C(idx);
P = cpu_measures.Power_W(idx);
rpm = cpu_measures.Fan_RPM(idx);

% Prepare interpolation once, so repeated ODE calculations stay fast
power = griddedInterpolant(t, P, 'linear', 'nearest');
measured_rpm = griddedInterpolant(t, rpm, 'linear', 'nearest');

% Thermal parameters from the previous constant-resistance fit
p.R_cpu = 1.56128;       % K/W
p.C_cpu = 0.02;          % J/K
p.C_rad = 450.217;       % J/K
p.T_rad0 = 40.9766;      % deg C
p.T_amb = 24;            % deg C

% Nonlinear air conductance: G0 + G_fan * (RPM / n_ref)^exponent
p.n_ref = 2450;          % RPM
p.exponent = 0.8;        
p.G0 = 0.1;              % W/K
p.G_fan = 1/1.88027 - p.G0;  % W/K

% Fan dynamics: dn/dt = (command - RPM) / tau_fan
p.tau_fan = 2;           % s

% Use calibrated conductance when available
parameterPath = fullfile(projectDir, "data", "fan_parameters.mat");
if isfile(parameterPath)
    fitted = load(parameterPath, 'G0', 'G_fan', 'exponent');
    if fitted.exponent == p.exponent
        p.G0 = fitted.G0;
        p.G_fan = fitted.G_fan;
    end
end

fan_times = [0; 127; 167; 318; 518; 552; 669];
fan_targets = [2054; 2255; 2450; 2702; 2450; 2272; 2060];
fan_command = @(time) interp1(fan_times, fan_targets, time, 'previous', 'extrap');
options = odeset('RelTol', 1e-6, 'AbsTol', 1e-7, 'MaxStep', 0.25);

P_input = [t, P];
fan_input = [fan_times, fan_targets; t(end), fan_targets(end)];
