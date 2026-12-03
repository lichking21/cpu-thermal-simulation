# CPU Thermal Simulation

A MATLAB and Simulink model of a CPU, heatsink, and cooling fan. The model is compared with recorded CPU temperature, power, and fan speed.

## Requirements

- MATLAB and Simulink.

Extract the entire project and set the MATLAB Current Folder to the project root.

## Run the Simulink model

Prepare the input signals and parameters, then open the model:

```matlab
run('scripts/thermal_fan_setup.m');
open_system('simulink/thermal_fan_model.slx');
```

## Compare MATLAB and Simulink

```matlab
run('scripts/thermal_fan_simulink.m');
```

This script prepares the inputs, runs both implementations, displays their differences, and plots the Simulink results against measurements.

## Run other calculations

```matlab
% MATLAB model compared with measurements
run('scripts/thermal_fan_simulation.m');

% Compare fan speeds and ambient temperatures
run('scripts/thermal_fan_scenarios.m');

% Check equilibrium, zero power, and solver tolerances
run('scripts/report_check.m');
```

Generated files are saved in `results/scenarios` or `results/verification`.

## Project files

| Folder | Contents |
| --- | --- |
| `data` | Recorded measurements and calibrated fan parameters |
| `scripts` | Model equations, setup, simulations, calibration, and verification |
| `simulink` | Simulink model |
| `results` | Simulation results and figures |

The recorded measurements are stored in `data/CPU_measures.csv`. Keep `data/fan_parameters.mat` to reproduce the calibrated results. The optional `thermal_rpm_calibration.m` script recalibrates and overwrites that parameter file.
